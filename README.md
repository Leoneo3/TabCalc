# TabCalc 隨手計

[下載最新版本 · Download](https://github.com/Leoneo3/TabCalc/releases/latest)

macOS 14 或以上的繁體中文選單列工具，支援 Apple Silicon 和 Intel。

## 安裝與使用

打開 TabCalc.pkg 安裝，或解壓 TabCalc.zip 並將 TabCalc.app 拖到「應用程式」。可拖動視窗。按紅色關閉鈕或 ⌘W 關閉視窗，從 Dock 或選單列 ± 圖示重開。按 ⌘Q 完全退出。此版本僅作本機臨時簽署，未經 Apple 公證，從網絡下載後可能被 macOS 攔截。可自行檢查原始碼並在本機編譯。

- **計數機** 按輸入次序運算，支援百分比、正負號和複製結果。例如 100 + 10 % = 110。
- **單位轉換** 支援長度、面積、重量、溫度、容量和速度，可對調單位。
- **貨幣兌換** 預設港元換美元，提供 20 種貨幣選項。進入分頁時及停留期間每分鐘向 [Coinbase](https://docs.cdp.coinbase.com/coinbase-app/track-apis/exchange-rates) 查詢美元基準匯率，亦可手動更新。只傳送基準貨幣，輸入金額在本機換算。時間為成功取得資料的時間，報價只供參考，並非銀行成交價。連線失敗時顯示本機快取，缺少報價時顯示「—」。
## 通知中心及桌面小工具

首次啟動 TabCalc 後，按右上角日期時間，選「編輯小工具」，搜尋 TabCalc。把大型「計數機」拖到所需位置，例如 Gemini 下方，然後按「完成」。亦可在桌面按右鍵加入小工具。

<img src="previews/TabCalcKeypad.png" width="344" alt="大型計數機預覽">

- **計數機（大型）** 用滑鼠或觸控板按數字及運算鍵，按等號在卡內看結果。⌫ 刪除上一位，AC 清除。實體鍵盤輸入請用主程式。
- **貨幣兌換（中型）** 按貨幣代號輪流切換，⇄ 對調。左上角按鈕重新取得 Coinbase 參考匯率。無報價時顯示「—」，留意快取時間。換算金額不會傳給報價服務。
- **單位轉換（中型）** 按左上角切換六個類別，按單位名稱切換來源及目標，按 ⇄ 對調。兩款換算卡均可直接按數字輸入。
- **TabCalc 隨手計（中型）** 顯示美元、人民幣和日圓兌港元，下方三個捷徑開啟主程式分頁。

<img src="previews/TabCalcUnit.png" width="344" alt="單位轉換預覽">

同一款小工具的多個副本共用最後一次輸入，與主程式分開儲存。小工具約每半小時要求更新報價，實際更新及按鍵回應速度由 macOS 管理。預覽數字為示例。

## 本機編譯

使用包含 macOS 14 或更新 SDK 的 Apple Command Line Tools，在原始碼目錄執行以下指令。建置結果位於 build/。

```sh
bash build.sh
swiftc Core.swift Tests.swift -o build/tests
build/tests
build/tests --live
```

最後一項測試會連線查詢匯率。
