//
//  StockCard.swift
//  MsnWidget
//
//  股票卡片：「为你推荐」。展示大盘指数与个股真实行情。
//  红涨绿跌（A 股习惯）。
//

import SwiftUI

struct StockCard: View {
    @EnvironmentObject var theme: ThemeManager
    let quotes: [StockQuote]

    // 股票卡片显示的索引（上证 / 茅台在接口无数据时仍保留条目，便于展示空态）。
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            if quotes.isEmpty {
                emptyState
            } else {
                // 只展示前 4 条，避免卡片过高。
                ForEach(Array(quotes.prefix(6))) { q in
                    StockRow(quote: q, dark: theme.isDarkMode)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .micaCard(dark: theme.isDarkMode, cornerRadius: 16)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.green)
            Text("为你推荐")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
        }
    }

    /// 加载 / 空态：纯骨架（不包含任何硬编码行情或占位文本），待真实数据加载后替换。
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.22)).frame(width: 72, height: 12)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.16)).frame(width: 46, height: 9)
                    }
                    Spacer()
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.22)).frame(width: 48, height: 12)
                }
            }
        }
        .opacity(0.9)
    }
}

/// 单只股票的一行。
private struct StockRow: View {
    let quote: StockQuote
    let dark: Bool

    private var percentColor: Color {
        // A 股习惯：红涨绿跌。
        quote.isUp ? Color(red: 0.92, green: 0.28, blue: 0.24)
                   : Color(red: 0.16, green: 0.74, blue: 0.44)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(quote.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color.titleColor(dark: dark))
                Spacer()
                Text(percentText)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(percentColor)
            }
            HStack {
                Text(quote.symbol)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Spacer()
                Text(priceText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Color.subtitleColor(dark: dark))
            }
        }
        .padding(.vertical, 2)
    }

    private var percentText: String {
        String(format: "%+.2f%%", quote.changePercent)
    }
    private var priceText: String {
        String(format: "%.2f", quote.last)
    }
}
