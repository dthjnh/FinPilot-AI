import SwiftUI
import CoreData

struct ChatbotView: View {
    @StateObject private var vm = ChatViewModel(
        context: PersistenceController.shared.container.viewContext,
    )
    @FocusState private var focused: Bool
    
    private let typingID = UUID()

    let suggestions = [
        "Tôi tiêu nhiều nhất vào đâu?",
        "Tháng này tôi tiêu bao nhiêu?",
        "Làm sao tiết kiệm tiền?",
        "Danh mục nào tốn kém nhất?"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // MARK: Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        MessagesListView(
                            messages: vm.messages,
                            isLoading: vm.isLoading,
                            typingID: typingID
                        )
                    }
                    .onChange(of: vm.messages.count) { _ in scrollToBottom(proxy) }
                    .onChange(of: vm.isLoading) { _ in scrollToBottom(proxy) }
                }

                // MARK: Suggestions (✨ modern pills)
                if vm.messages.count == 1 {
                    SuggestionView(suggestions: suggestions) { q in
                        vm.inputText = q
                        Task { await vm.sendMessage() }
                    }
                }

                // MARK: Input
                InputBarView(
                    text: $vm.inputText,
                    isLoading: vm.isLoading,
                    onSend: {
                        focused = false
                        Task { await vm.sendMessage() }
                    },
                    focused: _focused
                )
            }
            .onTapGesture {
                focused = false
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("AI Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xóa") { vm.clearHistory() }
                }
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.25)) {
                let id = vm.messages.last?.id ?? typingID
                proxy.scrollTo(id, anchor: .bottom)
            }
        }
    }
}
// MARK: - Messages List

struct MessagesListView: View {
    let messages: [ChatMessage]
    let isLoading: Bool
    let typingID: UUID

    var body: some View {
        LazyVStack(spacing: 10) {
            ForEach(messages.suffix(50)) { msg in
                MessageBubble(message: msg)
                    .id(msg.id)
            }

            if isLoading {
                TypingIndicator()
                    .id(typingID)
            }
        }
        .padding(.horizontal)
        .padding(.top)
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    var isUser: Bool { message.role == .user }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 40) }

            Text(message.text)
                .padding(12)
                .background(
                    Group {
                        if isUser {
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        } else {
                            Color(.systemGray6)
                        }
                    }
                )
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isUser ? Color.clear : Color.gray.opacity(0.15))
                )
                .frame(maxWidth: 260, alignment: isUser ? .trailing : .leading)

            if !isUser { Spacer(minLength: 40) }
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var animate = false

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(0..<3) { i in
                    Circle()
                        .frame(width: 6, height: 6)
                        .opacity(animate ? 1 : 0.3)
                        .scaleEffect(animate ? 1.2 : 0.8)
                        .animation(
                            .easeInOut(duration: 0.5)
                                .repeatForever()
                                .delay(Double(i) * 0.2),
                            value: animate
                        )
                }
            }
            .padding(10)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Spacer()
        }
        .onAppear { animate = true }
        .padding(.horizontal)
    }
}
// MARK: - Suggestions

struct SuggestionView: View {
    let suggestions: [String]
    let onTap: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { q in
                    Button {
                        onTap(q)
                    } label: {
                        Text(q)
                            .font(.caption)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Input Bar

struct InputBarView: View {
    @Binding var text: String
    let isLoading: Bool
    let onSend: () -> Void
    @FocusState var focused: Bool

    var body: some View {
        HStack(spacing: 10) {

            TextField("Hỏi về chi tiêu...", text: $text, axis: .vertical)
                .lineLimit(1...4)
                .padding(12)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .focused($focused)

            Button(action: onSend) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 42, height: 42)
                    .background(
                        LinearGradient(
                            colors: [.blue, .cyan],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .foregroundStyle(.white)
                    .clipShape(Circle())
            }
            .disabled(text.isEmpty || isLoading)
        }
        .padding()
        .background(.ultraThinMaterial)
    }
}
