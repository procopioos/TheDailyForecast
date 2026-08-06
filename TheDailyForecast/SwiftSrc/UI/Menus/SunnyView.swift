import SwiftUI

@available(macOS 26.0, *)
struct SunnyView: View {
    let weatherData: WeatherData?
    let locationName: String?
    let condition: WeatherCondition
    var onDismiss: () -> Void

    @ObservedObject private var sunnyService = SunnyService.shared
    @State private var inputText = ""
    @State private var inputPressed = false
    @FocusState private var isInputFocused: Bool

    private let suggestions = [
        "What should I wear?",
        "Good day for a walk?",
        "Plan my afternoon",
    ]

    var body: some View {
        HStack(spacing: 0) {
            Spacer()

            VStack(spacing: 0) {
                header
                Divider().background(.white.opacity(0.15))
                messagesScrollView
                inputBar
            }
            .frame(width: 320, height: 550)
            .background {
                glassBackground
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 24)
            .shadow(color: condition.theme.shadowColor.opacity(0.3), radius: 20, x: 0, y: 8)
            .shadow(color: .black.opacity(0.15), radius: 5, x: 0, y: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .onAppear {
            isInputFocused = true
        }
    }

    // MARK: - Glass Background

    private var glassBackground: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: condition.theme.panelGradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .opacity(0.35)

            Rectangle()
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.15), .clear, condition.theme.panelColor.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            SunIcon(color: condition.theme.sunIconColor)

            Text("Sunny")
                .font(.custom("Lastik", size: 16))
                .foregroundStyle(.white)
                
            
            Text("Alpha")
                .font(.custom("JetBrainsMono-Regular", size: 10))
                .foregroundStyle(.white)
                .padding(3)
                .opacity(0.8)
                .border(.white.opacity(0.15), width: 1)
                

            Spacer()

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(.white.opacity(0.08)))
                    .overlay(Circle().stroke(.white.opacity(0.08), lineWidth: 0.5))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Messages

    private var messagesScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 10) {
                    if sunnyService.messages.isEmpty {
                        emptyState
                    } else {
                        ForEach(sunnyService.messages) { message in
                            messageBubble(message)
                                .id(message.id)
                                .transition(.asymmetric(
                                    insertion: .move(edge: .bottom).combined(with: .opacity),
                                    removal: .opacity
                                ))
                        }
                    }
                    if sunnyService.isLoading {
                        TypingIndicator(condition: condition, statusText: sunnyService.toolStatus)
                            .id("typing")
                            .transition(.identity)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .padding(.bottom, 4)
            }
            .scrollIndicators(.hidden)
            .onChange(of: sunnyService.messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.25)) {
                    if sunnyService.isLoading {
                        proxy.scrollTo("typing", anchor: .bottom)
                    } else if let last = sunnyService.messages.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: sunnyService.isLoading) { _, loading in
                if loading {
                    withAnimation(.easeOut(duration: 0.25)) {
                        proxy.scrollTo("typing", anchor: .bottom)
                    }
                }
            }
            .onChange(of: sunnyService.messages.last?.content) { _, _ in
                guard let last = sunnyService.messages.last else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            AnimatedSunIcon()

            Text("Hi! I'm Sunny.")
                .font(.custom("Lastik", size: 18))
                .foregroundStyle(.white.opacity(0.7))

            Text("Ask me anything about the weather,\nor get a suggestion for today.\n(I might take a while the first time!)")
                .font(.custom("JetBrainsMono-Regular", size: 11))
                .foregroundStyle(.white.opacity(0.35))
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        inputText = suggestion
                        sendMessage()
                    } label: {
                        Text(suggestion)
                            .font(.custom("JetBrainsMono-Regular", size: 11))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(.white.opacity(0.06))
                                    .overlay(Capsule().stroke(.white.opacity(0.1), lineWidth: 0.5))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Message Bubble

    private func messageBubble(_ message: SunnyService.ChatMessage) -> some View {
        HStack {
            if message.role == .user {
                Spacer(minLength: 40)
            }

            if message.role == .assistant {
                AssistantBubble(content: message.content, condition: condition)
            } else {
                UserBubble(content: message.content, condition: condition)
            }

            if message.role == .assistant {
                Spacer(minLength: 40)
            }
        }
    }

    private func UserBubble(content: String, condition: WeatherCondition) -> some View {
        markdownText(content, condition: condition)
            .font(.custom("JetBrainsMono-Regular", size: 12))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.18), .white.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.06), lineWidth: 0.5))
            )
    }

    private func AssistantBubble(content: String, condition: WeatherCondition) -> some View {
        markdownText(content, condition: condition)
            .font(.custom("JetBrainsMono-Regular", size: 12))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: condition.theme.bubbleGradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.08), lineWidth: 0.5))
                    .shadow(color: condition.theme.panelColor.opacity(0.1), radius: 4, x: 0, y: 2)
            )
    }

    // MARK: - Markdown

    private func markdownText(_ content: String, condition: WeatherCondition) -> Text {
        var options = AttributedString.MarkdownParsingOptions()
        options.interpretedSyntax = .inlineOnly
        guard var attributed = try? AttributedString(markdown: content, options: options) else {
            return Text(content)
        }
        for run in attributed.runs where run.attributes.link != nil {
            attributed[run.range].foregroundColor = condition.theme.linkColor
        }
        return Text(attributed)
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: 8) {
            TextField("Ask Sunny...", text: $inputText)
                .textFieldStyle(.plain)
                .font(.custom("JetBrainsMono-Regular", size: 12))
                .foregroundStyle(.white)
                .focused($isInputFocused)
                .onSubmit { sendMessage() }

            Button {
                inputPressed = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    inputPressed = false
                }
                sendMessage()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(canSend ? .white : .white.opacity(0.2))
                    .frame(width: 26, height: 26)
                    .background(
                        Circle()
                            .fill(canSend ? condition.theme.sendButtonColor : .white.opacity(0.08))
                    )
                    .scaleEffect(inputPressed ? 0.88 : 1)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .animation(.easeOut(duration: 0.15), value: inputPressed)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background {
            ZStack {
                Rectangle().fill(.ultraThinMaterial)
                condition.theme.panelColor.opacity(0.15)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 0)
                .stroke(isInputFocused ? .white.opacity(0.1) : .clear, lineWidth: 0.5)
        )
    }

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespaces).isEmpty && !sunnyService.isLoading
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, !sunnyService.isLoading else { return }
        inputText = ""
        Task {
            await sunnyService.send(message: text, weather: weatherData, locationName: locationName)
        }
    }
}

