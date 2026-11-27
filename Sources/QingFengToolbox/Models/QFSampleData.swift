//
//  QFSampleData.swift
//  清风工具箱 —— 原生界面占位示例数据
//
//  目的：六页界面在未接入后端时也能完整渲染。
//  约定：
//    • 这里只有静态常量，不发任何网络请求，不写 UserDefaults
//    • 后端接入后，把页面里读 QFSampleData 的位置替换为 QFBackendService 返回值即可
//  TODO: 待新建 Services/QFBackendService.swift，定义
//        func fetchHomeSummary() async throws -> HomeSummary
//        func fetchFiles(parentID: String?) async throws -> [FileEntry]
//        func fetchProviders() async throws -> [AIProvider]
//        func fetchSkills() async throws -> [SkillItem]
//        func fetchNetworkTools() async throws -> [NetworkTool]
//        func runSpeedTest() async throws -> SpeedTestResult
//        统一指向 AppConfig.normalizedBackendURL 的电脑端 8412 端口
//

import Foundation

enum QFSampleData {

    // MARK: - 首页

    /// 首页汇总占位数据
    static var homeSummary: HomeSummary {
        HomeSummary(
            id: "home-summary",
            appName: "清风工具箱",
            versionText: "1.0.0 (1)",
            greeting: greetingText(),
            metrics: homeMetrics,
            activities: activities
        )
    }

