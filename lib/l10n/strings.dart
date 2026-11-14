import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/settings_provider.dart';

const Map<String, Map<String, String>> _t = {
  'appName': {'zh': 'FitLog 健身紀錄', 'en': 'FitLog'},
  'tagline': {'zh': '記錄每一次的進步', 'en': 'Track every rep of progress'},
  // auth
  'login': {'zh': '登入', 'en': 'Log in'},
  'register': {'zh': '註冊', 'en': 'Sign up'},
  'username': {'zh': '帳號', 'en': 'Username'},
  'password': {'zh': '密碼', 'en': 'Password'},
  'confirmPassword': {'zh': '確認密碼', 'en': 'Confirm password'},
  'displayName': {'zh': '暱稱（選填）', 'en': 'Display name (optional)'},
  'noAccount': {'zh': '還沒有帳號？', 'en': "Don't have an account?"},
  'haveAccount': {'zh': '已經有帳號？', 'en': 'Already have an account?'},
  'serverHint': {
    'zh': '帳號與所有紀錄保存在你的電腦上',
    'en': 'Your account and data are stored on your PC'
  },
  'localOnlyHint': {
    'zh': '帳號與所有紀錄只保存在這支手機上',
    'en': 'Your account and data stay on this device only'
  },
  'errUsernameShort': {'zh': '帳號至少需要 3 個字元', 'en': 'Username needs at least 3 characters'},
  'errPasswordShort': {'zh': '密碼至少需要 8 個字元', 'en': 'Password needs at least 8 characters'},
  'errUsernameLong': {'zh': '帳號最多 32 個字元', 'en': 'Username can be at most 32 characters'},
  'errTooManyAttempts': {
    'zh': '嘗試次數過多，請 {s} 秒後再試',
    'en': 'Too many attempts — try again in {s} s'
  },
  'errUserExists': {'zh': '這個帳號已被註冊', 'en': 'That username is taken'},
  'errBadCredentials': {'zh': '帳號或密碼錯誤', 'en': 'Wrong username or password'},
  'errPasswordMismatch': {'zh': '兩次輸入的密碼不一致', 'en': "Passwords don't match"},
  'errRequired': {'zh': '必填', 'en': 'Required'},
  // home
  'hi': {'zh': '嗨，{name}', 'en': 'Hi, {name}'},
  'today': {'zh': '今天', 'en': 'Today'},
  'trainToday': {'zh': '今天訓練', 'en': 'Train today'},
  'monthDays': {'zh': '本月訓練天數', 'en': 'Days'},
  'monthItems': {'zh': '本月項目數', 'en': 'Exercises'},
  'streak': {'zh': '連續天數', 'en': 'Streak'},
  'monthLog': {'zh': '本月紀錄', 'en': 'This month'},
  'noMonthLog': {
    'zh': '這個月還沒有紀錄，點日曆上的日期開始吧！',
    'en': 'No workouts this month yet — tap a date to start!'
  },
  'itemsCount': {'zh': '{n} 個項目', 'en': '{n} exercises'},
  // day
  'flowMode': {'zh': '流程圖', 'en': 'Flow'},
  'listMode': {'zh': '選單框', 'en': 'List'},
  'start': {'zh': '開始訓練', 'en': 'Start'},
  'finish': {'zh': '完成', 'en': 'Done'},
  'addNext': {'zh': '新增下一個項目', 'en': 'Add next exercise'},
  'addExercise': {'zh': '新增項目', 'en': 'Add exercise'},
  'emptyDayFlow': {
    'zh': '依照訓練順序一步步加入項目',
    'en': 'Add exercises in the order you train them'
  },
  'emptyDayList': {
    'zh': '把今天做過的項目都勾進來',
    'en': 'Check off everything you trained today'
  },
  'setTime': {'zh': '設定時間', 'en': 'Set time'},
  'dayNote': {'zh': '今日備註', 'en': 'Day notes'},
  'dayNoteHint': {'zh': '狀態、心得、飲食…', 'en': 'How it felt, energy, diet…'},
  'clearDay': {'zh': '清除當日紀錄', 'en': 'Clear this day'},
  'clearDayConfirm': {
    'zh': '確定要刪除這一天的所有紀錄嗎？此動作無法復原。',
    'en': 'Delete every record for this day? This cannot be undone.'
  },
  'totalVolume': {'zh': '總訓練量', 'en': 'Total volume'},
  'deleted': {'zh': '已刪除', 'en': 'Deleted'},
  'undo': {'zh': '復原', 'en': 'Undo'},
  // picker
  'chooseExercise': {'zh': '選擇項目', 'en': 'Choose exercise'},
  'chooseExercises': {'zh': '選擇今天做過的項目', 'en': 'Pick what you trained'},
  'search': {'zh': '搜尋項目', 'en': 'Search exercises'},
  'all': {'zh': '全部', 'en': 'All'},
  'added': {'zh': '已加入', 'en': 'Added'},
  'addN': {'zh': '加入 {n} 項', 'en': 'Add {n}'},
  'customExercise': {'zh': '自訂項目', 'en': 'Custom exercise'},
  'customName': {'zh': '項目名稱', 'en': 'Exercise name'},
  'group': {'zh': '部位', 'en': 'Body part'},
  'trackType': {'zh': '紀錄方式', 'en': 'Tracking'},
  'noResult': {'zh': '找不到項目，可以新增自訂項目', 'en': 'Nothing found — add a custom exercise'},
  // entry editor
  'setN': {'zh': '第 {n} 組', 'en': 'Set {n}'},
  'addSet': {'zh': '新增一組', 'en': 'Add set'},
  'weight': {'zh': '重量', 'en': 'Weight'},
  'reps': {'zh': '次數', 'en': 'Reps'},
  'seconds': {'zh': '秒數', 'en': 'Seconds'},
  'duration': {'zh': '時間（分鐘）', 'en': 'Duration (min)'},
  'distance': {'zh': '距離（公里）', 'en': 'Distance (km)'},
  'calories': {'zh': '熱量（大卡）', 'en': 'Calories (kcal)'},
  'note': {'zh': '備註', 'en': 'Note'},
  'save': {'zh': '儲存', 'en': 'Save'},
  'cancel': {'zh': '取消', 'en': 'Cancel'},
  'delete': {'zh': '刪除', 'en': 'Delete'},
  'add': {'zh': '新增', 'en': 'Add'},
  'startTime': {'zh': '開始時間', 'en': 'Start time'},
  'kg': {'zh': 'kg', 'en': 'kg'},
  'min': {'zh': '分鐘', 'en': 'min'},
  'sec': {'zh': '秒', 'en': 's'},
  'setsUnit': {'zh': '組', 'en': 'sets'},
  'max': {'zh': '最重', 'en': 'top'},
  // settings
  'settings': {'zh': '設定', 'en': 'Settings'},
  'language': {'zh': '語言', 'en': 'Language'},
  'editMode': {'zh': '紀錄編輯方式', 'en': 'Editing style'},
  'flowDesc': {
    'zh': '依時間順序串起當天的訓練，箭頭指向下一個項目',
    'en': 'Chain exercises in time order with arrows to the next one'
  },
  'listDesc': {
    'zh': '不分先後，勾選當天做過的所有項目',
    'en': 'No order — just collect everything you did that day'
  },
  'weekStart': {'zh': '每週起始日', 'en': 'Week starts on'},
  'calendarView': {'zh': '月曆預設顯示', 'en': 'Calendar opens in'},
  'cvMonth': {'zh': '月', 'en': 'Month'},
  'cvTwoWeeks': {'zh': '雙週', 'en': '2 weeks'},
  'cvWeek': {'zh': '週', 'en': 'Week'},
  'calendarViewHint': {
    'zh': '開啟 App 時的顯示方式，月曆右上角的按鈕仍可隨時切換',
    'en': 'How the calendar opens — the button on the calendar still switches anytime'
  },
  'monday': {'zh': '星期一', 'en': 'Monday'},
  'sunday': {'zh': '星期日', 'en': 'Sunday'},
  'account': {'zh': '帳號', 'en': 'Account'},
  'logout': {'zh': '登出', 'en': 'Log out'},
  'clearAll': {'zh': '刪除我的所有紀錄', 'en': 'Delete all my records'},
  'clearAllConfirm': {
    'zh': '將永久刪除此帳號在這支手機上的所有訓練紀錄，無法復原。',
    'en': 'All workout records for this account on this device will be permanently deleted.'
  },
  'storageInfo': {
    'zh': '所有資料都存在本機，不會上傳到任何伺服器',
    'en': 'Everything is stored on this device — nothing is uploaded'
  },
  'editName': {'zh': '修改暱稱', 'en': 'Edit display name'},
  'about': {'zh': '關於', 'en': 'About'},
  'iconCredit': {
    'zh': '圖示：Material Icons（Apache 2.0）',
    'en': 'Icons: Material Icons (Apache 2.0)'
  },
  // reports
  'report': {'zh': '報表', 'en': 'Reports'},
  'pWeek': {'zh': '週', 'en': 'Week'},
  'pMonth': {'zh': '月', 'en': 'Month'},
  'pYear': {'zh': '年', 'en': 'Year'},
  'thisWeek': {'zh': '本週', 'en': 'This week'},
  'thisMonth': {'zh': '本月', 'en': 'This month'},
  'thisYear': {'zh': '今年', 'en': 'This year'},
  'rTrainingDays': {'zh': '訓練天數', 'en': 'Training days'},
  'rEntries': {'zh': '訓練項目次數', 'en': 'Exercises logged'},
  'rVolume': {'zh': '總訓練量', 'en': 'Total volume'},
  'rCardio': {'zh': '有氧時間', 'en': 'Cardio time'},
  'rFrequency': {'zh': '訓練頻率', 'en': 'Training frequency'},
  'rFreqHintDay': {'zh': '每日完成項目數', 'en': 'Exercises per day'},
  'rFreqHintMonth': {'zh': '每月訓練天數', 'en': 'Training days per month'},
  'rGroups': {'zh': '部位分布', 'en': 'Body parts'},
  'rBests': {'zh': '各項目最重紀錄', 'en': 'Heaviest set per exercise'},
  'rBestsHint': {
    'zh': '此期間每個項目做過的最大重量，點一下看進步曲線',
    'en': 'Top weight for each exercise this period — tap to see progress'
  },
  'rEmpty': {'zh': '這段期間沒有訓練紀錄', 'en': 'No workouts in this period'},
  'rTimes': {'zh': '練了 {n} 次', 'en': '{n}×'},
  'rBodyweight': {'zh': '自體重量', 'en': 'Bodyweight'},
  'rMaxReps': {'zh': '最多 {n} 下', 'en': 'Max {n} reps'},
  'rMaxSec': {'zh': '最長 {n} 秒', 'en': 'Max {n}s'},
  'rMaxKm': {'zh': '最遠 {n} km', 'en': 'Max {n} km'},
  'rMaxMin': {'zh': '最長 {n} 分鐘', 'en': 'Max {n} min'},
  'rTop': {'zh': '最重', 'en': 'Top'},
  'dayUnit': {'zh': '天', 'en': 'd'},
  'timesUnit': {'zh': '次', 'en': ''},
  // groups
  'g_chest': {'zh': '胸', 'en': 'Chest'},
  'g_back': {'zh': '背', 'en': 'Back'},
  'g_legs': {'zh': '腿臀', 'en': 'Legs'},
  'g_shoulders': {'zh': '肩', 'en': 'Shoulders'},
  'g_arms': {'zh': '手臂', 'en': 'Arms'},
  'g_core': {'zh': '核心', 'en': 'Core'},
  'g_cardio': {'zh': '有氧', 'en': 'Cardio'},
  'g_other': {'zh': '其他', 'en': 'Other'},
  // v3
  'appearance': {'zh': '外觀', 'en': 'Appearance'},
  'themeSystem': {'zh': '跟隨系統', 'en': 'System'},
  'themeLight': {'zh': '淺色', 'en': 'Light'},
  'themeDark': {'zh': '深色', 'en': 'Dark'},
  'data': {'zh': '資料備份', 'en': 'Backup & data'},
  'exportBackup': {'zh': '匯出備份檔', 'en': 'Export backup'},
  'exportBackupDesc': {'zh': 'JSON 檔，可存到雲端硬碟或傳給自己，換手機時還原', 'en': 'A JSON file you can keep in the cloud and restore on a new phone'},
  'exportCsv': {'zh': '匯出 CSV 表格', 'en': 'Export CSV'},
  'exportCsvDesc': {'zh': '每一組一列，可用 Excel / Google 試算表開啟', 'en': 'One row per set — opens in Excel / Google Sheets'},
  'restoreBackup': {'zh': '從備份檔還原', 'en': 'Restore from backup'},
  'restoreBackupDesc': {'zh': '會取代這個帳號目前的所有紀錄', 'en': 'Replaces all data in this account'},
  'restoreConfirmTitle': {'zh': '還原備份？', 'en': 'Restore backup?'},
  'restoreConfirm': {'zh': '備份內容：{days} 天訓練、{entries} 個項目、{body} 筆身體數據{date}。\n\n這會取代目前帳號的所有訓練與身體數據，且無法復原。', 'en': "This backup has {days} training days, {entries} exercises and {body} body records{date}.\n\nIt will replace all workouts and body data in this account. This can't be undone."},
  'restoreFrom': {'zh': '（{date} 匯出）', 'en': ' (exported {date})'},
  'restore': {'zh': '還原', 'en': 'Restore'},
  'restored': {'zh': '已還原備份', 'en': 'Backup restored'},
  'backupInvalid': {'zh': '這不是有效的 FitLog 備份檔', 'en': "That isn't a valid FitLog backup file"},
  'backupTooLarge': {'zh': '檔案太大，不像是 FitLog 備份檔', 'en': 'That file is too large to be a FitLog backup'},
  'backupTooNew': {'zh': '備份檔版本較新，請先更新 App', 'en': 'This backup is from a newer version — please update the app'},
  'exportFailed': {'zh': '匯出失敗', 'en': 'Export failed'},
  'lastTime': {'zh': '上次 {date}', 'en': 'Last time {date}'},
  'prefilledHint': {'zh': '已帶入上次的組數', 'en': 'Pre-filled from last time'},
  'newPR': {'zh': '新紀錄！', 'en': 'New record!'},
  'prDesc': {'zh': '{name} 最重 {w} kg，比之前的 {prev} kg 更重', 'en': '{name}: {w} kg — beats your previous best of {prev} kg'},
  'prNice': {'zh': '太強了', 'en': 'Nice!'},
  'pr': {'zh': 'PR', 'en': 'PR'},
  'progress': {'zh': '進步曲線', 'en': 'Progress'},
  'rangeAll': {'zh': '全部', 'en': 'All'},
  'range3m': {'zh': '3 個月', 'en': '3M'},
  'range6m': {'zh': '6 個月', 'en': '6M'},
  'range1y': {'zh': '1 年', 'en': '1Y'},
  'pBest': {'zh': '歷史最重', 'en': 'All-time best'},
  'pFirst': {'zh': '第一次', 'en': 'First'},
  'pChange': {'zh': '進步', 'en': 'Change'},
  'pSessions': {'zh': '訓練次數', 'en': 'Sessions'},
  'pHistory': {'zh': '歷次紀錄', 'en': 'History'},
  'pEmpty': {'zh': '還沒有這個項目的紀錄', 'en': 'No sessions of this exercise yet'},
  'pNeedMore': {'zh': '多練幾次就能看到曲線囉', 'en': 'Log a few more sessions to see the trend'},
  'mMaxWeight': {'zh': '最大重量', 'en': 'Max weight'},
  'mMaxReps': {'zh': '最多次數', 'en': 'Max reps'},
  'mMaxSec': {'zh': '最長秒數', 'en': 'Longest hold'},
  'mDistance': {'zh': '距離', 'en': 'Distance'},
  'mDuration': {'zh': '時間', 'en': 'Duration'},
  'body': {'zh': '身體數據', 'en': 'Body'},
  'bodyWeight': {'zh': '體重', 'en': 'Weight'},
  'bodyFat': {'zh': '體脂', 'en': 'Body fat'},
  'waist': {'zh': '腰圍', 'en': 'Waist'},
  'addBody': {'zh': '新增紀錄', 'en': 'Add entry'},
  'editBody': {'zh': '編輯身體數據', 'en': 'Edit body data'},
  'bodyEmpty': {'zh': '還沒有身體數據，記下今天的體重吧！', 'en': "No body data yet — log today's weight!"},
  'latest': {'zh': '最新', 'en': 'Latest'},
  'vsPrev': {'zh': '較上次', 'en': 'vs last'},
  'vsFirst': {'zh': '較第一筆', 'en': 'since first'},
  'records': {'zh': '紀錄', 'en': 'Entries'},
  'date': {'zh': '日期', 'en': 'Date'},
  'bodyNoteHint': {'zh': '備註（例如：早上空腹）', 'en': 'Note (e.g. morning, fasted)'},
  'bodyNeedOne': {'zh': '至少填一個數值', 'en': 'Fill in at least one value'},
  'appLock': {'zh': 'App 鎖', 'en': 'App lock'},
  'lockOff': {'zh': '關閉', 'en': 'Off'},
  'lockPin': {'zh': 'PIN 碼', 'en': 'PIN'},
  'lockBio': {'zh': '生物辨識', 'en': 'Biometric'},
  'lockDesc': {'zh': '開啟 App 或離開超過 30 秒後回來時需要解鎖', 'en': 'Unlock when opening the app or returning after 30 seconds'},
  'lockBioDesc': {'zh': '使用指紋或 Face ID 解鎖，PIN 碼作為備用', 'en': 'Unlock with fingerprint or Face ID, with your PIN as backup'},
  'enterCurrentPin': {'zh': '請輸入目前的 PIN 碼', 'en': 'Enter your current PIN'},
  'changePin': {'zh': '變更 PIN 碼', 'en': 'Change PIN'},
  'setPin': {'zh': '設定 4 位數 PIN 碼', 'en': 'Set a 4-digit PIN'},
  'confirmPin': {'zh': '再輸入一次確認', 'en': 'Enter it again to confirm'},
  'pinMismatch': {'zh': '兩次輸入不一致，請重新設定', 'en': "PINs didn't match — try again"},
  'pinSet': {'zh': 'PIN 碼已設定', 'en': 'PIN set'},
  'enterPin': {'zh': '輸入 PIN 碼', 'en': 'Enter your PIN'},
  'wrongPin': {'zh': 'PIN 碼錯誤，還剩 {n} 次', 'en': 'Wrong PIN — {n} tries left'},
  'tooManyTries': {'zh': '錯誤次數過多，請用密碼重新登入', 'en': 'Too many tries — please log in with your password'},
  'forgotPin': {'zh': '忘記 PIN？改用密碼登入', 'en': 'Forgot PIN? Log in with password'},
  'bioUnavailable': {'zh': '這支手機沒有可用的指紋 / Face ID，請先在系統設定中新增', 'en': 'No fingerprint / Face ID set up on this device — add one in system settings first'},
  'bioReason': {'zh': '解鎖 FitLog', 'en': 'Unlock FitLog'},
  'bioEnableReason': {'zh': '確認啟用生物辨識解鎖', 'en': 'Confirm biometric unlock'},
  'useBio': {'zh': '使用生物辨識', 'en': 'Use biometrics'},
  'bioOn': {'zh': '已啟用生物辨識解鎖', 'en': 'Biometric unlock is on'},
  'unlockHi': {'zh': '歡迎回來，{name}', 'en': 'Welcome back, {name}'},
  // home server sync (web build)
  'syncOffline': {'zh': '連不到電腦，變更會在恢復連線後自動儲存', 'en': "Can't reach your PC. Changes will be saved when it's back"},
  'syncConflict': {'zh': '資料已在其他裝置更新，請重新載入以取得最新內容', 'en': 'Your data was updated on another device. Reload to get the latest'},
  'reload': {'zh': '重新載入', 'en': 'Reload'},
  // track types
  't_weightReps': {'zh': '重量 × 次數', 'en': 'Weight × reps'},
  't_reps': {'zh': '次數', 'en': 'Reps only'},
  't_time': {'zh': '秒數', 'en': 'Time'},
  't_cardio': {'zh': '有氧（時間/距離）', 'en': 'Cardio (time/distance)'},
};

String translate(String lang, String key, [Map<String, Object>? args]) {
  var s = _t[key]?[lang] ?? _t[key]?['zh'] ?? key;
  args?.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

extension Tr on BuildContext {
  /// Translate, rebuilding when the language changes.
  String tr(String key, [Map<String, Object>? args]) =>
      translate(watch<SettingsProvider>().lang, key, args);

  /// Translate without subscribing (for callbacks).
  String trr(String key, [Map<String, Object>? args]) =>
      translate(read<SettingsProvider>().lang, key, args);

  String get lang => watch<SettingsProvider>().lang;
}

String groupLabel(BuildContext c, MuscleGroup g) => c.tr('g_${g.name}');
