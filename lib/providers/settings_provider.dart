import 'package:flutter/material.dart';

import '../services/storage.dart';

enum EditMode { flow, list }

/// How the home calendar first opens (the format button still cycles
/// month → 2 weeks → week).
enum CalendarView { month, twoWeeks, week }

class SettingsProvider extends ChangeNotifier {
  String _lang = 'zh';
  EditMode _editMode = EditMode.flow;
  bool _weekStartsMonday = true;
  ThemeMode _themeMode = ThemeMode.system;
  CalendarView _calendarView = CalendarView.month;

  String get lang => _lang;
  EditMode get editMode => _editMode;
  bool get weekStartsMonday => _weekStartsMonday;
  ThemeMode get themeMode => _themeMode;
  CalendarView get calendarView => _calendarView;
  Locale get locale => _lang == 'en' ? const Locale('en', 'US') : const Locale('zh', 'TW');
  String get dateLocale => _lang == 'en' ? 'en_US' : 'zh_TW';

  void load() {
    final j = Storage.I.getJson('settings');
    if (j is Map) {
      _lang = (j['lang'] as String?) ?? 'zh';
      _editMode = (j['editMode'] == 'list') ? EditMode.list : EditMode.flow;
      _weekStartsMonday = (j['weekMon'] as bool?) ?? true;
      _themeMode =
          ThemeMode.values.where((m) => m.name == j['theme']).firstOrNull ?? ThemeMode.system;
      _calendarView =
          CalendarView.values.where((v) => v.name == j['calView']).firstOrNull ??
          CalendarView.month;
    }
  }

  Future<void> _save() => Storage.I.setJson('settings', {
    'lang': _lang,
    'editMode': _editMode.name,
    'weekMon': _weekStartsMonday,
    'theme': _themeMode.name,
    'calView': _calendarView.name,
  });

  void setCalendarView(CalendarView v) {
    if (v == _calendarView) return;
    _calendarView = v;
    notifyListeners();
    _save();
  }

  void setLang(String v) {
    if (v == _lang) return;
    _lang = v;
    notifyListeners();
    _save();
  }

  void toggleLang() => setLang(_lang == 'en' ? 'zh' : 'en');

  void setEditMode(EditMode m) {
    if (m == _editMode) return;
    _editMode = m;
    notifyListeners();
    _save();
  }

  void setWeekStartsMonday(bool v) {
    _weekStartsMonday = v;
    notifyListeners();
    _save();
  }

  void setThemeMode(ThemeMode m) {
    if (m == _themeMode) return;
    _themeMode = m;
    notifyListeners();
    _save();
  }
}
