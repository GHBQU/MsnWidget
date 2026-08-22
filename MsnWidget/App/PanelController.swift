//
//  PanelController.swift
//  MsnWidget
//
//  负责创建并管理无边框、悬浮、置顶的 NSPanel。
//
//  面板定位：停靠在屏幕右侧，占满屏幕高度（类似 Windows 侧边小组件面板）。
//  视觉：无边框 + 透明背景 + 系统阴影，内部由 SwiftUI 的 Mica（NSVisualEffectView）
//       磨砂材质视图填充，从而呈现出「云母 / Mica」的悬浮质感。
//

import AppKit
import SwiftUI

final class PanelController {

    /// 悬浮面板本体。
    private let panel: NSPanel

    init<Content: View>(rootView: Content) {
        // 无边框面板样式。
        //  .borderless          —— 无标题栏、无圆角、无边框
        //  .fullSizeContentView —— 内容延伸到整块画布（配合透明背景）
        //  .nonactivatingPanel  —— 点击不抢夺焦点，像小组件一样悬浮
        let styleMask: NSWindow.StyleMask = [.borderless, .fullSizeContentView, .nonactivatingPanel]

        let panel = NSPanel(
            contentRect: .zero,
            styleMask: styleMask,
            backing: .buffered,
            defer: false
        )

        // 悬浮行为：置顶到普通窗口之上、跨多个桌面 Space、在全屏应用之上可见。
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false

        // 允许出现在所有 Space 以及全屏应用之上（类似系统小组件）。
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        // 透明、无阴影由 SwiftUI 卡片自绘（配合 Mica 半透明），窗口本身不绘制背景。
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false

        // 面板可被拖动（由 SwiftUI 顶部的拖拽区域触发 performDrag）。
        panel.isMovable = true
        panel.isMovableByWindowBackground = false

        // 用 NSHostingView 承载 SwiftUI 根视图。
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 560, height: 900)
        panel.contentView = hostingView

        self.panel = panel

        positionPanel()
    }

    /// 计算面板停靠位置：右侧、上下贴近屏幕边缘（可根据屏幕缩放比例自适应）。
    private func positionPanel() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }

        let visible = screen.visibleFrame
        let width: CGFloat = 680
        let height: CGFloat = visible.height + 8 // 顶部 / 底部留微小间隙

        // 右侧停靠，垂直居中。
        let x = visible.maxX - width + 12
        let y = visible.midY - height / 2

        panel.setFrame(NSRect(x: rint(x), y: rint(y), width: width, height: height), display: true)
    }

    /// 显示面板。
    func show() {
        panel.orderFrontRegardless()
    }

    /// 供 SwiftUI 通过环境变量获取，例如拖拽窗口。
    var window: NSPanel { panel }
}
