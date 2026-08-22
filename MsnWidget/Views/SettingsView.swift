//
//  SettingsView.swift
//  MsnWidget
//
//  设置面板。
//
//  强制行为：
//  - 「了解详细信息 / 提供反馈 / 使用条款 / 消费者健康隐私 / 隐私声明」
//    点击一律用 NSWorkspace 唤起默认浏览器打开 https://www.bilibili.com/video/BV1GJ411x7h7/
//  - 「探索」「悬停时打开」为 UI 展示用开关，保留切换动画，但不对接系统底层功能。
//

import SwiftUI

/// 设置面板跳转的统一链接。
private let settingsLink = "https://www.bilibili.com/video/BV1GJ411x7h7/"

struct SettingsView: View {
    @EnvironmentObject var theme: ThemeManager
    let onBack: () -> Void

    // 两个仅做 UI 展示的开关（不调用系统底层）。
    @State private var exploreEnabled = true
    @State private var hoverOpenEnabled = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                // 仪表板
                settingsSection(title: "仪表板") {
                    settingRow(label: "探索", subtitle: "Microsoft Start 源") {
                        Toggle("", isOn: $exploreEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                    divider
                    rowButton(label: "从 Microsoft Store 获取更多仪表板", trailing: "浏览仪表板") {
                        URLOpener.open(settingsLink)
                    }
                }

                // 更多设置
                settingsSection(title: "更多设置") {
                    rowButton(label: "通知", subtitle: "管理小组件和磁贴中的任务栏通知", trailingIcon: "chevron.right") {
                        URLOpener.open(settingsLink)
                    }
                    divider
                    settingRow(label: "悬停时打开", subtitle: "将鼠标悬停在任务栏图标上时打开") {
                        Toggle("", isOn: $hoverOpenEnabled)
                            .labelsHidden()
                            .toggleStyle(.switch)
                    }
                }

                // 关于
                settingsSection(title: "关于") {
                    rowButton(label: "小组件", subtitle: "版本: 526.21900.40.0", trailingIcon: "chevron.up") {
                        URLOpener.open(settingsLink)
                    }
                    divider
                    actionRow("了解详细信息")
                    actionRow("提供反馈")
                    actionRow("使用条款")
                    actionRow("消费者健康隐私")
                    actionRow("隐私声明")
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: 头部（返回 + 标题）

    private var header: some View {
        HStack(spacing: 12) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.subtitleColor(dark: theme.isDarkMode))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.secondary.opacity(0.15)))
            }
            .buttonStyle(.plain)
            Text("设置")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
            Spacer()
        }
    }

    // MARK: 区块容器

    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.secondary.opacity(0.10))
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var divider: some View {
        Divider().padding(.leading, 16).opacity(0.5)
    }

    // MARK: 行组件

    /// 可点击行，右侧可为文字或图标。
    private func rowButton(label: String, subtitle: String? = nil,
                           trailing: String? = nil, trailingIcon: String? = "chevron.right",
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                if let trailing {
                    Text(trailing)
                        .font(.system(size: 13))
                        .foregroundColor(Color.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule().fill(Color.secondary.opacity(0.15))
                        )
                } else if let trailingIcon {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 带右侧自定义视图的行（用于放置开关）。
    private func settingRow<Content: View>(label: String, subtitle: String? = nil,
                                           @ViewBuilder trailing: () -> Content) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    /// 设置中的可点击条目（统一跳转）。
    private func actionRow(_ label: String) -> some View {
        Button {
            URLOpener.open(settingsLink)
        } label: {
            HStack {
                Text(label)
                    .font(.system(size: 14))
                    .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                Spacer()
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
