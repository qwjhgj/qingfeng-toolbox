//
//  QFHaptics.swift
//  清风工具箱 —— 触感反馈封装
//
//  只在关键节点触发（按钮点击、开始测速、开关切换、测试完成），不做全局滥用。
//  用 canImport(UIKit) 包裹，保证在无 UIKit 环境（命令行静态检查）下也能通过解析。
//

import Foundation

#if canImport(UIKit)
import UIKit
#endif

enum QFHaptics {

    /// 轻触反馈：普通按钮点击
    static func tap() {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    /// 中等反馈：启动一个耗时任务（如测速）
    static func impact() {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    /// 选择反馈：Picker / Slider / Toggle 变化
    static func selection() {
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    /// 成功反馈
    static func success() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    /// 警告 / 失败反馈
    static func warning() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }
}
