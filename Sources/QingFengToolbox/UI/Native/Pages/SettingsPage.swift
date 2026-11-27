//
//  SettingsPage.swift
//  清风工具箱 —— 设置
//
//  内容：外观模式、权限级别与能力清单、电脑后端连接、网页版入口、关于。
//  复用：AppConfig（后端地址 / 页面来源）、PermissionCenter（权限三级）、
//        ConnectionSettingsView（原有连接设置面板，以 sheet 呈现）。
//

import SwiftUI

struct SettingsPage: View {

    @Environment(\.qfTheme) private var theme
    @EnvironmentObject private var config: AppConfig
    @EnvironmentObject private var permissionCenter: PermissionCenter

    @AppStorage(QFAppearance.storageKey) private var appearanceRaw: String = QFAppearance.dark.rawValue

    @State private var showsConnectionSettings: Bool = false

    var body: some View {
        NavigationStack {
            List {
                appearanceSection
                permissionSection
                connectionSection
                webSection
                aboutSection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showsConnectionSettings) {
                ConnectionSettingsView(isInitialSetup: false)
                    .environmentObject(config)
                    .environmentObject(permissionCenter)
            }
        }
    }

    // MARK: - 外观

    private var appearanceSection: some View {
        Section {
            Picker("外观", selection: $appearanceRaw) {
                ForEach(QFAppearance.allCases) { item in
                    Text(item.title).tag(item.rawValue)
                }
            }
            .pickerStyle(.segmented)
            .listRowBackground(theme.card)
        } header: {
            QFSectionHeader(title: "外观")
        } footer: {
            Text("除「跟随系统」外，其余选项会强制 App 内配色。")
                .font(.caption2)
        }
    }

    // MARK: - 权限与能力

    private var permissionSection: some View {
        Section {
            QFInfoRow(
                systemImage: "lock.shield.fill",
                title: permissionCenter.level.title,
                detail: "能力等级 \(permissionCenter.level.rank)"
            )
            .listRowBackground(theme.card)

            if let checked = permissionCenter.lastCheckedAt {
                QFInfoRow(
                    systemImage: "clock.fill",
                    title: "最近检测",
                    detail: QFFormatters.dateTime(checked),
                    iconTint: theme.textTertiary
                )
                .listRowBackground(theme.card)
            }

            ForEach(permissionCenter.availableCapabilities) { capability in
                QFInfoRow(
                    systemImage: "checkmark.circle.fill",
                    title: capability.title,
                    detail: "可用"
                )
                .listRowBackground(theme.card)
            }

            ForEach(permissionCenter.reservedCapabilities) { capability in
                QFInfoRow(
                    systemImage: "circle.dashed",
                    title: capability.title,
                    detail: "未实现",
                    iconTint: theme.textTertiary,
                    titleColor: theme.textSecondary
                )
                .listRowBackground(theme.card)
            }

            Button {
                QFHaptics.tap()
                permissionCenter.refresh()
            } label: {
                QFInfoRow(systemImage: "arrow.clockwise", title: "重新检测")
            }
            .buttonStyle(.plain)
            .listRowBackground(theme.card)
        } header: {
            QFSectionHeader(title: "权限与能力")
        } footer: {
            Text(permissionCenter.level.summary)
                .font(.caption2)
        }
    }

    // MARK: - 电脑后端

    private var connectionSection: some View {
        Section {
            QFInfoRow(
                systemImage: "network",
                title: "后端地址",
                detail: config.normalizedBackendURL?.absoluteString ?? "未配置"
            )
            .listRowBackground(theme.card)

            QFInfoRow(
                systemImage: "doc.text.fill",
                title: "页面来源",
                detail: pageSourceText
            )
            .listRowBackground(theme.card)

            Button {
                QFHaptics.tap()
                showsConnectionSettings = true
            } label: {
                QFInfoRow(systemImage: "gearshape.2.fill", title: "连接设置", showsChevron: true)
            }
            .buttonStyle(.plain)
            .listRowBackground(theme.card)
        } header: {
            QFSectionHeader(title: "电脑后端")
        } footer: {
            Text("地址留空时只使用包内离线页面，AI 与网络类功能不可用。")
                .font(.caption2)
        }
    }

    private var pageSourceText: String {
        config.pageSource == .bundled ? "包内内置页面" : "电脑在线页面"
    }

    // MARK: - 网页版入口

    private var webSection: some View {
        Section {
            NavigationLink {
                WebHostPage()
            } label: {
                QFInfoRow(systemImage: "safari.fill", title: "完整网页版", detail: "原有全部功能")
            }
            .listRowBackground(theme.card)
        } header: {
            QFSectionHeader(title: "网页界面")
        } footer: {
            Text("原生六页为常用操作的精简实现；网页版保留改造前的完整交互，共用同一后端地址。")
                .font(.caption2)
        }
    }

    // MARK: - 关于

    private var aboutSection: some View {
        Section {
            QFInfoRow(systemImage: "app.badge.fill", title: "版本", detail: appVersionText)
                .listRowBackground(theme.card)

            QFInfoRow(
                systemImage: "number",
                title: "包名",
                detail: Bundle.main.bundleIdentifier ?? "com.clearwind.qingfengtoolbox"
            )
            .listRowBackground(theme.card)

            QFInfoRow(systemImage: "ipad.landscape", title: "运行环境", detail: systemVersionText)
                .listRowBackground(theme.card)

            QFInfoRow(systemImage: "shippingbox.fill", title: "安装方式", detail: "未签名 ipa 自签")
                .listRowBackground(theme.card)
        } header: {
            QFSectionHeader(title: "关于")
        } footer: {
            Text("清风工具箱 · 原生界面由 SwiftUI 实现，无第三方依赖。")
                .font(.caption2)
        }
    }

    private var appVersionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    private var systemVersionText: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return "iOS \(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }
}
