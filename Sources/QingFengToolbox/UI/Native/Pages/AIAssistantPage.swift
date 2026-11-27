//
//  AIAssistantPage.swift
//  清风工具箱 —— AI 助手
//
//  内容：模型提供方开关（原生 Toggle，只改本地状态）、对话占位、底部输入栏。
//  TODO: 接入后端后，send() 内改为调用 QFBackendService.sendMessage(_:provider:)，
//        并把返回内容 append 为 role == .assistant 的消息。
//

import SwiftUI

struct AIAssistantPage: View {

    @Environment(\.qfTheme) private var theme
    @EnvironmentObject private var config: AppConfig

    @State private var providers: [AIProvider] = QFSampleData.providers
    @State private var messages: [ChatMessage] = QFSampleData.chatMessages
    @State private var draft: String = ""
    @State private var showsProviderPanel: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                providerBar
                conversation
                inputBar
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("AI 助手")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showsProviderPanel = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel(Text("模型设置"))
                }
            }
            .sheet(isPresented: $showsProviderPanel) {
                providerPanel
            }
        }
    }

    // MARK: - 顶部状态条

    private var providerBar: some View {
        HStack(spacing: 8) {
            QFStatusPill(
                text: config.isBackendConfigured ? "已连接电脑后端" : "未配置后端",
                tint: config.isBackendConfigured ? theme.accent : Color.orange
            )

            if let enabled = providers.first(where: { $0.isEnabled }) {
                QFStatusPill(text: enabled.name, tint: theme.textTertiary)
            } else {
                QFStatusPill(text: "未启用模型", tint: theme.textTertiary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, QFMetrics.pagePadding)
        .padding(.vertical, 10)
        .background(theme.background)
        .overlay(alignment: .bottom) {
            Divider().overlay(theme.separator)
        }
    }

    // MARK: - 对话

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(messages) { message in
                        bubble(message)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, QFMetrics.pagePadding)
                .padding(.vertical, 14)
            }
            .onChange(of: messages.count) { _ in
                guard let last = messages.last else { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    private func bubble(_ message: ChatMessage) -> some View {
        let isUser = message.role == .user

        return HStack(alignment: .bottom, spacing: 8) {
            if isUser {
                Spacer(minLength: 44)
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .font(.subheadline)
                    .foregroundColor(theme.textPrimary)
                    .multilineTextAlignment(isUser ? .trailing : .leading)
                    .fixedSize(horizontal: false, vertical: true)

                Text(QFFormatters.dateTime(message.timestamp))
                    .font(.caption2)
                    .foregroundColor(theme.textTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(isUser ? theme.accentSoft : theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text("\(message.role.title)：\(message.text)"))

            if !isUser {
                Spacer(minLength: 44)
            }
        }
    }

    // MARK: - 输入栏

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("说点什么…", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(theme.cardSubtle)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .foregroundColor(theme.textPrimary)
                .submitLabel(.send)

            Button {
                send()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 30))
                    .foregroundColor(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? theme.textTertiary : theme.accent)
            }
            .buttonStyle(.plain)
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel(Text("发送"))
        }
        .padding(.horizontal, QFMetrics.pagePadding)
        .padding(.vertical, 10)
        .background(theme.background)
        .overlay(alignment: .top) {
            Divider().overlay(theme.separator)
        }
    }

    // MARK: - 模型设置面板

    private var providerPanel: some View {
        NavigationStack {
            List {
                Section {
                    ForEach($providers) { $provider in
                        Toggle(isOn: $provider.isEnabled) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(provider.name)
                                    .foregroundColor(theme.textPrimary)
                                Text("\(provider.vendor) · \(provider.modelCount) 个模型")
                                    .font(.caption)
                                    .foregroundColor(theme.textTertiary)
                            }
                        }
                        .tint(theme.accent)
                        .listRowBackground(theme.card)
                    }
                } header: {
                    QFSectionHeader(title: "模型提供方")
                } footer: {
                    Text("开关仅作用于本地界面状态，真实调用需在电脑端配置对应密钥。")
                        .font(.caption2)
                        .foregroundColor(theme.textTertiary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("模型设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { showsProviderPanel = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - 发送

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        QFHaptics.tap()
        messages.append(
            ChatMessage(
                id: "local-\(messages.count)-user",
                role: .user,
                text: text,
                timestamp: Date()
            )
        )
        draft = ""

        // TODO: 替换为真实请求
        // let reply = try await QFBackendService.shared.sendMessage(text, provider: providers.first(where: { $0.isEnabled })?.id)
        messages.append(
            ChatMessage(
                id: "local-\(messages.count)-ack",
                role: .assistant,
                text: "（占位）这条消息只记录在本地视图，尚未接入电脑端 AI 接口。接入后此处会显示真实回答。",
                timestamp: Date()
            )
        )
    }
}
