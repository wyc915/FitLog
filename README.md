# FitLog 健身紀錄

Flutter 開發的健身紀錄 App（Android + iOS），所有資料只存在手機本地端。

## 功能
- **本機帳號**：註冊 / 登入 / 登出（密碼加鹽雜湊後存在本機；尚未做 Email 驗證）
- **日曆主選單**：有訓練的日子以靛藍色標示，點日期即可新增 / 編輯當天紀錄；下方有本月統計與紀錄列表
- **兩種編輯方式**（設定頁切換，當日頁右上角也能快速切換）
  - **流程圖**：依時間順序，項目之間以箭頭連到下一個；可設定開始時間、拖曳排序、左滑刪除
  - **選單框**：無先後順序，多選加入當天做過的項目，依部位分組顯示
- **項目庫**：胸 / 背 / 腿臀 / 肩 / 手臂 / 核心共 51 個主流重訓動作 + 9 個主要有氧項目，可新增自訂項目
- **紀錄方式**：重量×次數、次數、秒數（棒式）、有氧（時間 / 距離 / 熱量）
- **報表**：週 / 月 / 年切換（可左右滑動換期間），統計訓練天數、項目次數、總訓練量、有氧時間；長條圖顯示訓練頻率、部位分布，並列出每個項目該期間的**最重一組**（點一下跳到當天）
- **上次成績**：新增項目時自動帶入上次的組數，並顯示「上次 11/05 · 50×8 · 50×6」
- **個人紀錄（PR）**：重量破歷史紀錄時跳出慶祝動畫，該筆紀錄標上 🏆 PR
- **進步曲線**：每個項目的最大重量（或次數 / 秒數 / 距離）折線圖，3 個月 / 6 個月 / 1 年 / 全部；從報表或編輯畫面右上角進入
- **身體數據**：體重、體脂、腰圍紀錄與趨勢圖（首頁體重計按鈕）
- **資料備份**：匯出 JSON 備份檔、匯出 CSV（Excel 可開）、從備份檔還原
- **App 鎖**：關閉 / 4 位數 PIN / 生物辨識（指紋、Face ID，PIN 為備用）；啟動或離開超過 30 秒後需解鎖，忘記 PIN 可改用密碼登入
- **深色模式**：跟隨系統 / 淺色 / 深色
- **中英切換**、每週起始日、刪除紀錄（附復原）

## 專案結構
```
lib/
  main.dart                 進入點、Provider 設定
  theme.dart                白 + 靛藍主題、轉場動畫
  l10n/strings.dart         中英文字串
  models/models.dart        資料模型
  data/exercise_catalog.dart 健身項目清單
  services/storage.dart     本機儲存（SharedPreferences / JSON）
  services/backup.dart      備份匯出 / 還原、CSV
  providers/                登入、設定、訓練資料狀態
  screens/                  登入、日曆首頁、當日紀錄、設定
  widgets/                  流程圖、選單框、項目挑選、組數編輯
assets/exercises/           放生成的項目圖（<id>.png）
ICON_TODO.md                需要生圖的項目清單與 prompt
assets/icon/                App icon 原圖（由 tool/render_icon_test.dart 產生）
```

## 資安設計
- 密碼與 PIN：加鹽 PBKDF2-HMAC-SHA256（密碼 120,000 次、PIN 60,000 次），在背景 isolate 計算；舊版雜湊登入成功時自動升級
- 登入連錯 5 次起暫停 30 秒（倍增，最多 15 分鐘）；PIN 連錯 5 次需改用密碼登入，錯誤次數重開 App 不會重置
- 設定 App 鎖時：Android 禁止截圖與最近使用畫面預覽（FLAG_SECURE），iOS 切到背景時蓋上隱私畫面；關閉 App 鎖或改 PIN 需先輸入目前 PIN
- Android 關閉系統自動備份與裝置轉移（資料只透過 App 內的備份檔搬移）
- 備份還原會嚴格驗證格式、數值範圍與大小（上限 10 MB），任一筆不合法就整份拒絕
- CSV 匯出會中和 `= + - @` 開頭的儲存格，避免試算表公式注入；匯出的暫存檔下次啟動會清掉
- 正式版簽章：在 `android/key.properties` 填入 keystore 資訊（已加入 .gitignore），沒有時才退回 debug key
- 尚未加密：手機上的資料是明文存在 App 私有空間，root 過的手機可讀取

## ⚠️ 專案路徑請維持純英文
Dart 分析器 / Android Gradle 在 Windows 上遇到**含中文的路徑**會出錯，所以專案放在 `F:\Claude_fitlog`。若要搬移，新路徑也請不要含中文或空白。

## 常用指令（在專案資料夾下）
```bash
flutter run                # 接手機或模擬器執行
flutter test               # 單元測試
flutter build apk          # Android 安裝檔
flutter build web          # 瀏覽器預覽版
```
更新 App icon：`flutter test tool/render_icon_test.dart` 後執行 `dart run flutter_launcher_icons`。

iOS 需在 Mac 上用 Xcode 簽名打包（`flutter build ios`）。
