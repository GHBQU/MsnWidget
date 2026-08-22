//
//  GameCard.swift
//  MsnWidget
//
//  游戏卡片：「游戏」。以 2 行 x 3 列的方块瓷砖展示推荐游戏。
//  若 MSN 游戏接口未返回数据，则展示分类色块（仅结构占位，非虚假数据）。
//

import SwiftUI

struct GameCard: View {
    @EnvironmentObject var theme: ThemeManager
    let games: [GameInfo]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.purple)
                Text("游戏")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                Spacer()
                Text("发现更多精彩游戏")
                    .font(.system(size: 11))
                    .foregroundColor(Color.accentColor)
            }

            LazyVGrid(columns: columns, spacing: 8) {
                if games.isEmpty {
                    // 无数据时的纯色块占位（不含任何虚假游戏名）。
                    ForEach(Array(placeholderTints.enumerated()), id: \.offset) { _, tint in
                        GameTile(title: "", imageURL: nil, tint: tint, dark: theme.isDarkMode)
                    }
                } else {
                    ForEach(Array(games.prefix(6))) { g in
                        GameTile(title: g.title, imageURL: g.imageURL, tint: g.tint, dark: theme.isDarkMode)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .micaCard(dark: theme.isDarkMode, cornerRadius: 16)
    }

    /// 无数据时的纯色块（仅占位，不做任何文本展示）。
    private var placeholderTints: [String] {
        ["0,0.6,1", "0.95,0.6,0.1", "0.4,0.7,0.4", "0.8,0.3,0.3", "0.5,0.5,0.9", "0.3,0.7,0.8"]
    }
}

/// 一个游戏方块瓷砖。
struct GameTile: View {
    let title: String
    let imageURL: URL?
    let tint: String
    let dark: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let imageURL {
                RemoteImageView(url: imageURL)
                    .frame(height: 66)
                    .frame(maxWidth: .infinity)
            } else {
                LinearGradient(
                    colors: [color, color.opacity(0.6)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .frame(height: 66)
                .frame(maxWidth: .infinity)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            Group {
                if !title.isEmpty {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .background(
                            LinearGradient(colors: [.clear, .black.opacity(0.45)],
                                           startPoint: .top, endPoint: .bottom)
                        )
                }
            }
        )
        .frame(height: 66)
    }

    /// 解析 `"r,g,b"` 颜色的占位。
    private var color: Color {
        let parts = tint.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        if parts.count == 3 {
            return Color(red: parts[0], green: parts[1], blue: parts[2])
        }
        return .accentColor
    }
}
