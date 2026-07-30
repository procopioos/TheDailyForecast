import Combine
import Foundation

class ClockService: ObservableObject {
    @Published var hour: Int = 12
    @Published var minute: Int = 0

    private var cancellable: AnyCancellable?

    func sync(from timeString: String) {
        let parts = timeString.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]),
              let m = Int(parts[1]) else { return }
        hour = h
        minute = m
    }

    func start() {
        stop()
        cancellable = Timer.publish(every: 60, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }

    deinit {
        stop()
    }

    private func tick() {
        minute += 1
        if minute >= 60 {
            minute = 0
            hour = (hour + 1) % 24
        }
    }
}
