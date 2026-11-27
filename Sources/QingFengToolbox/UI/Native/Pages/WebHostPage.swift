//
//  WebHostPage.swift
//  清风工具箱 —— 完整网页版（原有 Web 界面）
//
//  说明：原生六页之外，改造前的 WKWebView 界面原样保留，从这里进入。
//        ContentView 与 WebViewContainer 均未做任何删改。
//

import SwiftUI

struct WebHostPage: View {

    @Environment(\.qfTheme) private var theme

    var body: some View {
        ContentView()
            .navigationTitle("完整网页版")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}
