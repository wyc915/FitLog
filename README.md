<div align="center">

<img src="assets/icon/icon.png" width="96" alt="FitLog icon">

# FitLog 健身紀錄 · 網頁伺服器版

**用 iPhone 記錄訓練，資料存在你自己的電腦上**

![Web](https://img.shields.io/badge/client-iPhone%20Safari%20%28Web%29-4F46E5)
![Server](https://img.shields.io/badge/server-Dart%20on%20your%20PC-0175C2?logo=dart&logoColor=white)
![Tailscale](https://img.shields.io/badge/network-Tailscale%20%28private%29-242424?logo=tailscale&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)

**中文** · [English](README.en.md)

<img src="docs/screenshots/home.jpg" width="240" alt="首頁月曆">&nbsp;&nbsp;
<img src="docs/screenshots/day-flow.jpg" width="240" alt="當日紀錄（流程圖）">&nbsp;&nbsp;
<img src="docs/screenshots/progress.jpg" width="240" alt="進步曲線">

</div>

---

## 簡介

這是 FitLog 的**網頁伺服器版**（`feature/web-server` 分支）：

- 在 **iPhone 的 Safari** 上操作，介面和功能與手機 App 版相同，可「加入主畫面」當 App 使用
- **所有資料存在家裡的電腦**，不在手機瀏覽器裡，Safari 清除網站資料或換手機都不會遺失
- 手機透過 **[Tailscale](https://tailscale.com)** 私人網路連回電腦：在家、在健身房用行動網路都能記錄，而且**只有你的裝置連得到**
- 不需要租雲端主機、不需要公開任何連接埠

> 想要純手機離線版（Android / iOS App，資料存在手機上），請看 [`main` 分支](https://github.com/wyc915/FitLog/tree/main)。兩版用同一份程式碼，Android / iOS 編譯出來仍是離線 App。

---

## 🏗️ 系統架構

```mermaid
flowchart LR
    subgraph Phone["📱 iPhone"]
        A["Safari / 主畫面圖示<br>FitLog 網頁 App"]
    end
    subgraph PC["💻 家裡的電腦"]
        B["tailscale serve<br>HTTPS :8443"]
        C["FitLog 伺服器<br>127.0.0.1:8787"]
        D[("FitLogData<br>fitlog-data.json<br>+ snapshots")]
    end
    A -- "Tailscale 私人網路（加密）" --> B
    B -- "轉送" --> C
    C -- "讀寫" --> D
```

| 元件 | 角色 |
|---|---|
| **FitLog 網頁 App**（Flutter Web，`build/web`） | 介面與所有功能；開啟時從電腦載入資料，修改後依序寫回電腦 |
| **FitLog 伺服器**（`bin/fitlog_server.dart`） | 提供網頁檔案與資料 API，把資料存成 JSON 檔；只聽本機 `127.0.0.1`，區網連不到 |
| **Tailscale serve** | 在 `https://<電腦名稱>.<tailnet>.ts.net:8443` 提供網址（正式 HTTPS 憑證），只把你 Tailscale 帳號內的裝置轉進伺服器；用 8443 埠是為了不影響同一台電腦上用預設 443 埠的其他服務 |

**資料存在哪裡**

| 資料 | 位置 |
|---|---|
| 帳號、訓練紀錄、身體數據、設定、App 鎖 | 電腦：`%USERPROFILE%\FitLogData\fitlog-data.json` |
| 每日備份 | 電腦：`FitLogData\snapshots\`（每天第一次寫入前自動備份，保留 30 天） |
| 登入狀態 | 各裝置的瀏覽器（每個裝置各自登入；被清掉只需重新登入，紀錄不受影響） |

---

## 🚀 快速開始

### 1. 第一次設定（電腦）

需要：[Flutter](https://docs.flutter.dev/get-started/install)（內含 Dart）、[Tailscale](https://tailscale.com/download)。在專案資料夾執行：

```bash
flutter pub get                       # 安裝套件
flutter build web                     # 產生網頁版到 build/web
dart run bin/fitlog_server.dart       # 啟動伺服器（視窗保持開著）
```

看到 `FitLog server on http://127.0.0.1:8787` 後，**另開一個終端機**：

```bash
tailscale serve --bg --https=8443 http://127.0.0.1:8787   # 分享到 Tailscale 網路的 8443 埠（只需設定一次）
tailscale serve status                                     # 顯示網址，例如 https://my-pc.tail1234.ts.net:8443
```

`status` 在 `…ts.net:8443 (tailnet only)` 底下顯示 `proxy http://127.0.0.1:8787` 就是成功。iPhone 要開的網址**包含 `:8443`**。

> [!CAUTION]
> 一定要帶 `--https=8443`。不帶的寫法（例如 `tailscale serve --bg 8787`）會佔用預設的 443 埠，**蓋掉這台電腦上其他已經用 443 的服務**（例如監控）。也不要執行 `tailscale serve reset`，它會清掉所有服務的設定。第一次使用若提示要在 Tailscale 管理後台啟用 HTTPS，依提示的連結開啟即可。

### 2. 第一次設定（iPhone）

1. 從 App Store 安裝 **Tailscale**，用與電腦**同一個帳號**登入並開啟連線
2. 用 **Safari** 開上一步的網址，註冊帳號
3. 點分享按鈕 →「**加入主畫面**」，之後從主畫面圖示開啟

### 3. 每次使用前

| 情況 | 要做的事 |
|---|---|
| 電腦一直開著、伺服器視窗沒關 | 不用做任何事，直接在 iPhone 開啟 |
| **電腦重開機後** | 在專案資料夾執行 `dart run bin/fitlog_server.dart`，視窗保持開著 |
| 更新過程式（例如 `git pull`） | 先 `flutter build web`，再重新啟動伺服器 |

**電腦重開機後各元件的狀態**

| 元件 | 重開機後 |
|---|---|
| Tailscale | ✅ 開機自動啟動 |
| `tailscale serve` 設定 | ✅ 會保留，不用重設 |
| FitLog 伺服器 | ❌ **不會自動啟動**，需手動執行（沒開時 iPhone 打不開網頁） |
| 你的資料 | ✅ 存在 `FitLogData` 資料夾，不受影響 |

### 4. 連不上時檢查

1. 電腦是否開機且**沒有進入睡眠**（建議電源設定的「睡眠」改為「永不」）
2. 伺服器視窗是否還開著
3. iPhone 的 Tailscale 是否已連線
4. 電腦執行 `tailscale serve status`，`:8443` 底下是否仍顯示 `proxy http://127.0.0.1:8787`；iPhone 開的網址是否有 `:8443`
5. 啟動伺服器時若顯示 `Can't listen on 127.0.0.1:8787`，代表連接埠被其他程式佔用：改用 `--port 8788` 啟動，並執行 `tailscale serve --bg --https=8443 http://127.0.0.1:8788`

> [!WARNING]
> 請只用 `tailscale serve`，**不要用 `tailscale funnel`**。funnel 會把網站公開到整個網際網路。

---

## 🔄 同步行為

| 情況 | 行為 |
|---|---|
| 正常使用 | 每次修改立刻寫回電腦，依序送出不會亂序 |
| 使用中電腦斷線 | 畫面上方出現「連不到電腦」提示；修改保留在頁面中並每 5 秒重試，恢復連線後自動存回（此時請勿關閉頁面） |
| 開啟時連不到電腦 | 網頁無法開啟（網頁本身也由電腦提供） |
| 多個裝置同時使用 | 回到 App 時若資料已在其他裝置更新，會自動重新載入；若在舊畫面上修改，會被擋下並要求「重新載入」，避免覆蓋較新的資料（該次修改需重做） |

---

## 📱 功能導覽

> 截圖為網頁版畫面，與手機 App 版相同。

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
<td align="center"><b>App 鎖（PIN）</b></td>
</tr>
</table>

| 設定項目 | 網頁版說明 |
|---|---|
| 語言 | 中文／English |
| 外觀 | 跟隨系統／淺色／深色 |
| 紀錄編輯方式 | 流程圖／選單框 |
| 月曆預設顯示 | 月／雙週／週（只決定開啟時的樣子） |
| 每週起始日 | 星期一／星期日 |
| App 鎖 | 關閉／4 位數 PIN；忘記 PIN 可改用密碼登入。**網頁版沒有生物辨識**（指紋／Face ID 僅手機 App 版） |
| 資料備份 | 匯出 JSON 備份、匯出 CSV（Excel 可開）會開啟 iPhone 分享選單（電腦瀏覽器則直接下載）；可從備份檔還原 |
| 帳號 | 註冊／登入／登出；帳號存在電腦上，每個裝置各自登入 |

---

## 🔐 資安設計

**連線與伺服器**

| 面向 | 做法 |
|---|---|
| 對外範圍 | 伺服器只聽 `127.0.0.1`，區網與網際網路都連不到；唯一入口是 `tailscale serve`，只接受你 Tailscale 帳號內的裝置 |
| 傳輸加密 | Tailscale（WireGuard）加密 + `*.ts.net` 正式 HTTPS 憑證 |
| 跨站請求 | 資料 API 必須帶自訂標頭 `X-FitLog`，其他網站無法透過瀏覽器偷偷讀寫 |
| 輸入檢查 | 限制 key 格式與單次寫入大小（16 MB）；靜態檔案拒絕 `..` 等路徑穿越 |
| 資料一致 | 每筆資料帶版本號，舊版本寫入會被拒絕（409），不會蓋掉其他裝置的新資料 |
| 寫檔安全 | 先寫暫存檔再取代（atomic），寫到一半斷電不會毀損；每日自動快照保留 30 天 |

**App 本身**

| 面向 | 做法 |
|---|---|
| 密碼與 PIN | 加鹽 PBKDF2-HMAC-SHA256（密碼 120,000 次、PIN 60,000 次），以常數時間比對；舊版雜湊登入成功時自動升級 |
| 暴力破解 | 登入連錯 5 次起暫停 30 秒（倍增，最多 15 分鐘）；PIN 連錯 5 次需改用密碼登入；錯誤次數存在電腦上，重新整理不會重置 |
| 敏感操作 | 關閉 App 鎖或更改 PIN 需先輸入目前的 PIN |
| 備份還原 | 嚴格驗證格式、數值範圍與檔案大小（上限 10 MB），任一筆不合法就整份拒絕 |
| CSV 匯出 | 中和 `= + - @` 開頭的儲存格以防試算表公式注入 |

> [!NOTE]
> - 電腦上的 `fitlog-data.json` 為明文 JSON（未另外加密），請確保電腦帳號有設密碼；可自行把 `FitLogData` 資料夾納入電腦的備份
> - 網頁版無法禁止截圖（手機 App 版的 FLAG_SECURE 只適用於 Android）

---

## 🧰 技術架構

| 類別 | 使用 |
|---|---|
| 前端 | Flutter 3 Web · Dart 3 |
| 伺服器 | Dart `dart:io` HttpServer（無外部套件），`bin/fitlog_server.dart` |
| 網路 | Tailscale（`tailscale serve` 提供 HTTPS 與私人網路存取） |
| 同步 | http 套件；`RemoteStore` 記憶體快取 + 依序寫回 + 版本號衝突偵測 |
| 狀態管理 | provider（`ChangeNotifier`，依登入使用者綁定資料） |
| 介面 | table_calendar、flutter_animate、animations、自繪折線圖／長條圖 |
| 安全 | crypto（PBKDF2） |
| 檔案 | share_plus（網頁版分享／下載）、file_picker |
| 其他 | intl（日期與多語）、uuid、shared_preferences（僅存登入狀態） |

<details>
<summary><b>專案結構</b></summary>

```
bin/
  fitlog_server.dart          電腦端伺服器（網頁檔案 + 資料 API + 每日快照）
lib/
  main.dart                   進入點、Provider、同步提示、連不到伺服器畫面
  theme.dart                  白 + 靛藍主題（含深色）、轉場動畫
  l10n/strings.dart           中英文字串
  models/models.dart          資料模型（使用者、訓練、組數、身體數據）
  data/exercise_catalog.dart  內建健身項目清單
  providers/                  登入、設定、訓練、身體數據、App 鎖狀態
  services/
    storage.dart              儲存層：網頁版走伺服器，Android / iOS 存在手機
    remote_store.dart         與伺服器同步（快取、寫入佇列、重試、衝突偵測）
    backup.dart               備份匯出／還原、CSV
    crypto_utils.dart         PBKDF2、常數時間比對
    platform/                 網頁重新載入（條件匯入）
  screens/                    登入、鎖定、首頁、當日紀錄、報表、進步曲線、身體數據、設定
  widgets/                    流程圖、選單框、項目挑選、組數編輯、圖表、共用元件
test/                         單元測試（邏輯、資安、伺服器與同步）
docs/screenshots/             README 截圖
```

</details>

---

## 🛠️ 開發與建置

```bash
flutter pub get                                   # 安裝套件
flutter test                                      # 單元測試（含伺服器與同步）
flutter build web                                 # 網頁版 → build/web
dart run bin/fitlog_server.dart                   # 啟動伺服器
```

**伺服器參數**

| 參數 | 預設值 | 說明 |
|---|---|---|
| `--port` | `8787` | 監聽的連接埠（改了要同步執行 `tailscale serve --bg --https=8443 http://127.0.0.1:<port>`） |
| `--host` | `127.0.0.1` | 監聽位址；保持本機即可，對外交給 Tailscale |
| `--data` | `%USERPROFILE%\FitLogData` | 資料資料夾 |
| `--web` | `build/web` | 網頁檔案位置 |

**其他建置方式**

- 網頁版改回存在瀏覽器（不需要伺服器）：`flutter build web --dart-define=FITLOG_LOCAL=true`
- Android / iOS App（資料存在手機）：`flutter build apk`；iOS 需在 Mac 上用 Xcode 簽名（`flutter build ios`）

> [!IMPORTANT]
> 專案路徑請維持**純英文、不含空白**（例如 `F:\Claude_fitlog`）。Dart 分析器與 Android Gradle 在 Windows 上遇到含中文的路徑會出錯。

<div align="center"><sub>截圖使用示範帳號與範例資料</sub></div>
