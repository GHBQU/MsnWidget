//
//  GameService.swift
//  MsnWidget
//
//  游戏服务——与参考实现一致，采用 **Steam 实时热门**（并发在线榜 + 官方头图）。
//  原生 URLSession，无 Key、真实数据。
//
//  - 热门榜单：`ISteamChartsService/GetGamesByConcurrentPlayers/v1` 取在线人数 top N 的 appid。
//  - 官方头图：`cdn.cloudflare.steamstatic.com/steam/apps/{appid}/header.jpg`（真实游戏封面）。
//  - 名称：`store.steampowered.com/api/appdetails` 解析；若该接口不可用，则仅展示头图（无虚假名称）。
//

import Foundation

final class GameService {

    static let shared = GameService()
    private init() {}

    private let count = 6

    /// 拉取推荐游戏列表。
    func fetchGames() async throws -> [GameInfo] {
        // 1) 取 Steam 实时并发榜的 top N appid。
        guard let chartsURL = URL(string: "https://api.steampowered.com/ISteamChartsService/GetGamesByConcurrentPlayers/v1"),
              let data = try? await APIClient.shared.getData(from: chartsURL),
              let appids = parseAppids(data) else {
            return []
        }

        let top = Array(appids.prefix(count))
        let games = top.map { appid in
            GameInfo(id: String(appid),
                     title: "",
                     imageURL: URL(string: "https://cdn.cloudflare.steamstatic.com/steam/apps/\(appid)/header.jpg"),
                     category: "热门",
                     tint: "steam")
        }

        // 2) 尝试补全真实游戏名（失败则保留空标题，仅展示头图）。
        let named = await attachNames(to: games)
        return named.isEmpty ? games : named
    }

    private func parseAppids(_ data: Data) -> [Int]? {
        struct Response: Decodable {
            struct Inner: Decodable {
                struct Rank: Decodable { let appid: Int? }
                let ranks: [Rank]?
            }
            let response: Inner?
        }
        guard let parsed = try? APIClient.shared.decode(Response.self, from: data) else { return nil }
        return (parsed.response?.ranks ?? []).compactMap { $0.appid }
    }

    /// 通过 Steam appdetails 补全游戏名。
    private func attachNames(to games: [GameInfo]) async -> [GameInfo] {
        let appids = games.compactMap { Int($0.id) }
        guard !appids.isEmpty else { return games }
        let joined = appids.map(String.init).joined(separator: ",")
        guard let url = URL(string: "https://store.steampowered.com/api/appdetails?appids=\(joined)&filters=basic"),
              let data = try? await APIClient.shared.getData(from: url) else {
            return games
        }

        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return games
        }

        return games.map { game in
            var g = game
            if let item = raw[game.id] as? [String: Any],
               let d = item["data"] as? [String: Any],
               let name = d["name"] as? String, !name.isEmpty {
                g.title = name
            }
            return g
        }
    }
}
