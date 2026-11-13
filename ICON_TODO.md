# 項目圖示待辦（Exercise icon TODO）

## 現況
- 查過的開源圖庫（Material Icons、Tabler、Phosphor、Lucide、game-icons 等）只有「啞鈴、跑步、腳踏車、游泳」這類**通用**圖示，
  沒有一套授權明確、風格一致、且涵蓋每個重訓動作（臥推、深蹲、硬舉…）的圖。
- [free-exercise-db](https://github.com/yuhonas/free-exercise-db) 有動作照片，但是**真人照片**、風格不符現代簡約，且圖片授權在 issue #12 仍有疑問 → 不採用。
- 目前 App 使用 **Material Icons（Apache 2.0，Flutter 內建）** 當占位：有氧項目有對應圖示，重訓項目先用「部位」圖示。

## 換圖方式（不用改程式）
把圖存成 `assets/exercises/<id>.png`（建議 256×256、透明或白底、置中），重新 build 就會自動取代占位圖示。

## 生圖建議 prompt（風格統一）
> Minimal flat line-art icon of a person doing **{動作英文}**, single indigo color #4F46E5 on transparent background,
> rounded strokes, consistent 2px line weight, centered, no text, app icon style, 256x256

## 清單（✅=已有開源圖示暫代，⬜=需生圖）
| 狀態 | 檔名 | 中文 | English | 部位 |
|---|---|---|---|---|
| ⬜ | `bench_press.png` | 槓鈴臥推 | Barbell Bench Press | 胸 |
| ⬜ | `incline_bench_press.png` | 上斜槓鈴臥推 | Incline Bench Press | 胸 |
| ⬜ | `dumbbell_bench_press.png` | 啞鈴臥推 | Dumbbell Bench Press | 胸 |
| ⬜ | `incline_dumbbell_press.png` | 上斜啞鈴臥推 | Incline Dumbbell Press | 胸 |
| ⬜ | `dumbbell_fly.png` | 啞鈴飛鳥 | Dumbbell Fly | 胸 |
| ⬜ | `cable_crossover.png` | 繩索夾胸 | Cable Crossover | 胸 |
| ⬜ | `chest_press_machine.png` | 坐姿推胸機 | Machine Chest Press | 胸 |
| ⬜ | `pec_deck.png` | 蝴蝶機夾胸 | Pec Deck | 胸 |
| ⬜ | `push_up.png` | 伏地挺身 | Push-up | 胸 |
| ⬜ | `dip.png` | 雙槓撐體 | Dip | 胸 |
| ⬜ | `deadlift.png` | 傳統硬舉 | Deadlift | 背 |
| ⬜ | `pull_up.png` | 引體向上 | Pull-up | 背 |
| ⬜ | `chin_up.png` | 反手引體向上 | Chin-up | 背 |
| ⬜ | `lat_pulldown.png` | 滑輪下拉 | Lat Pulldown | 背 |
| ⬜ | `barbell_row.png` | 槓鈴划船 | Barbell Row | 背 |
| ⬜ | `dumbbell_row.png` | 單臂啞鈴划船 | One-arm Dumbbell Row | 背 |
| ⬜ | `seated_cable_row.png` | 坐姿繩索划船 | Seated Cable Row | 背 |
| ⬜ | `t_bar_row.png` | T 槓划船 | T-bar Row | 背 |
| ⬜ | `back_extension.png` | 背伸展 | Back Extension | 背 |
| ⬜ | `squat.png` | 槓鈴深蹲 | Barbell Squat | 腿臀 |
| ⬜ | `front_squat.png` | 前蹲舉 | Front Squat | 腿臀 |
| ⬜ | `leg_press.png` | 腿推機 | Leg Press | 腿臀 |
| ⬜ | `romanian_deadlift.png` | 羅馬尼亞硬舉 | Romanian Deadlift | 腿臀 |
| ⬜ | `lunge.png` | 弓箭步 | Lunge | 腿臀 |
| ⬜ | `bulgarian_split_squat.png` | 保加利亞分腿蹲 | Bulgarian Split Squat | 腿臀 |
| ⬜ | `hack_squat.png` | 哈克深蹲 | Hack Squat | 腿臀 |
| ⬜ | `leg_extension.png` | 腿伸展 | Leg Extension | 腿臀 |
| ⬜ | `leg_curl.png` | 腿彎舉 | Leg Curl | 腿臀 |
| ⬜ | `hip_thrust.png` | 臀推 | Hip Thrust | 腿臀 |
| ⬜ | `calf_raise.png` | 提踵 | Calf Raise | 腿臀 |
| ⬜ | `overhead_press.png` | 槓鈴肩推 | Overhead Press | 肩 |
| ⬜ | `dumbbell_shoulder_press.png` | 啞鈴肩推 | Dumbbell Shoulder Press | 肩 |
| ⬜ | `lateral_raise.png` | 側平舉 | Lateral Raise | 肩 |
| ⬜ | `front_raise.png` | 前平舉 | Front Raise | 肩 |
| ⬜ | `rear_delt_fly.png` | 反向飛鳥 | Rear Delt Fly | 肩 |
| ⬜ | `face_pull.png` | 臉拉 | Face Pull | 肩 |
| ⬜ | `shrug.png` | 聳肩 | Shrug | 肩 |
| ⬜ | `barbell_curl.png` | 槓鈴彎舉 | Barbell Curl | 手臂 |
| ⬜ | `dumbbell_curl.png` | 啞鈴彎舉 | Dumbbell Curl | 手臂 |
| ⬜ | `hammer_curl.png` | 錘式彎舉 | Hammer Curl | 手臂 |
| ⬜ | `preacher_curl.png` | 牧師椅彎舉 | Preacher Curl | 手臂 |
| ⬜ | `tricep_pushdown.png` | 三頭肌下壓 | Triceps Pushdown | 手臂 |
| ⬜ | `skull_crusher.png` | 仰臥三頭伸展 | Skull Crusher | 手臂 |
| ⬜ | `overhead_tricep_extension.png` | 過頭三頭伸展 | Overhead Triceps Extension | 手臂 |
| ⬜ | `close_grip_bench.png` | 窄握臥推 | Close-grip Bench Press | 手臂 |
| ⬜ | `plank.png` | 棒式 | Plank | 核心 |
| ⬜ | `crunch.png` | 捲腹 | Crunch | 核心 |
| ⬜ | `hanging_leg_raise.png` | 懸吊舉腿 | Hanging Leg Raise | 核心 |
| ⬜ | `russian_twist.png` | 俄羅斯轉體 | Russian Twist | 核心 |
| ⬜ | `ab_wheel.png` | 健腹輪 | Ab Wheel Rollout | 核心 |
| ⬜ | `cable_crunch.png` | 繩索捲腹 | Cable Crunch | 核心 |
| ✅ | `running.png` | 跑步 | Running | 有氧 |
| ✅ | `walking.png` | 快走 / 坡度走 | Walking / Incline Walk | 有氧 |
| ✅ | `cycling.png` | 飛輪 / 騎車 | Cycling | 有氧 |
| ✅ | `swimming.png` | 游泳 | Swimming | 有氧 |
| ✅ | `rowing_machine.png` | 划船機 | Rowing Machine | 有氧 |
| ✅ | `elliptical.png` | 滑步機 | Elliptical | 有氧 |
| ✅ | `stair_climber.png` | 爬梯機 | Stair Climber | 有氧 |
| ✅ | `jump_rope.png` | 跳繩 | Jump Rope | 有氧 |
| ✅ | `hiit.png` | HIIT 間歇訓練 | HIIT | 有氧 |

> 有氧項目雖有 Material 圖示，若想全部風格一致也建議一併生圖。
