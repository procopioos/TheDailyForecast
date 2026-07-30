import Foundation
internal import FoundationModels
import OSLog

@available(macOS 26.0, *)
struct WebSearchTool: Tool {
    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "Sunny")

    let name = "webSearch"
    let description = "Search the web for any topic including news, events, restaurants, local businesses, places, attractions, or anything requiring up-to-date or location-specific information."

    @Generable
    struct Arguments {
        @Guide(description: "The search query — be specific and include intent keywords. For news add 'news', for events add 'events', for attractions add 'things to do' or 'attractions'. Include the city name when relevant.")
        var query: String
    }

    func call(arguments: Arguments) async throws -> String {
        Self.logger.info("WebSearchTool called with query: \(arguments.query)")
        await MainActor.run { SunnyService.shared.toolStatus = "Searching the web..." }

        let results = await Self.search(query: arguments.query)

        if results.isEmpty {
            Self.logger.info("WebSearchTool returned no results")
            await MainActor.run { SunnyService.shared.toolStatus = nil }
            return "No results found for '\(arguments.query)'. Try rephrasing your search."
        }

        let formatted = results.enumerated().map { index, result in
            var parts = ["\(index + 1). \(result.title)"]
            if !result.url.isEmpty { parts.append("   URL: \(result.url)") }
            if !result.snippet.isEmpty { parts.append("   \(result.snippet)") }
            return parts.joined(separator: "\n")
        }.joined(separator: "\n\n")

        Self.logger.info("WebSearchTool returned \(results.count) results")
        await MainActor.run { SunnyService.shared.toolStatus = nil }
        return formatted
    }

    // MARK: - DuckDuckGo HTML Scraping

    private struct SearchResult {
        let title: String
        let url: String
        let snippet: String
    }

    private static func search(query: String, maxResults: Int = 3) async -> [SearchResult] {
        guard let url = URL(string: "https://html.duckduckgo.com/html/") else { return [] }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("https://duckduckgo.com/", forHTTPHeaderField: "Referer")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("text/html", forHTTPHeaderField: "Accept")

        var formComponents = URLComponents()
        formComponents.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "b", value: ""),
            URLQueryItem(name: "kl", value: ""),
        ]
        request.httpBody = formComponents.percentEncodedQuery?.data(using: .utf8)

        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let html = String(data: data, encoding: .utf8) else {
            return []
        }

        return parseResults(html: html, maxResults: maxResults)
    }

    private static func parseResults(html: String, maxResults: Int) -> [SearchResult] {
        let linkRegex = /<a[^>]+class="result__a"[^>]*href="([^"]*)"[^>]*>([\s\S]*?)<\/a>/
        let snippetRegex = /<a[^>]+class="result__snippet"[^>]*>([\s\S]*?)<\/a>/

        let linkMatches = html.matches(of: linkRegex)
        var results: [SearchResult] = []

        for (index, linkMatch) in linkMatches.prefix(maxResults).enumerated() {
            let rawURL = String(linkMatch.output.1)
            let rawTitle = String(linkMatch.output.2)

            let decodedURL = decodeDDGURL(rawURL)
            guard !decodedURL.isEmpty else { continue }

            let title = stripHTML(rawTitle).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }

            let searchStart = linkMatch.range.upperBound
            let searchEnd = (index + 1 < linkMatches.count) ? linkMatches[index + 1].range.lowerBound : html.endIndex
            let searchSlice = html[searchStart..<searchEnd]

            let snippet: String
            if let snippetMatch = searchSlice.firstMatch(of: snippetRegex) {
                let raw = stripHTML(String(snippetMatch.output.1)).trimmingCharacters(in: .whitespacesAndNewlines)
                snippet = raw.count > 100 ? String(raw.prefix(100)) + "..." : raw
            } else {
                snippet = ""
            }

            results.append(SearchResult(title: title, url: decodedURL, snippet: snippet))
        }

        return results
    }

    private static func decodeDDGURL(_ rawURL: String) -> String {
        let uddgRegex = /uddg=([^&]+)/
        if let match = rawURL.firstMatch(of: uddgRegex) {
            let encoded = String(match.output.1)
            if let decoded = encoded.removingPercentEncoding {
                return decoded
            }
            return rawURL
        }

        if rawURL.hasPrefix("http") {
            return rawURL
        }
        return ""
    }

    private static func stripHTML(_ string: String) -> String {
        let decoded = string
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
        return decoded
    }
}

