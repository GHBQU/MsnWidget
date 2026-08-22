//
//  WidgetsViewModel.swift
//  MsnWidget
//
//  「小组件」视图的数据仓库：同时驱动股票 / 天气 / 游戏 / 热点资讯四张卡片。
//  使用结构化并发并行拉取，避免互相等待。
//

import Foundation
import Combine

@MainActor
final class WidgetsViewModel: ObservableObject {

    @Published var quotes: [StockQuote] = []
    @Published var weather: Weather?
    @Published var games: [GameInfo] = []
    @Published var topNews: [NewsItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    /// 首次加载全部小组件数据。
    func loadAll() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil

        // 并行拉取四类数据。
        async let stocks: Void = loadStocks()
        async let weather: Void = loadWeather()
        async let games: Void = loadGames()
        async let news: Void = loadTopNews()
        _ = await (stocks, weather, games, news)

        isLoading = false
    }

    private func loadStocks() async {
        quotes = (try? await StockService.shared.fetchQuotes()) ?? []
    }

    private func loadWeather() async {
        weather = await WeatherService.shared.fetchWeather()
    }

    private func loadGames() async {
        games = (try? await GameService.shared.fetchGames()) ?? []
    }

    private func loadTopNews() async {
        // 首页热点：MSN 要闻优先，失败回退真实公开新闻源。
        topNews = await MSNService.shared.fetchTopNews()
    }
}
