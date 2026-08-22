//
//  NewsCard.swift
//  MsnWidget
//
//  热点资讯卡片：「必应上的热点」。展示 MSN 头条新闻（含配图 / 来源 / 标题）。
//

import SwiftUI

struct NewsCard: View {
    @EnvironmentObject var theme: ThemeManager
    let items: [NewsItem]
    let onOpen: (NewsItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if let first = items.first {
                NewsHighlight(item: first, dark: theme.isDarkMode, onOpen: onOpen)
            } else {
                placeholder
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .micaCard(dark: theme.isDarkMode, cornerRadius: 16)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "flame.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.orange)
            Text("必应上的热点")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
        }
    }

    private var placeholder: some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 90)
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 14)
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.secondary.opacity(0.18))
                .frame(height: 12)
                .frame(width: 120)
        }
    }
}

/// 头条高亮（图片 + 标题 + 来源）。
private struct NewsHighlight: View {
    let item: NewsItem
    let dark: Bool
    let onOpen: (NewsItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImageView(url: item.imageURL)
                .frame(height: 96)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(item.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color.titleColor(dark: dark))
                .lineLimit(2)

            HStack(spacing: 4) {
                Text(item.source.isEmpty ? "热点" : item.source)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                if let date = item.publishedDate {
                    Text("· \(Self.relativeString(from: date))")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button {
                    onOpen(item)
                } label: {
                    Text("查看详情")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.accentColor)
                }
                .buttonStyle(.plain)
            }
        }
    }

    static func relativeString(from date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }
}