@available(macOS 26.0, *)
struct CityLookupTool: Tool {
    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "Sunny")

    let name = "lookupCity"
    let description = "Search for cities around the world by name. Returns matching city names with their region and country. Use this when the user asks about a specific city or wants to find a location. Always cite your sources (with links!)"

    @Generable
    struct Arguments {
        @Guide(description: "The city name to search for")
        var cityName: String
    }

    func call(arguments: Arguments) async throws -> String {
        Self.logger.info("CityLookupTool called with cityName: \(arguments.cityName)")
        await MainActor.run { SunnyService.shared.toolStatus = "Looking up city..." }

        let results = await CitySearchService.shared.search(query: arguments.cityName)

        if results.isEmpty {
            Self.logger.info("CityLookupTool returned no results")
            await MainActor.run { SunnyService.shared.toolStatus = nil }
            return "No cities found matching '\(arguments.cityName)'."
        }

        let formatted = results.prefix(5).map { city in
            let display: String
            if let region = city.admin1, region != city.name {
                display = "\(city.name), \(region), \(city.country)"
            } else {
                display = "\(city.name), \(city.country)"
            }
            return "\(display) (lat: \(city.latitude), lon: \(city.longitude))"
        }.joined(separator: "\n")

        Self.logger.info("CityLookupTool found \(results.count) cities")
        await MainActor.run { SunnyService.shared.toolStatus = nil }
        return "Found cities:\n\(formatted)"
    }
}

@available(macOS 26.0, *)
struct ChangeLocationTool: Tool {
    private static let logger = Logger(subsystem: "com.procopioos.TheDailyForecast", category: "Sunny")

    let name = "changeLocation"
    let description = "Change the app's displayed weather location to a specific city. Use this when the user wants to switch to a different city's weather. Provide the city name, coordinates, and country."

    @Generable
    struct Arguments {
        @Guide(description: "The city name")
        var name: String

        @Guide(description: "Latitude coordinate")
        var latitude: Double

        @Guide(description: "Longitude coordinate")
        var longitude: Double

        @Guide(description: "Country name, or empty string if unknown")
        var country: String
    }

    func call(arguments: Arguments) async throws -> String {
        Self.logger.info("ChangeLocationTool called: \(arguments.name), \(arguments.latitude), \(arguments.longitude)")
        await MainActor.run { SunnyService.shared.toolStatus = "Changing location..." }

        let shouldSkip: Bool = await MainActor.run {
            if let currentLat = LocationService.shared.latitude,
               let currentLon = LocationService.shared.longitude,
               abs(currentLat - arguments.latitude) < 0.01,
               abs(currentLon - arguments.longitude) < 0.01 {
                return true
            }
            return false
        }
        if shouldSkip {
            Self.logger.info("ChangeLocationTool: already at \(arguments.name), skipping")
            await MainActor.run { SunnyService.shared.toolStatus = nil }
            return "Already showing weather for \(arguments.name)."
        }

        await MainActor.run { WeatherService.shared.isChangingLocation = true }

        await WeatherService.shared.updateLocation(
            arguments.name,
            latitude: arguments.latitude,
            longitude: arguments.longitude,
            country: arguments.country,
            fullLocation: arguments.country.isEmpty ? arguments.name : "\(arguments.name), \(arguments.country)"
        )

        await MainActor.run {
            SunnyService.shared.clearHistory()
        }

        await MainActor.run {
            var config = SettingsService.shared.config
            config.city = arguments.name
            config.latitude = arguments.latitude
            config.longitude = arguments.longitude
            config.country = arguments.country
            config.locationName = arguments.country.isEmpty ? arguments.name : "\(arguments.name), \(arguments.country)"
            SettingsService.shared.config = config
        }

        try? await Task.sleep(nanoseconds: 2_000_000_000)
        await MainActor.run { WeatherService.shared.isChangingLocation = false }

        let locationDisplay = arguments.country.isEmpty
            ? arguments.name
            : "\(arguments.name), \(arguments.country)"

        Self.logger.info("ChangeLocationTool completed: \(locationDisplay)")
        await MainActor.run { SunnyService.shared.toolStatus = nil }
        return "Location changed to \(locationDisplay). The weather will update shortly."
    }
}
