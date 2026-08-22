//
//  ExploreViewModel.swift
//  MsnWidget
//
//  「探索」信息流的数据仓库，支持无限滚动：
//  - 首次加载：抓取首页批次。
//  - 上拉触底：自动拉取下一批次并追加（不断切换 MSN 频道源）。
//

import Foundation
import Combine

@MainActor
final class ExploreViewModel: ObservableObject {

    @Published var items: [NewsItem] = []
    @Published var isInitialLoading = false
    @Published var isLoadingMore = false
    @Published var errorMessage: String?

    private var page = 0
    /// 防止重复触发加载。
    private var hasMore = true

    /// 首次加载。
    func loadInitial() async {
        guard items.isEmpty else { return }
        isInitialLoading = true
        errorMessage = nil

        do {
            let batch = try await MSNService.shared.fetchPage(0)
            items = batch
            page = 1
        } catch {
            errorMessage = error.localizedDescription
        }
        isInitialLoading = false
    }

    /// 追加下一批（无限滚动）。
    func loadMore() async {
        guard hasMore, !isLoadingMore, !isInitialLoading else { return }
        isLoadingMore = true

        let batch = (try? await MSNService.shared.fetchPage(page)) ?? []
        if batch.isEmpty {
            hasMore = false
        } else {
            // 依据 id 去重，避免重复项。
            var seen = Set(items.map { $0.id })
            let fresh = batch.filter { seen.insert($0.id).inserted }
            items.append(contentsOf: fresh)
            page += 1
        }
        isLoadingMore = false
    }

    /// 下拉刷新。
    func refresh() async {
        isInitialLoading = true
        let batch = (try? await MSNService.shared.fetchPage(0)) ?? []
        items = batch
        page = 1
        hasMore = true
        isInitialLoading = false
    }
}
