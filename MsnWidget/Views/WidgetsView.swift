//
//  WidgetsView.swift
//  MsnWidget
//
//  「小组件」视图：股票卡 + 热点资讯卡 + 天气预报卡 + 游戏卡。
//  进入视图时自动拉取 MSN 真实数据；失败时卡片呈现空态，可下拉刷新。
//

import SwiftUI

struct WidgetsView: View {
    @EnvironmentObject var theme: ThemeManager
    @ObservedObject var viewModel: WidgetsViewModel

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header

                LazyVGrid(columns: gridColumns, spacing: 12) {
                    StockCard(quotes: viewModel.quotes)
                        .environmentObject(theme)
                    NewsCard(items: viewModel.topNews, onOpen: { URLOpener.open($0.link) })
                        .environmentObject(theme)
                    WeatherCard(weather: viewModel.weather)
                        .environmentObject(theme)
                    GameCard(games: viewModel.games)
                        .environmentObject(theme)
                        .gridCellColumns(3)
                }

                if !viewModel.isLoading, viewModel.quotes.isEmpty {
                    Button {
                        Task { await viewModel.loadAll() }
                    } label: {
                        Label("重新加载", systemImage: "arrow.clockwise")
                            .font(.system(size: 13))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(Color.accentColor)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task { await viewModel.loadAll() }
    }

    private var header: some View {
        HStack {
            Text("小组件")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
            Spacer()
            Button {
                Task { await viewModel.loadAll() }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(Color.subtitleColor(dark: theme.isDarkMode))
                    .frame(width: 26, height: 26)
                    .background(
                        Circle().fill(Color.secondary.opacity(0.15))
                    )
            }
            .buttonStyle(.plain)
        }
    }
}
