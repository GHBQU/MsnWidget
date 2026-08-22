//
//  GameModels.swift
//  MsnWidget
//
//  游戏数据模型，用于「游戏」卡片（游戏方块瓷砖网格）。
//  数据源：MSN 游戏中心公开分类接口。
//

import Foundation

/// 一款推荐游戏。
struct GameInfo: Identifiable, Hashable, Sendable {
    let id: String
    /// 游戏名（部分接口可能暂缺，可后补）。
    var title: String
    /// 封面 / 图标 URL（可能为空）。
    var imageURL: URL?
    /// 分类或玩法标签。
    var category: String
    /// 瓷砖背景色（无封面时作为占位色）。
    var tint: String
}

/// MSN 游戏列表响应。
struct MSNGameResponse: Decodable {
    struct Game: Decodable {
        let id: String?
        let title: String?
        let imageURL: String?
        let category: String?
    }
    let games: [Game]
}
