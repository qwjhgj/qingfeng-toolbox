//
//  ConnectionSettingsView.swift
//  清风工具箱 iOS 原生壳 —— 连接设置 + 设备权限信息
//
//  可在两个入口打开：
//    • 主界面右上角齿轮
//    • 首次启动（未配置后端地址）时自动弹出，此时 isInitialSetup = true
//
//  这里只改本地两份配置（后端地址 / 页面来源），不发起任何网络请求。
//

import SwiftUI

struct ConnectionSettingsView: View {

    @EnvironmentObject private var config: AppConfig
    @EnvironmentObject private var permissionCenter: PermissionCenter
    @Environment(\.dismiss) private var dismiss

    /// 是否为首次配置（首次配置不显示「取消」，避免用户空着跑进空白页）
    let isInitialSetup: Bool

    @State private var draftBackendURL: String = ""
    @State private var draftPageSource: PageSource = .bundled

    private let brandColor = Color(red: 0.176, green: 0.831, blue: 0.749)
    private let cardBackground = Color(white: 0.075)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    backendSection
                    pageSourceSection
                    permissionSection
                    saveButton
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .background(Color.black.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("连接设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !isInitialSetup {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("关闭") { dismiss() }
                            .foregroundColor(brandColor)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            draftBackendURL = config.backendBaseURL
            draftPageSource = config.pageSource
            // 打开设置时顺带刷新一次设备环境判定
            permissionCenter.refresh()
        }
    }

    // MARK: - 后端地址

    private var backendSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("电脑后端地址")

            TextField("例如 192.168.1.10:8412", text: $draftBackendURL)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .font(.system(.body, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background(Color(white: 0.13))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            // 实时校验提示
            HStack(spacing: 6) {
                Image(systemName: draftIsValid ? "checkmark.circle.fill" : "info.circle")
                    .font(.system(size: 12))
                    .foregroundColor(draftIsValid ? brandColor : .white.opacity(0.45))
                Text(draftIsValid
                     ? "地址有效：\(normalizedDescription)"
                     : "手机与电脑需在同一局域网；http 明文访问已在 Info.plist 中放开（ATS 例外）。")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }

            Text("提示：后端地址用于网页里的 /api 请求与「在线页面」模式。留空时只能使用包内页面的离线界面。")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.35))
        }
        .padding(16)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - 页面来源

    private var pageSourceSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("页面来源")

            Picker("页面来源", selection: $draftPageSource) {
                ForEach(PageSource.allCases) { source in
                    Text(source.rawValue == "bundled" ? "包内内置" : "在线页面")
                        .tag(source)
                }
            }
            .pickerStyle(.segmented)

            Text(draftPageSource.detail)
                .font(.caption)
                .foregroundColor(.white.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - 设备权限

    private var permissionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("当前设备权限")
                Spacer()
                Button {
                    permissionCenter.refresh()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                        Text("重新检测")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundColor(brandColor)
                }
            }

            HStack(spacing: 10) {
                Text(permissionCenter.level.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(brandColor)
                    .clipShape(Capsule())

                Text("能力等级 \(permissionCenter.level.rank)")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.45))
            }

            Text(permissionCenter.level.summary)
                .font(.caption)
                .foregroundColor(.white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)

            Divider().background(Color.white.opacity(0.1))

            // 能力清单：勾选=已实现可用；虚线圆=已声明但未实现（扩展点）；横线=当前级别不开放
            VStack(alignment: .leading, spacing: 7) {
                ForEach(Capability.allCases) { capability in
                    capabilityRow(capability)
                }
            }

            if permissionCenter.report.isJailbroken || permissionCenter.report.isManaged {
                Text(detectionDetail)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.3))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("检测全部在本地完成，不联网、不上报、不写任何文件。")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.25))
        }
        .padding(16)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    /// 判定依据（便于排查误判）
    private var detectionDetail: String {
        var lines: [String] = []
        if !permissionCenter.report.jailbreakPaths.isEmpty {
            lines.append("越狱特征文件：" + permissionCenter.report.jailbreakPaths.prefix(3).joined(separator: "、"))
        }
        if !permissionCenter.report.jailbreakProcesses.isEmpty {
            lines.append("可疑进程：" + permissionCenter.report.jailbreakProcesses.prefix(3).joined(separator: "、"))
        }
        if permissionCenter.report.hasManagedConfiguration {
            lines.append("检测到 MDM 受管配置项")
        }
        if permissionCenter.report.hasProfileMarker {
            lines.append("检测到系统描述文件安装标记")
        }
        return "判定依据：" + lines.joined(separator: "；")
    }

    // MARK: - 保存

    private var saveButton: some View {
        Button(action: save) {
            Text(isInitialSetup ? "保存并进入" : "保存")
                .font(.headline)
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(brandColor)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.top, 4)
    }

    private func save() {
        config.backendBaseURL = draftBackendURL.trimmingCharacters(in: .whitespacesAndNewlines)
        config.pageSource = draftPageSource
        dismiss()
    }

    // MARK: - 辅助

    /// 单条能力行
    private func capabilityRow(_ capability: Capability) -> some View {
        let enabled = permissionCenter.can(capability)
        let implemented = capability.isImplemented
        let iconName = enabled ? (implemented ? "checkmark.circle.fill" : "circle.dashed") : "minus.circle"
        let iconColor: Color = enabled ? (implemented ? brandColor : Color.orange.opacity(0.85)) : Color.white.opacity(0.2)

        return HStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.system(size: 12))
                .foregroundColor(iconColor)

            Text(capability.title)
                .font(.caption)
                .foregroundColor(enabled ? Color.white.opacity(0.8) : Color.white.opacity(0.3))

            if enabled && !implemented {
                Text("占位")
                    .font(.system(size: 9))
                    .foregroundColor(Color.orange.opacity(0.9))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .overlay(Capsule().stroke(Color.orange.opacity(0.5), lineWidth: 0.5))
            }

            Spacer()
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.white.opacity(0.85))
    }

    /// 用与 AppConfig 相同的规则校验草稿地址
    private var draftIsValid: Bool {
        let trimmed = draftBackendURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return normalizedDescription != ""
    }

    private var normalizedDescription: String {
        var text = draftBackendURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }
        let lower = text.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            text = "http://" + text
        }
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), let host = url.host, !host.isEmpty else { return "" }
        return url.absoluteString
    }
}

/// 预览（用 PreviewProvider 而非 #Preview 宏，兼容较旧的 Swift 工具链）
struct ConnectionSettingsView_Previews: PreviewProvider {
    static var previews: some View {
        ConnectionSettingsView(isInitialSetup: false)
            .environmentObject(AppConfig())
            .environmentObject(PermissionCenter())
    }
}
