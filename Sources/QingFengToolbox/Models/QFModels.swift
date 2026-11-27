//
//  QFModels.swift
//  清风工具箱 —— 原生界面数据模型（第一阶段：静态占位结构）
//
//  说明：
//    • 这里只定义数据结构与展示用格式化，不含任何网络逻辑；
//      真正取数统一走 Services/QFBackendService.swift 里的协议。
//    • 权限三级模型沿用 Permission/PermissionLevel.swift 中已有的
//      PermissionLevel 与 Capability，不重复定义，避免同名符号冲突。
//

import Foundation

// MARK: - 格式化工具

enum QFFormatters {

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        // 与 Linux / iOS 的 locale 无关，固定数字格式，避免出现本地化差异
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter
    }()

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.includesUnit = true
        return formatter
    }()

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    /// 短日期时间：09-13 14:05
    static func dateTime(_ date: Date) -> String {
        dateTimeFormatter.string(from: date)
    }

    /// 字节数转可读文本：24.6 MB
    static func bytes(_ value: Int64) -> String {
        guard value > 0 else { return "--" }
        return byteFormatter.string(fromByteCount: value)
    }

    /// 相对时间：3 分钟前
    static func relative(_ date: Date) -> String {
        relativeFormatter.localizedString(for: date, relativeTo: Date())
    }

    /// 保留一位小数
    static func decimal(_ value: Double) -> String {
        String(format: "%.1f", value)
    }
}

// MARK: - 首页概览

/// 首页汇总（一次取数即可渲染整页）
struct HomeSummary: Identifiable {
    let id: String
    /// 应用名
    let appName: String
    /// 版本描述
    let versionText: String
    /// 问候语
    let greeting: String
    /// 指标块
    let metrics: [HomeMetric]
    /// 最近动态
    let activities: [ActivityItem]
}

/// 首页指标块
struct HomeMetric: Identifiable, Hashable {
    let id: String
    let title: String
    /// 主数值（已格式化的字符串，便于直接展示）
    let value: String
    /// 单位
    let unit: String
    /// 补充说明
    let caption: String
    /// SF Symbols 名称
    let systemImage: String
}

/// 最近动态条目
struct ActivityItem: Identifiable, Hashable {
    let id: String
    let title: String
    let detail: String
    let timestamp: Date
    let systemImage: String

    /// 相对时间文本
    var timeText: String { QFFormatters.relative(timestamp) }
}

// MARK: - AI 助手

/// AI 模型提供方
struct AIProvider: Identifiable, Hashable {
    let id: String
    /// 展示名
    let name: String
    /// 厂商 / 来源说明
    let vendor: String
    /// 可用模型数量
    let modelCount: Int
    /// SF Symbols 名称
    let systemImage: String
    /// 是否启用（界面上用原生 Toggle 切换，仅改本地状态）
    var isEnabled: Bool
}

/// 对话消息（仅用于界面预览）
struct ChatMessage: Identifiable, Hashable {

    enum Role: String, Hashable {
        case user
        case assistant

        var title: String {
            switch self {
            case .user:      return "我"
            case .assistant: return "助手"
            }
        }
    }

    let id: String
    let role: Role
    let text: String
    let timestamp: Date
}

// MARK: - 文件管理

/// 文件类型（决定图标与说明文字）
enum FileKind: String, CaseIterable, Hashable {

    case folder
    case document
    case image
    case archive
    case code
    case media
    case other

    var title: String {
        switch self {
        case .folder:   return "文件夹"
        case .document: return "文档"
        case .image:    return "图片"
        case .archive:  return "压缩包"
        case .code:     return "代码"
        case .media:    return "音视频"
        case .other:    return "其他"
        }
    }

    var systemImage: String {
        switch self {
        case .folder:   return "folder.fill"
        case .document: return "doc.text.fill"
        case .image:    return "photo.fill"
        case .archive:  return "archivebox.fill"
        case .code:     return "chevron.left.forwardslash.chevron.right"
        case .media:    return "play.rectangle.fill"
        case .other:    return "doc.fill"
        }
    }
}

/// 文件条目
struct FileEntry: Identifiable, Hashable {
    let id: String
    let name: String
    let kind: FileKind
    /// 文件大小（字节），文件夹为 0
    let sizeBytes: Int64
    let modifiedAt: Date
    /// 沙盒内相对路径（展示用，不含真实绝对路径）
    let path: String
    /// 父级 id，根目录为 nil
    let parentID: String?
    /// 文件夹内条目数（非文件夹为 0）
    let childCount: Int

    var isFolder: Bool { kind == .folder }

    var sizeText: String {
        isFolder ? "\(childCount) 项" : QFFormatters.bytes(sizeBytes)
    }

    var modifiedText: String { QFFormatters.dateTime(modifiedAt) }
}

/// 文件列表排序方式
enum FileSortOrder: String, CaseIterable, Identifiable {
    case name
    case size
    case modified

    var id: String { rawValue }

    var title: String {
        switch self {
        case .name:     return "按名称"
        case .size:     return "按大小"
        case .modified: return "按修改时间"
        }
    }
}

// MARK: - 网络工具

/// 单次测速结果
struct SpeedTestResult: Identifiable, Hashable {
    let id: String
    let testedAt: Date
    /// 下行（Mbps）
    let downloadMbps: Double
    /// 上行（Mbps）
    let uploadMbps: Double
    /// 延迟（ms）
    let latencyMs: Int
    /// 抖动（ms）
    let jitterMs: Int
    /// 测速节点说明
    let server: String

    var downloadText: String { QFFormatters.decimal(downloadMbps) }
    var uploadText: String { QFFormatters.decimal(uploadMbps) }
    var timeText: String { QFFormatters.dateTime(testedAt) }
}

/// 网络工具入口
struct NetworkTool: Identifiable, Hashable {
    let id: String
    let name: String
    let summary: String
    let systemImage: String
    /// 功能是否已实现（未实现的只展示入口，不提供操作）
    let isImplemented: Bool
    /// 状态文字（如「待接入」「可用」）
    let statusText: String
}

// MARK: - 技能中心

/// 技能分类
enum SkillCategory: String, CaseIterable, Identifiable, Hashable {
    case all
    case text
    case file
    case network
    case develop

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all:     return "全部"
        case .text:    return "文本"
        case .file:    return "文件"
        case .network: return "网络"
        case .develop: return "开发"
        }
    }
}

/// 技能条目
struct SkillItem: Identifiable, Hashable {
    let id: String
    let name: String
    let summary: String
    let category: SkillCategory
    let systemImage: String
    /// 是否已收藏
    var isFavorite: Bool
    /// 是否启用
    var isEnabled: Bool
}
