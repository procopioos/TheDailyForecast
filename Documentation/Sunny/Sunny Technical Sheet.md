# Introducing Sunny

On-device AI chat assistant built into The Daily Forecast.

---

## Overview

Sunny is a conversational AI companion that runs entirely on-device. It can answer questions about the current weather, recommend outfits, suggest outdoor activities, provide lifestyle advice, search the web, look up cities, and change the app's location — all powered by live weather data and Apple's Foundation Models with tool calling.

- **Platform:** macOS 26.0+ (Tahoe) only. The feature is unavailable on macOS 14–25.
- **Inference:** Fully local via Apple Foundation Models. No network calls for AI processing.
- **Source files:** `SunnyService.swift` (logic), `SunnyView.swift` (UI), `SunnyTools.swift` (tool definitions)

---

## Architecture

```
SunnyView (SwiftUI)
    │
    │  @StateObject
    ▼
SunnyService (ObservableObject, singleton)
    │
    │  LanguageModelSession (with tools)
    │      ├── WebSearchTool
    │      ├── CityLookupTool
    │      └── ChangeLocationTool
    ▼
Apple Foundation Models (on-device)
    │
    │  Tool calls go to:
    ├── DuckDuckGo API (web search)
    ├── Photon API (city lookup)
    └── WeatherService (location change)
```

- **SunnyService** holds the chat state (`messages`, `isLoading`) and manages the LLM session. It is a singleton (`static let shared`) and fully `@MainActor`-isolated.
- **SunnyView** is a SwiftUI panel that observes the service and renders messages, input, and loading states.
- **SunnyTools** defines three tools that the model can call autonomously when it needs external information.
- Weather data (`WeatherData` + `locationName`) is passed into the service on each send as context, not stored in the session.

---

## Dependencies

| Package                          | Purpose                        |
|----------------------------------|--------------------------------|
| `FoundationModels` (Apple framework) | On-device LLM inference with tool calling |

External services used by tools:

| Service              | Purpose                      | Authentication |
|----------------------|------------------------------|----------------|
| DuckDuckGo Instant Answer API | Web search          | None (free)    |
| Photon (Komoot)      | City geocoding/lookup        | None (free)    |
| Open-Meteo           | Weather data (existing)      | None (free)    |

The entire feature is gated behind `@available(macOS 26.0, *)`. On older systems, both the service class and the view are inaccessible, and the app functions without AI.

---

## Tool Calling

Sunny uses Apple's native `Tool` protocol from the Foundation Models framework. Tools are defined as structs conforming to `Tool`, with typed `@Generable` arguments and async `call` methods.

### WebSearchTool

- **Name:** `webSearch`
- **Description:** Search the web for information about any topic
- **API:** DuckDuckGo Instant Answer API (`api.duckduckgo.com`)
- **Arguments:** `query: String`
- **Returns:** Abstract text, answers, definitions, or related topics from DuckDuckGo
- **When used:** User asks about news, events, facts, or anything beyond current weather

### CityLookupTool

- **Name:** `lookupCity`
- **Description:** Search for cities by name worldwide
- **API:** Photon geocoding API (`photon.komoot.io`) — reuses existing `CitySearchService`
- **Arguments:** `cityName: String`
- **Returns:** Up to 5 matching cities with display name, latitude, and longitude
- **When used:** User mentions a city name or wants to find a location

### ChangeLocationTool

- **Name:** `changeLocation`
- **Description:** Change the app's displayed weather location
- **Method:** Calls `WeatherService.shared.updateLocation()` directly
- **Arguments:** `name: String, latitude: Double, longitude: Double, country: String`
- **Returns:** Confirmation message with new location name
- **When used:** User explicitly wants to switch to a different city's weather

### Tool Calling Flow

```
User sends message
        │
        ▼
LanguageModelSession.respond(to:)
        │
        ▼
Model analyzes request
        │
        ├── No tool needed → generates response directly
        │
        └── Tool needed → generates tool call
                │
                ▼
        Framework decodes @Generable arguments
                │
                ▼
        Tool.call(arguments:) executes
                │
                ├── WebSearchTool → DuckDuckGo API
                ├── CityLookupTool → Photon API
                └── ChangeLocationTool → WeatherService
                │
                ▼
        Tool output inserted into transcript
                │
                ▼
        Model generates final response using tool output
```

Tools can be called multiple times per request. The model autonomously decides when and how often to invoke each tool based on the conversation context.

---

## LLM Configuration