    /// 按当前时段给出问候语，纯本地计算
    static func greetingText() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11:  return "早上好，今天也把活交给它吧"
        case 11..<14: return "中午好，注意休息一下"
        case 14..<18: return "下午好，继续推进手上的事"
        case 18..<23: return "晚上好，收个尾吧"
        default:      return "夜深了，明天再战"
        }
    }

    static let homeMetrics: [HomeMetric] = [
        HomeMetric(
            id: "metric-files",
            title: "沙盒文件",
            value: "128",
            unit: "个",
            caption: "Documents / Library 内可管理条目",
            systemImage: "folder.fill"
        ),
        HomeMetric(
            id: "metric-backend",
            title: "电脑后端",
            value: "--",
            unit: "ms",
            caption: "未配置地址时显示占位，配置后显示实际延迟",
            systemImage: "desktopcomputer"
        ),
        HomeMetric(
            id: "metric-skills",
            title: "可用技能",
            value: "6",
            unit: "项",
            caption: "原生已接入的本地技能数量",
            systemImage: "sparkles"
        ),
        HomeMetric(
            id: "metric-permission",
            title: "权限级别",
            value: "普通沙盒",
            unit: "",
            caption: "进入设置页可查看完整能力清单",
            systemImage: "lock.shield.fill"
        )
    ]

    static var activities: [ActivityItem] {
        let now = Date()
        return [
            ActivityItem(
                id: "act-1",
                title: "原生界面已就位",
                detail: "六页 TabView 骨架完成，等待接入后端接口",
                timestamp: now.addingTimeInterval(-8 * 60),
                systemImage: "checkmark.seal.fill"
            ),
            ActivityItem(
                id: "act-2",
                title: "网页版仍可进入",
                detail: "设置页 → 完整网页版，保留原有全部功能",
                timestamp: now.addingTimeInterval(-52 * 60),
                systemImage: "safari.fill"
            ),
            ActivityItem(
                id: "act-3",
                title: "未签名安装包构建中",
                detail: "GitHub Actions 云编译产出 ipa 后可自签安装",
                timestamp: now.addingTimeInterval(-3 * 3600),
                systemImage: "shippingbox.fill"
            )
        ]
    }

    // MARK: - AI 助手

    static let providers: [AIProvider] = [
        AIProvider(
            id: "provider-local",
            name: "本地电脑后端",
            vendor: "清风工具箱 · 8412 端口",
            modelCount: 1,
            systemImage: "desktopcomputer",
            isEnabled: true
        ),
        AIProvider(
            id: "provider-cloud",
            name: "云端模型",
            vendor: "需在电脑端配置密钥后使用",
            modelCount: 0,
            systemImage: "cloud.fill",
            isEnabled: false
        )
    ]

    static var chatMessages: [ChatMessage] {
        let now = Date()
        return [
            ChatMessage(
                id: "msg-1",
                role: .assistant,
                text: "原生界面已切换到 SwiftUI 实现。当前对话为占位示例，接入后端后会走电脑上的 AI 接口。",
                timestamp: now.addingTimeInterval(-5 * 60)
            ),
            ChatMessage(
                id: "msg-2",
                role: .user,
                text: "先看看界面长什么样。",
                timestamp: now.addingTimeInterval(-4 * 60)
            ),
            ChatMessage(
                id: "msg-3",
                role: .assistant,
                text: "好的，六个页面都可以点开：首页概览、AI 助手、文件管理、网络工具、技能中心、设置。",
                timestamp: now.addingTimeInterval(-3 * 60)
            )
        ]
    }

    // MARK: - 文件管理

    static var fileEntries: [FileEntry] {
        let now = Date()
        return [
            FileEntry(
                id: "dir-documents",
                name: "文稿",
                kind: .folder,
                sizeBytes: 0,
                modifiedAt: now.addingTimeInterval(-2 * 3600),
                path: "Documents",
                parentID: nil,
                childCount: 3
            ),
            FileEntry(
                id: "dir-library",
                name: "资源库",
                kind: .folder,
                sizeBytes: 0,
                modifiedAt: now.addingTimeInterval(-26 * 3600),
                path: "Library",
                parentID: nil,
                childCount: 2
            ),
            FileEntry(
                id: "dir-tmp",
                name: "临时目录",
                kind: .folder,
                sizeBytes: 0,
                modifiedAt: now.addingTimeInterval(-40 * 60),
                path: "tmp",
                parentID: nil,
                childCount: 1
            ),
            FileEntry(
                id: "file-report",
                name: "体检报告.md",
                kind: .document,
                sizeBytes: 18_432,
                modifiedAt: now.addingTimeInterval(-3600),
                path: "Documents/体检报告.md",
                parentID: "dir-documents",
                childCount: 0
            ),
            FileEntry(
                id: "file-shot",
                name: "界面截图.png",
                kind: .image,
                sizeBytes: 1_204_224,
                modifiedAt: now.addingTimeInterval(-7200),
                path: "Documents/界面截图.png",
                parentID: "dir-documents",
                childCount: 0
            ),
            FileEntry(
                id: "file-script",
                name: "build.ps1",
                kind: .code,
                sizeBytes: 3_310,
                modifiedAt: now.addingTimeInterval(-3 * 3600),
                path: "Documents/build.ps1",
                parentID: "dir-documents",
                childCount: 0
            ),
            FileEntry(
                id: "file-log",
                name: "backend.log",
                kind: .other,
                sizeBytes: 96_512,
                modifiedAt: now.addingTimeInterval(-1800),
                path: "Library/backend.log",
                parentID: "dir-library",
                childCount: 0
            ),
            FileEntry(
                id: "file-cache",
                name: "cache.dat",
                kind: .other,
                sizeBytes: 524_288,
                modifiedAt: now.addingTimeInterval(-6 * 3600),
                path: "Library/cache.dat",
                parentID: "dir-library",
                childCount: 0
            ),
            FileEntry(
                id: "file-temp",
                name: "upload.part",
                kind: .other,
                sizeBytes: 2_097_152,
                modifiedAt: now.addingTimeInterval(-1800),
                path: "tmp/upload.part",
                parentID: "dir-tmp",
                childCount: 0
            )
        ]
    }

    // MARK: - 网络工具

    static var speedTestResults: [SpeedTestResult] {
        let now = Date()
        return [
            SpeedTestResult(
                id: "speed-1",
                testedAt: now.addingTimeInterval(-25 * 60),
                downloadMbps: 92.4,
                uploadMbps: 38.7,
                latencyMs: 12,
                jitterMs: 3,
                server: "示例节点（占位数据）"
            ),
            SpeedTestResult(
                id: "speed-2",
                testedAt: now.addingTimeInterval(-6 * 3600),
                downloadMbps: 86.1,
                uploadMbps: 35.2,
                latencyMs: 15,
                jitterMs: 5,
                server: "示例节点（占位数据）"
            )
        ]
    }

    static let networkTools: [NetworkTool] = [
        NetworkTool(
            id: "tool-latency",
            name: "本地网关探测",
            summary: "检测 iPad 到电脑 8412 端口的连通性与往返延迟",
            systemImage: "dot.radiowaves.left.and.right",
            isImplemented: false,
            statusText: "待接入"
        ),
        NetworkTool(
            id: "tool-speed",
            name: "带宽测速",
            summary: "下行 / 上行 / 抖动测量，结果仅保存在内存",
            systemImage: "speedometer",
            isImplemented: false,
            statusText: "待接入"
        ),
        NetworkTool(
            id: "tool-port",
            name: "端口扫描",
            summary: "常见服务端口开放情况检查（仅限同一局域网）",
            systemImage: "network",
            isImplemented: false,
            statusText: "待接入"
        ),
        NetworkTool(
            id: "tool-dns",
            name: "DNS 查询",
            summary: "域名解析结果与响应时间",
            systemImage: "globe",
            isImplemented: false,
            statusText: "待接入"
        )
    ]

    // MARK: - 技能中心

    static let skills: [SkillItem] = [
        SkillItem(
            id: "skill-text",
            name: "文本处理",
            summary: "大小写转换、去重、字数统计等纯本地文本操作",
            category: .text,
            systemImage: "textformat",
            isFavorite: true,
            isEnabled: true
        ),
        SkillItem(
            id: "skill-regex",
            name: "正则提取",
            summary: "按正则批量提取文本中的结构化字段",
            category: .text,
            systemImage: "curlybraces",
            isFavorite: false,
            isEnabled: true
        ),
        SkillItem(
            id: "skill-file-clean",
            name: "文件整理",
            summary: "按类型 / 关键字归纳沙盒内文件，仅移动不删除",
            category: .file,
            systemImage: "folder.badge.gearshape",
            isFavorite: true,
            isEnabled: true
        ),
        SkillItem(
            id: "skill-hash",
            name: "文件校验",
            summary: "计算 MD5 / SHA256，用于比对传输完整性",
            category: .file,
            systemImage: "checkmark.shield",
            isFavorite: false,
            isEnabled: true
        ),
        SkillItem(
            id: "skill-ping",
            name: "连通性检测",
            summary: "电脑后端可达性检查，失败时给出排查步骤",
            category: .network,
            systemImage: "antenna.radiowaves.left.and.right",
            isFavorite: false,
            isEnabled: false
        ),
        SkillItem(
            id: "skill-json",
            name: "JSON 格式化",
            summary: "接口返回内容的美化与压缩，便于排查问题",
            category: .develop,
            systemImage: "chevron.left.forwardslash.chevron.right",
            isFavorite: false,
            isEnabled: true
        )
    ]
}
