<div align="center">

<img src="assets/icon/icon.png" width="96" alt="FitLog icon">

# FitLog 健身紀錄

**記錄每一次的進步** — 簡潔、離線、只屬於你的重訓與有氧紀錄 App

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-4F46E5)
![Offline](https://img.shields.io/badge/data-100%25%20local-10B981)
![Version](https://img.shields.io/badge/version-1.0.0-6366F1)

**中文** · [English](README.en.md)

<img src="docs/screenshots/home.jpg" width="240" alt="首頁月曆">&nbsp;&nbsp;
<img src="docs/screenshots/day-flow.jpg" width="240" alt="當日紀錄（流程圖）">&nbsp;&nbsp;
<img src="docs/screenshots/progress.jpg" width="240" alt="進步曲線">

</div>

---

## 簡介

FitLog 是一款用 Flutter 開發的健身紀錄 App，支援 Android 與 iOS。
打開就是一本月曆：哪天練了一目了然，點日期就能記錄當天的訓練。
**不需要網路、不需要雲端帳號，所有資料只存在你的手機上**，並提供備份檔讓你自行搬移。

- 🗓️ 月曆式首頁，月／雙週／週三種檢視
- 🔁 兩種記錄方式：依時間的**流程圖**或不分先後的**選單框**
- 📈 報表、進步曲線、身體數據趨勢圖
- 🏆 打破個人紀錄（PR）時跳出慶祝動畫
- 🔒 App 鎖（PIN／指紋／Face ID）與完整的本機資安設計
- 🌗 深色模式、中英文介面

---

## 功能導覽

### 🗓️ 月曆首頁

<table>
<tr>
<td width="250"><img src="docs/screenshots/home.jpg" width="240" alt="首頁"></td>
<td>

- 有訓練的日子以**靛藍色**標示，圓點代表當天的項目數
- 右上角按鈕切換 **月 → 雙週 → 週**；雙週與週檢視一定包含「這週」
- 預設顯示方式可在設定中指定
- 下方顯示本月訓練天數、項目數、連續天數，以及本月紀錄列表
- 右下角「今天訓練」一鍵開始記錄

</td>
</tr>
</table>

### ✍️ 兩種記錄方式

<table>
<tr>
<td width="250"><img src="docs/screenshots/day-flow.jpg" width="240" alt="流程圖模式"></td>
<td width="250"><img src="docs/screenshots/day-list.jpg" width="240" alt="選單框模式"></td>
</tr>
<tr>
<td align="center"><b>流程圖</b><br><sub>依時間順序以箭頭串起，可設定開始時間、拖曳排序、左滑刪除</sub></td>
<td align="center"><b>選單框</b><br><sub>不分先後，多選加入當天做過的項目，依部位分組</sub></td>
</tr>
</table>

可在設定頁選擇預設方式，當日頁右上角也能隨時切換。當天頂端會顯示項目數與總訓練量，刪除紀錄可立即復原。

### 🏋️ 記錄組數 · 上次成績 · 個人紀錄

<table>
<tr>
<td width="250"><img src="docs/screenshots/editor.jpg" width="240" alt="編輯組數"></td>
<td width="250"><img src="docs/screenshots/pr.jpg" width="240" alt="PR 慶祝"></td>
</tr>
<tr>
<td align="center"><b>組數編輯</b><br><sub>自動帶入上次的組數，並顯示「上次 11/6 · 55×8 …」</sub></td>
<td align="center"><b>新紀錄！</b><br><sub>重量超越歷史最佳時跳出慶祝，並標上 🏆 PR</sub></td>
</tr>
</table>

- **項目庫**：胸／背／腿臀／肩／手臂／核心共 51 個主流重訓動作 + 9 個有氧項目，可新增自訂項目
- **記錄類型**：重量 × 次數、次數、秒數（如棒式）、有氧（時間／距離／熱量）

### 📈 報表與進步曲線

<table>
<tr>
<td width="250"><img src="docs/screenshots/reports.jpg" width="240" alt="報表"></td>
<td width="250"><img src="docs/screenshots/progress.jpg" width="240" alt="進步曲線"></td>
</tr>
<tr>
<td align="center"><b>報表</b><br><sub>週／月／年切換，可左右滑動換期間</sub></td>
<td align="center"><b>進步曲線</b><br><sub>單一項目的最大重量趨勢與歷次紀錄</sub></td>
</tr>
</table>

- **報表**統計訓練天數、項目次數、總訓練量、有氧時間；長條圖呈現訓練頻率與部位分布，並列出每個項目該期間的最重一組（點一下跳到當天）
- **進步曲線**支援 3 個月／6 個月／1 年／全部，顯示歷史最重、進步幅度與訓練次數；依項目類型畫重量、次數、秒數或距離。從報表或編輯畫面右上角進入

### ⚖️ 身體數據

<table>
<tr>
<td width="250"><img src="docs/screenshots/body.jpg" width="240" alt="身體數據"></td>
<td>

- 記錄**體重、體脂、腰圍**，卡片顯示最新數值與變化
- 點選指標切換趨勢圖，支援 3 個月／6 個月／1 年／全部
- 從首頁右上角的體重計按鈕進入

</td>
</tr>
</table>

### ⚙️ 設定 · 深色模式 · App 鎖

<table>
<tr>
<td width="250"><img src="docs/screenshots/settings.jpg" width="240" alt="設定"></td>
<td width="250"><img src="docs/screenshots/dark.jpg" width="240" alt="深色模式"></td>
<td width="250"><img src="docs/screenshots/lock.jpg" width="240" alt="App 鎖"></td>
</tr>
<tr>
<td align="center"><b>設定</b></td>
<td align="center"><b>深色模式</b><br><sub>（雙週檢視）</sub></td>
<td align="center"><b>App 鎖</b></td>
</tr>
</table>

| 設定項目 | 說明 |
|---|---|
| 語言 | 中文／English |
| 外觀 | 跟隨系統／淺色／深色 |
| 紀錄編輯方式 | 流程圖／選單框 |
| 月曆預設顯示 | 月／雙週／週（只決定開啟時的樣子） |
| 每週起始日 | 星期一／星期日 |
| App 鎖 | 關閉／4 位數 PIN／生物辨識（指紋、Face ID，PIN 為備用）；啟動或離開超過 30 秒需解鎖，忘記 PIN 可改用密碼登入 |
| 資料備份 | 匯出 JSON 備份、匯出 CSV（Excel 可開）、從備份檔還原 |
| 帳號 | 本機帳號註冊／登入／登出 |

---

## 🔐 資安設計

| 面向 | 做法 |
|---|---|
| 密碼與 PIN | 加鹽 PBKDF2-HMAC-SHA256（密碼 120,000 次、PIN 60,000 次），於背景 isolate 計算；以常數時間比對；舊版雜湊登入成功時自動升級 |
| 暴力破解 | 登入連錯 5 次起暫停 30 秒（倍增，最多 15 分鐘）；PIN 連錯 5 次需改用密碼登入；錯誤次數重開 App 不會重置 |
| 畫面保護 | 啟用 App 鎖時，Android 禁止截圖與最近使用畫面預覽（FLAG_SECURE），iOS 切到背景時蓋上隱私畫面 |
| 敏感操作 | 關閉 App 鎖或更改 PIN 需先輸入目前的 PIN |
| 系統備份 | Android 關閉自動備份與裝置轉移，資料只能透過 App 內的備份檔搬移 |
| 備份還原 | 嚴格驗證格式、數值範圍與檔案大小（上限 10 MB），任一筆不合法就整份拒絕 |
| CSV 匯出 | 中和 `= + - @` 開頭的儲存格以防試算表公式注入；匯出的暫存檔下次啟動自動清除 |
| 簽章 | 正式版讀取 `android/key.properties`（已列入 .gitignore），沒有時才退回 debug key |

> [!NOTE]
> 手機上的資料以明文存放在 App 私有空間（未另外加密），一般手機其他 App 無法讀取，但 root／越獄過的裝置可能讀得到。

---

## 🧰 技術架構

| 類別 | 使用 |
|---|---|
| 框架 | Flutter 3 · Dart 3 |
| 狀態管理 | provider（`ChangeNotifier`，依登入使用者綁定資料） |
| 本機儲存 | shared_preferences（JSON） |
| 介面 | table_calendar、flutter_animate、animations、自繪折線圖／長條圖 |
| 安全 | crypto（PBKDF2）、local_auth（指紋／Face ID） |
| 檔案 | share_plus、file_picker、path_provider |
| 其他 | intl（日期與多語）、uuid |

<details>
<summary><b>專案結構</b></summary>

```
lib/
  main.dart                   進入點、Provider 設定、主題與鎖定流程
  theme.dart                  白 + 靛藍主題（含深色）、轉場動畫
  l10n/strings.dart           中英文字串
  models/models.dart          資料模型（使用者、訓練、組數、身體數據）
  data/exercise_catalog.dart  內建健身項目清單
  providers/                  登入、設定、訓練、身體數據、App 鎖狀態
  services/
    storage.dart              本機儲存（SharedPreferences / JSON）
    backup.dart               備份匯出／還原、CSV
    crypto_utils.dart         PBKDF2、常數時間比對
    secure_window.dart        Android 防截圖
  screens/                    登入、鎖定、首頁、當日紀錄、報表、進步曲線、身體數據、設定
  widgets/                    流程圖、選單框、項目挑選、組數編輯、圖表、共用元件
test/                         單元測試（邏輯、資安）
assets/icon/                  App icon 原圖
assets/exercises/             項目圖示（<id>.png，可自行替換）
docs/screenshots/             README 截圖
```

</details>

---

## 📱 在 iPhone 用網頁版（資料存在家裡電腦）

網頁版不會把資料存在手機瀏覽器裡，而是存在執行伺服器的電腦上；iPhone 透過 [Tailscale](https://tailscale.com) 私人網路連回電腦操作。

```
iPhone Safari ──Tailscale（HTTPS）──▶ 電腦：tailscale serve ──▶ FitLog 伺服器（127.0.0.1:8787）──▶ FitLogData\fitlog-data.json
```

**第一次設定（在電腦上）**

```bash
flutter build web                          # 產生網頁版
dart run bin/fitlog_server.dart            # 啟動伺服器（保持視窗開著）
tailscale serve --bg 8787                  # 把伺服器分享到你的 Tailscale 網路（HTTPS）
tailscale serve status                     # 查看網址，例如 https://my-pc.tail1234.ts.net
```

**iPhone 上**：安裝 Tailscale App 並登入同一個帳號 → 用 Safari 開上面的網址 → 分享 →「加入主畫面」。

| 項目 | 說明 |
|---|---|
| 資料位置 | `%USERPROFILE%\FitLogData\fitlog-data.json`（可用 `--data <資料夾>` 指定）；每天第一次寫入前自動備份到 `snapshots\`，保留 30 天 |
| 連線範圍 | 伺服器只聽 `127.0.0.1`，區網連不到；只有你 Tailscale 帳號內的裝置能透過 `tailscale serve` 進來。**請勿使用 `tailscale funnel`**（會公開到網際網路） |
| 斷線時 | 畫面上方顯示提示，變更保留在頁面中並自動重試；連不到電腦時無法開啟 App |
| 多裝置 | 每個裝置各自登入。若資料已在其他裝置更新，會要求重新載入，避免舊畫面覆蓋新資料 |
| 限制 | 電腦需開機且不可睡眠；網頁版沒有生物辨識與防截圖（可用 PIN）；匯出備份會開啟分享選單或直接下載 |
| 伺服器參數 | `--port 8787`、`--host 127.0.0.1`、`--data <資料夾>`、`--web build/web` |

想讓網頁版改回存在瀏覽器（不需要伺服器）：`flutter build web --dart-define=FITLOG_LOCAL=true`。

---

## 🚀 開發與建置

```bash
flutter pub get            # 安裝套件
flutter run                # 接手機或模擬器執行
flutter test               # 單元測試
flutter build apk          # Android 安裝檔
flutter build web          # 網頁版（搭配 bin/fitlog_server.dart，見上一節）
```

- iOS 需在 Mac 上用 Xcode 簽名打包（`flutter build ios`）
- 更新 App icon：`flutter test tool/render_icon_test.dart` 後執行 `dart run flutter_launcher_icons`
- 更換項目圖示：把圖存成 `assets/exercises/<id>.png` 後重新 build 即可，清單見 [ICON_TODO.md](ICON_TODO.md)

> [!IMPORTANT]
> 專案路徑請維持**純英文、不含空白**（例如 `F:\Claude_fitlog`）。Dart 分析器與 Android Gradle 在 Windows 上遇到含中文的路徑會出錯。

<div align="center"><sub>截圖使用示範帳號與範例資料</sub></div>
