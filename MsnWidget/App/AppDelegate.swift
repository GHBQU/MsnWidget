//
//  AppDelegate.swift
//  MsnWidget
//
//  应用生命周期入口（AppKit 侧）。
//
//  说明：
//  - 本应用为「SwiftUI + AppKit 混合」开发。AppKit 负责承载无边框悬浮 NSPanel，
//    SwiftUI 负责 UI 绘制与交互。
//  - AppDelegate 在 `applicationDidFinishLaunching` 中创建悬浮面板，并把 SwiftUI
//    的根视图嵌入到 NSHostingView 中。
//  - 监听系统主题（浅色 / 深色）切换，实时刷新 UI。
//

import AppKit
import SwiftUI

/// 入口点定义在 `main.swift`（纯 AppKit 启动，无需 Storyboard）。
/// AppDelegate 负责创建悬浮 NSPanel 并把 SwiftUI 根视图嵌入其中。
final class AppDelegate: NSObject, NSApplicationDelegate {

    /// 悬浮面板控制器（负责 NSPanel 的创建、定位与生命周期）。
    private var panelController: PanelController?

    /// 主题管理器（监听系统外观变化，驱动 Mica 材质与配色实时刷新）。
    private let theme = ThemeManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 设置应用的激活策略：regular 表示它会在 Dock / Cmd+Tab 中出现，便于测试与退出。
        // 如需更像「悬浮小组件」的感觉，可改为 .accessory（不占用 Dock，不抢焦点）。
        NSApp.setActivationPolicy(.regular)

        // 创建悬浮面板。
        let controller = PanelController(rootView: RootView().environmentObject(theme))
        self.panelController = controller

        // 让全局单例主题管理器常驻，避免被提前释放。
        theme.startMonitoring()

        // 显示面板（悬浮置顶，不抢焦点）。
        controller.show()

        // 激活应用，使面板能够接收鼠标事件。
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // 面板关闭时即退出应用（悬浮面板的常见行为）。
        return true
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }
}
