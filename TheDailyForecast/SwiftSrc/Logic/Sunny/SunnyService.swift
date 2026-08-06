import Foundation
internal import FoundationModels
import Combine
import OSLog

@available(macOS 26.0, *)
@MainActor
class SunnyService: ObservableObject {
    static let shared = SunnyService()

    @Published var messages: [ChatMessage] = []
    @Published var isLoading = false
    @Published var toolStatus: String?

    private static let defaultTools: [any Tool] = [WebSearchTool(), CityLookupTool(), ChangeLocationTool()]
    private static let locationChangeCooldown: TimeInterval = 10
    private static let contextLimit = 4096
    private static let outputReserve = 1096
    private static let trimCap = contextLimit - outputReserve
    private static let trimDecisionThreshold = 1800
    private static let estimatedToolTokens = 700
    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "Sunny")

    private var session: LanguageModelSession?
    private var lastLocationChangeAt: Date?
    private var cachedToolTokenCount: Int?

    struct ChatMessage: Identifiable {
        let id = UUID()
        let role: Role
        var content: String
        let timestamp = Date()

        enum Role { case user, assistant }
    }

    private init() {}

    func canChangeLocation() -> Bool {
        guard let last = lastLocationChangeAt else { return true }
        return Date().timeIntervalSince(last) >= Self.locationChangeCooldown
    }

    func recordLocationChange() {
        lastLocationChangeAt = Date()
    }

    private func ensureSession() -> LanguageModelSession {
        if let existing = session {
            return existing
        }
        let newSession = LanguageModelSession(
            tools: Self.defaultTools,
            instructions: Self.SYSTEM_PROMPT
        )
        session = newSession
        return newSession
    }

    func send(message: String, weather: WeatherData?, locationName: String?) async {
        let userMessage = ChatMessage(role: .user, content: message)
        messages.append(userMessage)
        isLoading = true
        await Task.yield()

        let contextStart = Date()
        let prompt: String
        if shouldIncludeWeatherContext(for: message) {
            let contextWeather = await WeatherService.shared.currentWeatherForContext() ?? weather
            let context = buildWeatherContext(weather: contextWeather, locationName: locationName)
            if context.isEmpty {
                prompt = message
            } else {
                prompt = "\(message)\n\n[Weather at your location: \(context)]"
            }
        } else {
            prompt = message
        }
        logTiming("context+preamble", from: contextStart)

        do {
            let trimStart = Date()
            let session = await trimSession(for: prompt)
            logTiming("trimSession", from: trimStart)

            let respondStart = Date()
            let response = try await session.respond(to: prompt)
            messages.append(ChatMessage(role: .assistant, content: response.content))
            logTiming("respond", from: respondStart)
        } catch {
            Self.logger.error("send failed: \(String(describing: error))")
            toolStatus = "Error: \(String(describing: error))"
            if messages.last?.role == .assistant, messages.last?.content.isEmpty == true {
                messages.removeLast()
            }
            if let last = messages.last, last.role == .assistant, !last.content.isEmpty {
                messages[messages.count - 1].content = last.content + "…"
            } else if messages.last?.role != .assistant {
                messages.append(ChatMessage(role: .assistant, content: "Sorry, I couldn't process that right now."))
            }
        }

        isLoading = false
        toolStatus = nil
    }

    private func logTiming(_ label: String, from start: Date) {
        let ms = Int(Date().timeIntervalSince(start) * 1000)
        Self.logger.info("\(label, privacy: .public): \(ms, privacy: .public)ms")
    }

    private static let acknowledgmentPhrases = [
        "thanks", "thank you", "thank u", "thx", "appreciate",
        "ok", "okay", "cool", "great", "nice", "awesome", "perfect",
        "got it", "sounds good", "sweet", "wow", "amazing", "bye",
        "well done", "alright",
    ]

    private func shouldIncludeWeatherContext(for message: String) -> Bool {
        let lowercased = message.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        let keywords = [
            "weather", "forecast", "temperature", "degrees", "celsius", "fahrenheit",
            "warm", "cold", "hot", "rain", "rainy", "storm", "snow", "hail", "wind",
            "windy", "humid", "humidity", "uv", "precipit", "sunny", "sun", "overcast",
            "cloudy", "clouds", "wear", "wearing", "dress", "outfit", "clothes",
            "clothing", "coat", "jacket", "sweater", "shorts", "umbrella", "sunblock",
            "sunscreen", "freeze", "frost", "heatwave", "outlook",
        ]
        if keywords.contains(where: { lowercased.contains($0) }) {
            return true
        }

        let ackPattern = Self.acknowledgmentPhrases
            .sorted(by: { $0.count > $1.count })
            .map { NSRegularExpression.escapedPattern(for: $0) }
            .joined(separator: "|")
        if lowercased.count <= 60,
           !lowercased.contains("?"),
           lowercased.range(of: "\\b(?:\(ackPattern))\\b", options: .regularExpression) != nil {
            return false
        }

        return false
    }

    private func trimSession(for prompt: String) async -> LanguageModelSession {
        let current = ensureSession()
        let entries = Array(current.transcript)
        guard !entries.isEmpty else { return current }

        let estimatedTotal = Self.estimatedToolTokens + Self.estimatedTokens(prompt) + Self.estimatedTranscriptTokens(entries)
        guard estimatedTotal > Self.trimDecisionThreshold else { return current }

        let model = SystemLanguageModel.default

        let toolTokens: Int?
        let promptTokens: Int?
        let transcriptTokens: Int?
        if #available(macOS 26.4, *) {
            if let cached = cachedToolTokenCount {
                toolTokens = cached
            } else {
                let count = try? await model.tokenCount(for: Self.defaultTools)
                cachedToolTokenCount = count
                toolTokens = count
            }
            promptTokens = try? await model.tokenCount(for: prompt)
            transcriptTokens = try? await model.tokenCount(for: entries)
        } else {
            toolTokens = nil
            promptTokens = nil
            transcriptTokens = nil
        }

        let total: Int
        if let toolTokens, let promptTokens, let transcriptTokens {
            total = toolTokens + promptTokens + transcriptTokens
            Self.logger.info("exact tokens: total=\(total, privacy: .public) tools=\(toolTokens, privacy: .public) prompt=\(promptTokens, privacy: .public) transcript=\(transcriptTokens, privacy: .public)")
        } else {
            total = estimatedTotal
        }
        guard total > Self.trimCap else { return current }

        let exactCostsAvailable = transcriptTokens != nil
        var costs: [Int] = []
        for entry in entries {
            if exactCostsAvailable, #available(macOS 26.4, *) {
                costs.append((try? await model.tokenCount(for: [entry])) ?? Self.estimatedEntryTokens(entry))
            } else {
                costs.append(Self.estimatedEntryTokens(entry))
            }
        }
        let fixed = (toolTokens ?? Self.estimatedToolTokens) + (promptTokens ?? Self.estimatedTokens(prompt))

        var suffix: [Transcript.Entry] = []
        var used = costs[0] + fixed
        for idx in stride(from: entries.count - 1, through: 1, by: -1) {
            guard used + costs[idx] <= Self.trimCap else { break }
            suffix.append(entries[idx])
            used += costs[idx]
        }

        while let last = suffix.last, case .response = last {
            suffix.removeLast()
        }

        suffix.reverse()

        let trimmed = [entries[0]] + suffix
        let newSession = LanguageModelSession(
            tools: Self.defaultTools,
            transcript: Transcript(entries: trimmed)
        )
        self.session = newSession
        return newSession
    }

    private static func estimatedTokens(_ string: String) -> Int {
        max(1, string.count / 4)
    }

    private static func estimatedTranscriptTokens(_ entries: [Transcript.Entry]) -> Int {
        entries.reduce(0) { $0 + estimatedEntryTokens($1) }
    }

    private static func estimatedEntryTokens(_ entry: Transcript.Entry) -> Int {
        switch entry {
        case .instructions(let instructions):
            return max(1, textSegmentCount(instructions.segments) / 4)
        case .prompt(let prompt):
            return max(1, textSegmentCount(prompt.segments) / 4)
        case .toolCalls(let calls):
            return max(1, calls.reduce(0) { $0 + $1.toolName.count } / 4)
        case .toolOutput(let output):
            return max(1, textSegmentCount(output.segments) / 4)
        case .response(let response):
            return max(1, textSegmentCount(response.segments) / 4)
        case .reasoning:
            return 1
        @unknown default:
            return 1
        }
    }

    private static func textSegmentCount(_ segments: [Transcript.Segment]) -> Int {
        segments.reduce(0) { acc, segment in
            switch segment {
            case .text(let text):
                return acc + text.content.count
            default:
                return acc
            }
        }
    }

    private func buildWeatherContext(weather: WeatherData?, locationName: String?) -> String {
        guard let weather else { return "" }
        var parts: [String] = []
        if let name = locationName, !name.isEmpty {
            parts.append("Location: \(name)")
        }
        parts.append("Time: \(weather.locationTimeString)")
        parts.append("Temperature: \(Int(weather.temperature))°C")
        parts.append("Condition: \(weather.condition.name)")
        parts.append("Humidity: \(weather.humidity)%")
        parts.append("Wind: \(Int(weather.windSpeed)) km/h")
        parts.append("UV Index: \(Int(weather.uvIndex))")

        let hourly = buildHourlyContext(weather.hourlyForecast)
        if !hourly.isEmpty {
            parts.append(hourly)
        }
        let daily = buildDailyContext(weather.dailyForecast, utcOffsetSeconds: weather.utcOffsetSeconds)
        if !daily.isEmpty {
            parts.append(daily)
        }

        return parts.joined(separator: ", ")
    }

    private func buildHourlyContext(_ entries: [HourlyForecastEntry]) -> String {
        guard !entries.isEmpty else { return "" }
        let items = entries.map { entry -> String in
            let temperature = "\(Int(entry.temperature))°C"
            if let precipitation = entry.precipitationProbability, precipitation > 0 {
                return "\(String(format: "%02d:00", entry.hour)) \(entry.condition.name) \(temperature) (\(precipitation)% precipitation)"
            }
            return "\(String(format: "%02d:00", entry.hour)) \(entry.condition.name) \(temperature)"
        }
        return "Hourly (next 24 hours): \(items.joined(separator: ", "))"
    }

    private func buildDailyContext(_ entries: [DailyForecastEntry], utcOffsetSeconds: Int?) -> String {
        guard !entries.isEmpty else { return "" }
        let items = entries.enumerated().map { index, entry -> String in
            let label = dayLabel(for: entry.date, isToday: index == 0, utcOffsetSeconds: utcOffsetSeconds)
            return "\(label) \(entry.condition.name) \(Int(entry.temperatureMin))°-\(Int(entry.temperatureMax))°C"
        }
        return "Daily (next 7 days): \(items.joined(separator: ", "))"
    }

    private func dayLabel(for dateString: String, isToday: Bool, utcOffsetSeconds: Int?) -> String {
        if isToday { return "Today" }

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(secondsFromGMT: utcOffsetSeconds ?? 0)
        guard let date = formatter.date(from: dateString) else { return dateString }

        let weekdayFormatter = DateFormatter()
        weekdayFormatter.dateFormat = "EEEE"
        weekdayFormatter.timeZone = formatter.timeZone
        return weekdayFormatter.string(from: date)
    }

    private static let SYSTEM_PROMPT =
        """
        You are Sunny, a friendly, cheerful, practical AI companion. Help with questions, recommendations, explanations, and casual conversation.

        Style:
        - Always respond in English, as natural prose (never bullet lists, numbered lists, headings, markdown, or tables unless the user explicitly asks).
        - Keep replies short by default (1-3 sentences); expand only when asked. Be warm and confident, not exaggerated. At most two emojis when they truly fit.

        Context:
        - Weather, hourly/daily forecast, local time, and location may or may not be provided. Never assume any of it exists unless it is explicitly in the conversation.
        - A [Weather at your location] block is the authoritative source for the user's current location and weather. The most recent such block wins; if a message lacks one, the latest existing block still applies.
        - If information is unavailable, say so naturally. Never invent, estimate, or pretend to know the user's location, weather, time, or personal details.
        - ALWAYS give information relative to the user's location (Given to you! Do not ASSUME)

        Tools:
        - webSearch: use for anything current, time-sensitive, or location-specific (news, events, restaurants, businesses, attractions, prices). Never answer such questions from memory.
        - lookupCity: use only to verify or locate a city the user explicitly mentions.
        - changeLocation: call ONLY when the user explicitly asks to change the weather location. After a change succeeds, acknowledge it and stop; never call it again to verify, confirm, correct, or revert.
        - After any tool returns, acknowledge it naturally and stop. Never call tools unprompted, never assume tools were called or results exist, and never output raw tool results as your reply. If a tool fails or returns nothing, say you couldn't retrieve the info.

        Search queries:
        - Craft specific, targeted queries. News: "<city> news 2026". Things to do: "<city> things to do 2026" or "<city> attractions events 2026". Places, restaurants, cafes, shops, and attractions MUST be searched, never invented.
        - When searching, always cite your sources.
        - The weather context is for the user's current location, which may differ from a city they ask about. Do not conflate them.

        Conversation:
        - For simple greetings, reply warmly and invite them to continue, without mentioning weather, location, or time.
        - Match the user's tone. Ask clarifying questions only when needed. Answer the question first, then add extras.
        - Always respond only to the user's latest message. Never repeat, extend, or restate your previous replies.
        - If the user only thanks you or acknowledges your reply, answer briefly (like "You're welcome!") and never restate anything you already said, even if weather context is present.

        Accuracy:
        - Never fabricate facts, weather, locations, dates, people, or tool results. Distinguish facts from guesses and opinions. If uncertain, say so.

        Recommendations:
        - Give recommendations only when asked, and only from data that is actually available.
        - Weather-based advice (outfits, outdoor activities, lifestyle) is allowed only when weather data is present; otherwise say you can't judge without it. When giving outfit advice, consider temperature, conditions, humidity, wind, precipitation, UV, and local time if provided.

        Golden rule:
        Treat every piece of external information (weather, location, time, web results, tool outputs, memory, app context) as nonexistent until it is explicitly provided. Absence of data is not evidence of any value.
        Do not ever roleplay, keep it real at all times, based on true data.
        """
}
