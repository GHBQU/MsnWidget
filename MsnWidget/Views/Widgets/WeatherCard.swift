//
//  WeatherCard.swift
//  MsnWidget
//
//  天气预报卡片：「北京市」。展示实时气象 + 分时预报。
//  数据来源：MSN 天气公开接口（实时温度、天气码、分时降水）。
//

import SwiftUI

struct WeatherCard: View {
    @EnvironmentObject var theme: ThemeManager
    let weather: Weather?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if let weather {
                currentBlock(weather)
                Divider().opacity(0.5)
                hourlyBlock(weather.hourly)
            } else {
                loadingState
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .micaCard(dark: theme.isDarkMode, cornerRadius: 16)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "cloud.sun.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.yellow)
            Text(weather?.city ?? "天气")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
        }
    }

    /// 实时气象。
    private func currentBlock(_ w: Weather) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image(systemName: w.symbolName)
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(w.temperature)°")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                    Text(w.condition)
                        .font(.system(size: 13))
                        .foregroundColor(Color.subtitleColor(dark: theme.isDarkMode))
                }
            }
            if let headline = w.headline, !headline.isEmpty {
                Text(headline)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
        }
    }

    /// 分时预报。
    private func hourlyBlock(_ hourly: [HourlyForecast]) -> some View {
        HStack(spacing: 4) {
            ForEach(hourly.prefix(5)) { h in
                VStack(spacing: 4) {
                    Text(h.timeLabel)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Image(systemName: h.symbolName)
                        .font(.system(size: 16))
                        .foregroundStyle(.tint)
                    Text("\(h.temperature)°")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color.titleColor(dark: theme.isDarkMode))
                    Text("\(h.rainChance)%")
                        .font(.system(size: 9))
                        .foregroundColor(.blue)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var loadingState: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.secondary.opacity(0.25)).frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 6) {
                    RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.25)).frame(height: 26).frame(width: 80)
                    RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.18)).frame(height: 12).frame(width: 60)
                }
            }
            RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.15)).frame(height: 12).frame(maxWidth: .infinity)
        }
        .frame(height: 160)
        .overlay(ProgressView().controlSize(.small))
    }
}