```swift
LanguageModelSession(
    tools: [WebSearchTool(), CityLookupTool(), ChangeLocationTool()],
    instructions: Self.SYSTEM_PROMPT
)
```

- **Model:** Apple's default on-device Foundation Model.
- **Tools:** Three tools attached at session initialization.
- **Session lifecycle:**
  - **Lazy init:** The `LanguageModelSession` is created on the first call to `send()`, not at service init.
  - **Clear history:** `clearHistory()` discards all messages and creates a fresh session with tools and system prompt.

---

## Behavioral Rules

Sunny is configured with a system prompt that defines its personality and constraints. Key behavioral rules:

- **Personality:** Friendly, cheerful, practical. Chat-like tone, not robotic.
- **Conciseness:** 1–3 sentences by default. Longer only when explicitly asked.
- **No structured output:** No bullet points, numbered lists, headings, or markdown. Natural prose only.
- **Language:** English only.
- **Emoji:** At most two, used sparingly.
- **Weather awareness:** Has access to current weather data. Uses it when relevant, never forces it into unrelated answers.
- **Tool usage guidance:**
  - Web search tool: Used for news, events, facts, or any topic requiring up-to-date information.
  - City lookup tool: Used when user mentions a city name and coordinates are needed.
  - Change location tool: Used when user explicitly wants to switch the app's weather location.
- **Recommendation domains:**
  - **Outfit:** Considers all weather data (temperature, condition, humidity, wind, UV), not just temperature. Adapts to occasion.
  - **Outdoor activities:** Uses weather + local time. Suggests indoor alternatives when conditions are poor.
  - **Lifestyle (food, drinks):** Considers time and weather only when relevant.
- **Honesty:** Never invents facts. Communicates uncertainty naturally.

---

## Weather Context Injection

On every user message, Sunny receives a context string with the current weather appended to the prompt.

### Included Fields

| Field         | Example              |
|---------------|----------------------|
| Location      | `Catania`            |
| Temperature   | `22°C`               |
| Condition     | `Sunny`              |
| Humidity      | `65%`                |
| Wind          | `12 km/h`            |
| UV Index      | `6`                  |

### Format

```
[Current conditions: Location: Catania, Temperature: 22°C, Condition: Sunny, Humidity: 65%, Wind: 12 km/h, UV Index: 6]
```

### Behavior

- Context is appended to the user prompt as a bracketed suffix, not as a separate message.
- If `WeatherData` is nil, no context is injected — Sunny still responds, just without weather awareness.
- Context is rebuilt from scratch each turn, always reflecting the latest weather data.

---

## Message Flow

```
User types message + taps send
        │
        ▼
SunnyView.sendMessage()
  - Trims whitespace, validates non-empty + not loading
  - Clears input field
        │
        ▼
SunnyService.send(message:weather:locationName:)
  - Appends user ChatMessage to messages[]
  - Sets isLoading = true
  - Builds weather context string
  - Appends context to user prompt
        │
        ▼
LanguageModelSession.respond(to: prompt)
  - On-device inference
  - Model may call tools (WebSearchTool, CityLookupTool, ChangeLocationTool)
  - Tool outputs are automatically inserted into the transcript
  - Model generates final response using tool results
        │
        ▼
SunnyService
  - Appends assistant ChatMessage to messages[]
  - Sets isLoading = false
  - UI auto-scrolls to latest message
```

### Error Path

If `LanguageModelSession.respond()` throws:
- A fallback assistant message is appended: *"Sorry, I couldn't process that right now."*
- `isLoading` is set to `false`.
- No retry is attempted.

---

## Visual Integration

The Sunny panel adapts its appearance to the current weather condition.

- **Panel background:** `condition.panelColor` layered over `.ultraThinMaterial`.
- **Message bubbles:**
  - User messages: white with low opacity.
  - Assistant messages: `condition.panelColor` with low opacity.
- **Input bar:** Tinted with `condition.panelColor`.
- **Empty state:** Sun icon with a greeting prompt.
- **Typing indicator:** Three bouncing dots with staggered animation (0.4s ease-in-out, 0.15s delay between dots).
- **Auto-scroll:** Scrolls to the latest message or typing indicator on new content or loading state changes.

---

## Error Handling

| Scenario                    | Behavior                                        |
|-----------------------------|------------------------------------------------|
| LLM inference fails         | Fallback message appended, loading cleared      |
| Tool call fails             | Error propagated through LLM, fallback message  |
| Input is empty or whitespace| Send blocked (button disabled)                  |
| Already loading             | Send blocked (button disabled)                  |
| Clear history called        | Messages wiped, new session created             |
