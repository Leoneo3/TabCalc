# TabCalc 隨手計

[下載最新版本 · Download](https://github.com/Leoneo3/TabCalc/releases/latest)

macOS 14 或以上的繁體中文選單列工具，支援 Apple Silicon 和 Intel。

## 安裝與使用

打開 TabCalc.pkg 安裝，或解壓 TabCalc.zip 並將 TabCalc.app 拖到「應用程式」。可拖動視窗。按紅色關閉鈕或 ⌘W 關閉視窗，從 Dock 或選單列 ± 圖示重開。按 ⌘Q 完全退出。此版本僅作本機臨時簽署，未經 Apple 公證，從網絡下載後可能被 macOS 攔截。可自行檢查原始碼並在本機編譯。

- **計數機** 按輸入次序運算，支援百分比、正負號和複製結果。例如 100 + 10 % = 110。
- **單位轉換** 支援長度、面積、重量、溫度、容量和速度，可對調單位。
- **貨幣兌換** 預設港元換美元，提供 20 種貨幣選項。進入分頁時及停留期間每分鐘向 [Coinbase](https://docs.cdp.coinbase.com/coinbase-app/track-apis/exchange-rates) 查詢美元基準匯率，亦可手動更新。只傳送基準貨幣，輸入金額在本機換算。時間為成功取得資料的時間，報價只供參考，並非銀行成交價。連線失敗時顯示本機快取，缺少報價時顯示「—」。
- **通知中心** 首次開啟 App 後按右上角日期，在「編輯小工具」搜尋 TabCalc，加入中型小工具。顯示美元、人民幣和日圓兌港元，按下方捷徑開啟對應分頁。小工具獨立取得及快取報價，每半小時要求刷新，實際時間由 macOS 決定。部分系統可能不載入臨時簽署的擴充功能。

## 本機編譯

使用包含 macOS 14 或更新 SDK 的 Apple Command Line Tools，在原始碼目錄執行以下指令。建置結果位於 build/。

```sh
bash build.sh
swiftc Core.swift Tests.swift -o build/tests
build/tests
build/tests --live
```

最後一項測試會連線查詢匯率。
