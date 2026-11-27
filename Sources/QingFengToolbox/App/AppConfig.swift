//
//  AppConfig.swift
//  清风工具箱 iOS 原生壳 —— 全局配置
//
//  只保存两项：
//    1. backendBaseURL：电脑后端地址（形如 http://192.168.1.10:8412）
//    2. pageSource：页面从哪里加载
//       - .bundled：从 App 包内 Resources 加载 index.html（默认，免网络、启动快）
//       - .remote ：直接加载电脑后端页面（同源，SSE / WebSocket 等长连接全可用，但必须有网）
//
//  存储使用 UserDefaults，不涉及钥匙串，不含任何密钥。
//

import Foundation
import Combine

/// 页面加载来源
enum PageSource: String, CaseIterable, Identifiable {
    /// 包内内置页面（默认）
    case bundled
    /// 电脑后端在线页面
    case remote

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bundled: return "包内内置页面（推荐）"
        case .remote:  return "电脑后端在线页面"
        }
    }

    var detail: String {
        switch self {
        case .bundled:
            return "index.html 与字体、图标全部随包内置，断网也能打开界面；只有 /api 请求会转发到电脑后端。"
        case .remote:
            return "直接加载电脑上的网页，功能最完整（支持流式输出、WebSocket）；但电脑关机或不在同一局域网时无法启动。"
        }
    }
}

/// 全局配置（UserDefaults 持久化）
final class AppConfig: ObservableObject {

    private enum Keys {
        static let backendBaseURL = "qf.backendBaseURL"
        static let pageSource = "qf.pageSource"
    }

    /// 电脑后端地址，允许用户填 "192.168.1.10:8412" 或 "http://192.168.1.10:8412"
    @Published var backendBaseURL: String {
        didSet { UserDefaults.standard.set(backendBaseURL, forKey: Keys.backendBaseURL) }
    }

    /// 页面加载来源
    @Published var pageSource: PageSource {
        didSet { UserDefaults.standard.set(pageSource.rawValue, forKey: Keys.pageSource) }
    }

    init() {
        let savedURL = UserDefaults.standard.string(forKey: Keys.backendBaseURL) ?? ""
        let savedSource = UserDefaults.standard.string(forKey: Keys.pageSource) ?? ""
        self.backendBaseURL = savedURL
        self.pageSource = PageSource(rawValue: savedSource) ?? .bundled
    }

    /// 规范化后的后端地址：自动补 http:// 前缀、去掉结尾多余的 /
    var normalizedBackendURL: URL? {
        var text = backendBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let lower = text.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") {
            text = "http://" + text
        }
        while text.hasSuffix("/") {
            text.removeLast()
        }

        guard let url = URL(string: text),
              let host = url.host,
              !host.isEmpty else { return nil }
        return url
    }

    /// 是否已配置可用的后端地址
    var isBackendConfigured: Bool { normalizedBackendURL != nil }
}