// MARK: - Sun Icon (Animated)

@available(macOS 26.0, *)
private struct SunIcon: View {
    let color: Color
    @State private var pulse = false

    var body: some View {
        Image(systemName: "sun.max.fill")
            .font(.system(size: 14))
            .foregroundStyle(color)
            .scaleEffect(pulse ? 1.1 : 1.0)
            .animation(
                .easeInOut(duration: 2.5).repeatForever(autoreverses: true),
                value: pulse
            )
            .onAppear { pulse = true }
    }
}

// MARK: - Animated Sun Icon (Empty State)

@available(macOS 26.0, *)
private struct AnimatedSunIcon: View {
    @State private var rotation = false
    @State private var pulse = false

    var body: some View {
        ZStack {
            Image(systemName: "sun.max.fill")
                .font(.system(size: 32))
                .foregroundStyle(
                    AngularGradient(
                        colors: [.yellow, .orange, .yellow.opacity(0.8), .yellow],
                        center: .center
                    )
                )
                .rotationEffect(.degrees(rotation ? 15 : -15))
                .scaleEffect(pulse ? 1.08 : 0.92)
                .animation(
                    .easeInOut(duration: 3).repeatForever(autoreverses: true),
                    value: rotation
                )
                .animation(
                    .easeInOut(duration: 2).repeatForever(autoreverses: true),
                    value: pulse
                )
                .shadow(color: .yellow.opacity(0.4), radius: 12)
        }
        .onAppear {
            rotation = true
            pulse = true
        }
    }
}

// MARK: - Typing Indicator

@available(macOS 26.0, *)
private struct TypingIndicator: View {
    let condition: WeatherCondition
    var statusText: String?
    @State private var dotOffsets: [CGFloat] = [0, 0, 0]
    @State private var glowPulse = false

    var body: some View {
        HStack {
            HStack(spacing: 5) {
                ForEach(0 ..< 3, id: \.self) { i in
                    Circle()
                        .fill(.white.opacity(0.5))
                        .frame(width: 5, height: 5)
                        .offset(y: dotOffsets[i])
                        .animation(
                            .easeInOut(duration: 0.4)
                                .repeatForever(autoreverses: true)
                                .delay(Double(i) * 0.15),
                            value: dotOffsets[i]
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(.white.opacity(0.06))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.06), lineWidth: 0.5))
            )
            .shadow(color: condition.theme.panelColor.opacity(glowPulse ? 0.25 : 0.05), radius: 6)
            .animation(
                .easeInOut(duration: 1.5).repeatForever(autoreverses: true),
                value: glowPulse
            )

            Text(statusText ?? "Sunny is thinking...")
                .font(.custom("JetBrainsMono-Regular", size: 10))
                .foregroundStyle(.white.opacity(0.3))
                .padding(.leading, 4)

            Spacer()
        }
        .onAppear {
            dotOffsets = [-3, -3, -3]
            glowPulse = true
        }
    }
}

