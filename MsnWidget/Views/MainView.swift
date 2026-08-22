//
//  MainView.swift
//  MsnWidget
//
//  根视图：整块「Mica」悬浮面板外观 + 左侧导航 + 右侧内容区。
//  左侧侧边栏提供【小组件 / 探索】切换控件；底部齿轮图标唤起设置面板。
//

import SwiftUI

/// 面板内可切换的区块。
enum Section: String, CaseIterable {
    case widgets = "小组件"
    case explore = "探索"
}

/// 根视图。
struct RootView: View {
    @EnvironmentObject var theme: ThemeManager

    @State private var section: Section = .widgets
    @State private var showSettings = false

    // 内容区视图模型常驻。
    @StateObject private var widgetsVM = WidgetsViewModel()
    @StateObject private var exploreVM = ExploreViewModel()

    var body: some View {
        HStack(spacing: 0) {
            SidebarView(section: $section, onGear: {
                withAnimation(.easeInOut(duration: 0.2)) { showSettings = true }
            })
            .environmentObject(theme)

            ZStack {
                if showSettings {
                    SettingsView(onBack: {
                        withAnimation(.easeInOut(duration: 0.2)) { showSettings = false }
                    })
                    .environmentObject(theme)
                } else {
                    switch section {
                    case .widgets:
                        WidgetsView(viewModel: widgetsVM)
                            .environmentObject(theme)
                    case .explore:
                        ExploreView(viewModel: exploreVM)
                            .environmentObject(theme)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
        // 整块 Mica 面板：圆角 + 磨砂 + 阴影。
        .background(
            ZStack {
                MicaEffectView(material: .underWindowBackground, blendingMode: .withinWindow, isEmphasized: true)
                Rectangle().fill(Color.cardBackground(dark: theme.isDarkMode))
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(theme.isDarkMode ? 0.12 : 0.35), lineWidth: 1)
        )
        .shadow(color: .black.opacity(theme.isDarkMode ? 0.55 : 0.28), radius: 22, x: 0, y: 10)
        // 顶边拖拽条：让无边框面板可以拖动，且不与标题/按钮/滚动冲突。
        .overlay(alignment: .top) {
            WindowDragArea()
                .frame(height: 12)
                .frame(maxWidth: .infinity)
        }
        .preferredColorScheme(AppKitTheme.colorScheme)
    }
}

/// 左侧导航条。
struct SidebarView: View {
    @EnvironmentObject var theme: ThemeManager
    @Binding var section: Section
    let onGear: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // 顶部应用标识（蓝色方砖代表“小组件”）。
            Image(systemName: "square.grid.2x2.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(
                    LinearGradient(colors: [.blue, .cyan], startPoint: .top, endPoint: .bottom)
                )
                .padding(.top, 18)
                .padding(.bottom, 26)

            ForEach(Section.allCases, id: \.self) { s in
                railButton(section: s)
            }

            Spacer()

            // 底部齿轮按钮：唤起设置面板。
            Button(action: onGear) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(theme.isDarkMode ? .white.opacity(0.75) : .black.opacity(0.6))
                    .frame(width: 44, height: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.secondary.opacity(0.12))
                    )
            }
            .buttonStyle(.plain)
            .padding(.bottom, 18)
        }
        .frame(width: 64)
        .frame(maxHeight: .infinity)
        .background(Color.black.opacity(theme.isDarkMode ? 0.20 : 0.04))
    }

    /// 单个导航按钮（小组件 / 探索）。
    private func railButton(section target: Section) -> some View {
        let isSelected = section == target
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) { section = target }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon(for: target))
                    .font(.system(size: 18, weight: .medium))
                Text(target.rawValue)
                    .font(.system(size: 10))
            }
            .foregroundColor(isSelected ? (theme.isDarkMode ? .white : .black) : .secondary)
            .frame(width: 52, height: 52)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.2) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.bottom, 6)
    }

    private func icon(for s: Section) -> String {
        switch s {
        case .widgets: return "square.grid.2x2"
        case .explore: return "safari"
        }
    }
}
