import SwiftUI

struct ErrorBanner: View {
    @Binding var message: String?
    @State private var task: Task<Void, Never>?

    var body: some View {
        Group {
            if let message {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 14))
                    Text(message)
                        .font(.custom("JetBrainsMono-Regular", size: 12))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.red.opacity(0.85))
                        .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
                .onAppear {
                    task = Task {
                        try? await Task.sleep(for: .seconds(5))
                        guard !Task.isCancelled else { return }
                        await MainActor.run { dismiss() }
                    }
                }
                .onDisappear { task?.cancel() }
            }
        }
        .animation(.easeOut(duration: 0.25), value: message != nil)
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.2)) { message = nil }
        task?.cancel()
    }
}
