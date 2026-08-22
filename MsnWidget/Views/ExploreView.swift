//
//  ExploreView.swift
//  MsnWidget
//
//  「探索」视图：MSN 新闻信息流，支持无限滚动。
//  - 向下滚动到底部自动拉取下一批真实 MSN 新闻（持续切换频道源）。
//  - 符合规范：本视图**不渲染**任何「新外观」按钮。
//  - 顶部问候语根据当前时间自动变化。
//

import SwiftUI

struct ExploreView: View {
    @EnvironmentObject var theme: ThemeManager
    @ObservedObject var viewModel: ExploreViewModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                header

                if viewModel.items.isEmpty {
                    if viewModel.isInitialLoading {
                        loadingPlaceholder
                    } else {
                        emptyState
                    }
                } else {
                    ForEach(Array(viewModel.items.enumerated()), id: \.element.id) { index, item in
                        NewsFeedCard(item: item, dark: theme.isDarkMode, onOpen: { URLOpener.open($0.link) })
                            .onAppear {
                                // 触底加载：最后一个 item 出现时拉取下一批。
                                if index == viewModel.items.count - 1 {
                                    Task { await viewModel.loadMore() }
                                }
                            }
                    }

                    if viewModel.isLoadingMore {
                        HStack {
                            Spacer()
                            ProgressView().controlSize(.small)
                            Spacer()
                        }
                        .padding(.vertical, 12)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.0))
        .refreshable { await viewModel.refresh() }
        .task { await viewModel.loadInitial() }
    }

    /// 顶部问候 + 刷新按钮。规范要求：不显示「新外观」。
    private var header: some View {
        HStack {
            Text(greeting)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
            Spacer()
            Button {
                Task { await viewModel.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.subtitleColor(dark: theme.isDarkMode))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.secondary.opacity(0.15)))
            }
            .buttonStyle(.plain)
        }
    }

    /// 依据当前时间生成问候语，姓名取 macOS 系统账号的真实名（NSFullUserName），不再硬编码。
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let base: String
        switch hour {
        case 5..<11: base = "早上好"
        case 11..<13: base = "中午好"
        case 13..<18: base = "下午好"
        default: base = "晚上好"
        }
        let name = NSFullUserName().trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? base : "\(base), \(name)"
    }

    private var loadingPlaceholder: some View {
        VStack(spacing: 12) {
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.secondary.opacity(0.15))
                    .frame(height: 180)
            }
        }
        .padding(.top, 8)
    }

    private var emptyState: some View {
        HStack {
            Spacer()
            VStack(spacing: 12) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 30))
                    .foregroundColor(.secondary)
                Text("暂无内容")
                    .foregroundColor(.secondary)
                Button("重试") { Task { await viewModel.refresh() } }
                    .buttonStyle(.plain)
                    .foregroundColor(Color.accentColor)
            }
            .padding(.vertical, 60)
            Spacer()
        }
    }
}

/// 信息流中的一条新闻卡片。
private struct NewsFeedCard: View {
    let item: NewsItem
    let dark: Bool
    let onOpen: (NewsItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImageView(url: item.imageURL)
                .frame(height: 160)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            HStack(spacing: 6) {
                categoryTag
                Text(item.source.isEmpty ? "资讯" : item.source)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if let date = item.publishedDate {
                    Text("· \(Self.relativeString(from: date))")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }

            Button {
                onOpen(item)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.titleColor(dark: dark))
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                    if !item.summary.isEmpty {
                        Text(item.summary)
                            .font(.system(size: 13))
                            .foregroundColor(Color.subtitleColor(dark: dark))
                            .lineLimit(2)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .micaCard(dark: dark, cornerRadius: 16)
    }

    private var categoryTag: some View {
        Text(categoryName)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(AppTheme.categoryColor(by: item.category)))
    }

    private var categoryName: String {
        switch item.category {
        case "tech": return "科技"
        case "money": return "财经"
        case "sport": return "体育"
        case "travel": return "旅游"
        case "breaking": return "要闻"
        default: return item.category.isEmpty ? "新闻" : item.category
        }
    }

    static func relativeString(from date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }
}

/// 分类配色。
enum AppTheme {
    static func categoryColor(by category: String) -> Color {
        switch category {
        case "tech": return .blue
        case "money": return .green
        case "sport": return .orange
        case "travel": return .purple
        case "breaking": return .red
        default: return .gray
        }
    }
}
