//
//  PermissionLevel.swift
//  清风工具箱 iOS 原生壳 —— 权限三级模型
//
//  设计目标：一套代码在三种设备环境下自适应，能力按级别逐级放开。
//
//    ┌ 普通沙盒（sandbox）   ：App Store / 自签安装的常规环境
//    │                        → 只能用沙盒目录、App 组、快捷指令跳转
//    ├ 受管设备（managed）   ：「受监管」的 MDM 环境（企业/学校配发设备）
//    │                        → 额外放开由 MDM 下发的策略项与受管配置读取
//    └ 已越狱（jailbroken）  ：设备已越狱
//                             → 预留高级控制项（系统级文件、进程控制、常驻守护），
//                               当前骨架只做「识别 + 能力声明」，不实现任何越狱专属功能
//
//  说明：本模块只做本地判定，不上报、不联网、不落地任何检测结果。
//

import Foundation

/// 设备所处的权限级别
enum PermissionLevel: String, CaseIterable, Identifiable {

    /// 普通沙盒环境
    case sandbox
    /// 受管（MDM / 受监管）环境
    case managed
    /// 已越狱
    case jailbroken

    var id: String { rawValue }

    /// 中文名称
    var title: String {
        switch self {
        case .sandbox:    return "普通沙盒"
        case .managed:    return "受管设备"
        case .jailbroken: return "已越狱"
        }
    }

    /// 一句话说明，用于界面展示
    var summary: String {
        switch self {
        case .sandbox:
            return "常规 App 沙盒环境，仅提供沙盒目录读写、App 组共享与快捷指令跳转能力。"
        case .managed:
            return "检测到 MDM 受管配置，在沙盒能力基础上额外放开策略项与受管配置读取。"
        case .jailbroken:
            return "检测到越狱特征，已放开高级控制能力的入口（当前版本仅占位，未实现越狱专属功能）。"
        }
    }

    /// 能力等级序号（数值越大能力越高，便于做「是否满足某能力」的比较）
    var rank: Int {
        switch self {
        case .sandbox:    return 0
        case .managed:    return 1
        case .jailbroken: return 2
        }
    }

    /// 该级别下允许使用的能力集合
    var capabilities: [Capability] {
        switch self {
        case .sandbox:
            return [.sandboxFileAccess, .appGroupShared, .shortcutBridge]
        case .managed:
            return [.sandboxFileAccess, .appGroupShared, .shortcutBridge,
                    .managedPolicy, .managedConfiguration]
        case .jailbroken:
            return [.sandboxFileAccess, .appGroupShared, .shortcutBridge,
                    .managedPolicy, .managedConfiguration,
                    .advancedFileSystem, .advancedProcessControl, .advancedDaemonHost]
        }
    }

    /// 是否具备某项能力
    func has(_ capability: Capability) -> Bool {
        capabilities.contains(capability)
    }
}

/// 能力项（后续功能接入时，统一用它做开关判断）
enum Capability: String, CaseIterable, Identifiable {

    // —— 普通环境即可用 ——
    /// 沙盒内文件读写（Documents / Library / tmp）
    case sandboxFileAccess
    /// App 组共享容器（与扩展、其他 App 交换文件）
    case appGroupShared
    /// 快捷指令（Shortcuts）跳转与 URL Scheme 唤起
    case shortcutBridge

    // —— 受管（MDM）环境额外放开 ——
    /// 由 MDM 下发的策略项
    case managedPolicy
    /// 读取 MDM 受管配置（com.apple.configuration.managed）
    case managedConfiguration

    // —— 越狱环境额外放开（当前仅占位，未实现） ——
    /// 系统级文件系统访问（越狱专属，未实现）
    case advancedFileSystem
    /// 进程控制（越狱专属，未实现）
    case advancedProcessControl
    /// 常驻守护进程（越狱专属，未实现）
    case advancedDaemonHost

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sandboxFileAccess:    return "沙盒文件读写"
        case .appGroupShared:       return "App 组共享"
        case .shortcutBridge:       return "快捷指令跳转"
        case .managedPolicy:        return "MDM 策略项"
        case .managedConfiguration: return "受管配置读取"
        case .advancedFileSystem:   return "系统级文件访问"
        case .advancedProcessControl: return "进程控制"
        case .advancedDaemonHost:   return "常驻守护进程"
        }
    }

    /// 是否已实现（越狱专属能力当前统一为 false，只留扩展点）
    var isImplemented: Bool {
        switch self {
        case .advancedFileSystem, .advancedProcessControl, .advancedDaemonHost:
            return false
        default:
            return true
        }
    }
}
