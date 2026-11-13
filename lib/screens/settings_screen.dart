import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/auth_provider.dart';
import '../providers/body_provider.dart';
import '../providers/lock_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart';
import '../theme.dart';
import '../services/backup.dart';
import '../widgets/common.dart';
import 'lock_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final c = TextEditingController(text: auth.user?.displayName);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(d.tr('editName')),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(d.tr('cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.pop(d, c.text),
            child: Text(d.tr('save')),
          ),
        ],
      ),
    );
    if (v != null) await auth.updateDisplayName(v);
  }

  void _toast(BuildContext context, String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _export(BuildContext context, {required bool csv}) async {
    final w = context.read<WorkoutProvider>();
    final user = context.read<AuthProvider>().user;
    final lang = context.read<SettingsProvider>().lang;
    final lock = context.read<LockProvider>();
    final failed = context.trr('exportFailed');
    if (user == null) return;
    lock.suspendAutoLock = true;
    try {
      if (csv) {
        await Backup.shareCsv(w, lang);
      } else {
        await Backup.shareJson(user.id, username: user.username);
      }
    } catch (_) {
      if (context.mounted) _toast(context, failed);
    } finally {
      lock.suspendAutoLock = false;
    }
  }

  Future<void> _restore(BuildContext context) async {
    final uid = context.read<AuthProvider>().user?.id;
    final lock = context.read<LockProvider>();
    final s = context.read<SettingsProvider>();
    if (uid == null) return;
    PlatformFile? file;
    lock.suspendAutoLock = true;
    try {
      file = await FilePicker.pickFile(type: FileType.any);
    } catch (_) {
      file = null;
    } finally {
      lock.suspendAutoLock = false;
    }
    if (file == null || !context.mounted) return;
    Map<String, dynamic> data;
    try {
      // Check the size before reading so a huge file can't exhaust memory.
      final size = file.lengthSync() ?? await file.length();
      if (size == null || size > Backup.maxBytes) {
        throw BackupException('backupTooLarge');
      }
      data = Backup.parse(await file.readAsBytes());
    } on BackupException catch (e) {
      if (context.mounted) _toast(context, context.trr(e.code));
      return;
    } catch (_) {
      if (context.mounted) _toast(context, context.trr('backupInvalid'));
      return;
    }
    if (!context.mounted) return;
    final sum = Backup.summarize(data);
    final date = sum.exportedAt == null
        ? ''
        : context.trr('restoreFrom', {
            'date': DateFormat(
              s.lang == 'en' ? 'MMM d, y' : 'y/M/d',
              s.dateLocale,
            ).format(sum.exportedAt!),
          });
    final ok = await confirmDialog(
      context,
      title: context.trr('restoreConfirmTitle'),
      message: context.trr('restoreConfirm', {
        'days': sum.days,
        'entries': sum.entries,
        'body': sum.bodyRecords,
        'date': date,
      }),
      action: context.trr('restore'),
    );
    if (!ok || !context.mounted) return;
    await Backup.restore(uid, data);
    if (!context.mounted) return;
    context.read<WorkoutProvider>().reload();
    context.read<BodyProvider>().reload();
    _toast(context, context.trr('restored'));
  }

  Future<void> _setLockMode(BuildContext context, LockMode m) async {
    final lock = context.read<LockProvider>();
    if (m == lock.mode && lock.enabled) return;
    // Any change to an active lock needs the current PIN first.
    if (lock.enabled && !await confirmCurrentPin(context)) return;
    if (!context.mounted) return;
    if (m == LockMode.off) {
      await lock.setMode(LockMode.off);
      return;
    }
    if (m == LockMode.biometric) {
      if (!await lock.biometricsAvailable()) {
        if (context.mounted) _toast(context, context.trr('bioUnavailable'));
        return;
      }
    }
    if (!context.mounted) return;
    // A PIN is always required (it is the fallback for biometrics).
    if (!lock.hasPin) {
      final pin = await showSetPinSheet(context);
      if (pin == null || !context.mounted) return;
      await lock.setPin(pin);
      if (!context.mounted) return;
      if (m == LockMode.pin) _toast(context, context.trr('pinSet'));
    }
    if (m == LockMode.biometric) {
      final ok = await lock.authenticateBiometric(context.trr('bioEnableReason'));
      if (!ok) {
        if (lock.mode == LockMode.off) await lock.setMode(LockMode.pin);
        return;
      }
      await lock.setMode(LockMode.biometric);
      if (context.mounted) _toast(context, context.trr('bioOn'));
    } else {
      await lock.setMode(LockMode.pin);
    }
  }

  Future<void> _changePin(BuildContext context) async {
    final lock = context.read<LockProvider>();
    if (!await confirmCurrentPin(context) || !context.mounted) return;
    final pin = await showSetPinSheet(context);
    if (pin == null || !context.mounted) return;
    await lock.setPin(pin);
    if (context.mounted) _toast(context, context.trr('pinSet'));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final lock = context.watch<LockProvider>();
    final user = context.watch<AuthProvider>().user;
    var i = 0;
    Widget section(String title, List<Widget> children) =>
        Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 0, 8),
                    child: Text(
                      title,
                      style: TextStyle(
                        color: AppColors.subtle,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: cardDecoration(radius: 20),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: children,
                      ),
                    ),
                  ),
                ],
              ),
            )
            .animate()
            .fadeIn(delay: (60 * i++).ms, duration: 300.ms)
            .slideY(begin: 0.08, curve: Curves.easeOutCubic);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          section(context.tr('language'), [
            PillSwitch(
              labels: const ['中文', 'English'],
              index: s.lang == 'en' ? 1 : 0,
              onChanged: (i) => s.setLang(i == 1 ? 'en' : 'zh'),
            ),
          ]),
          section(context.tr('appearance'), [
            PillSwitch(
              labels: [
                context.tr('themeSystem'),
                context.tr('themeLight'),
                context.tr('themeDark'),
              ],
              icons: const [
                Icons.brightness_auto_rounded,
                Icons.light_mode_rounded,
                Icons.dark_mode_rounded,
              ],
              index: switch (s.themeMode) {
                ThemeMode.system => 0,
                ThemeMode.light => 1,
                ThemeMode.dark => 2,
              },
              onChanged: (i) =>
                  s.setThemeMode([ThemeMode.system, ThemeMode.light, ThemeMode.dark][i]),
            ),
          ]),
          section(context.tr('editMode'), [
            Row(
              children: [
                Expanded(
                  child: _ModeCard(
                    selected: s.editMode == EditMode.flow,
                    title: context.tr('flowMode'),
                    desc: context.tr('flowDesc'),
                    preview: const _FlowPreview(),
                    onTap: () => s.setEditMode(EditMode.flow),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ModeCard(
                    selected: s.editMode == EditMode.list,
                    title: context.tr('listMode'),
                    desc: context.tr('listDesc'),
                    preview: const _ListPreview(),
                    onTap: () => s.setEditMode(EditMode.list),
                  ),
                ),
              ],
            ),
          ]),
          section(context.tr('calendarView'), [
            PillSwitch(
              labels: [context.tr('cvMonth'), context.tr('cvTwoWeeks'), context.tr('cvWeek')],
              index: s.calendarView.index,
              onChanged: (i) => s.setCalendarView(CalendarView.values[i]),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr('calendarViewHint'),
              style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
            ),
          ]),
          section(context.tr('weekStart'), [
            PillSwitch(
              labels: [context.tr('monday'), context.tr('sunday')],
              index: s.weekStartsMonday ? 0 : 1,
              onChanged: (i) => s.setWeekStartsMonday(i == 0),
            ),
          ]),
          section(context.tr('appLock'), [
            PillSwitch(
              labels: [context.tr('lockOff'), context.tr('lockPin'), context.tr('lockBio')],
              icons: const [Icons.lock_open_rounded, Icons.pin_outlined, Icons.fingerprint_rounded],
              index: lock.enabled ? lock.mode.index : 0,
              onChanged: (i) => _setLockMode(context, LockMode.values[i]),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr(lock.mode == LockMode.biometric ? 'lockBioDesc' : 'lockDesc'),
              style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
            ),
            if (lock.enabled) ...[
              const Divider(height: 20),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.password_rounded, color: AppColors.indigo),
                title: Text(context.tr('changePin')),
                trailing: Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
                onTap: () => _changePin(context),
              ),
            ],
          ]),
          section(context.tr('account'), [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.indigoSoft,
                child: Text(
                  (user?.displayName.isNotEmpty ?? false)
                      ? user!.displayName.characters.first.toUpperCase()
                      : '?',
                  style: TextStyle(color: AppColors.indigo, fontWeight: FontWeight.w700),
                ),
              ),
              title: Text(
                user?.displayName ?? '',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('@${user?.username ?? ''}'),
              trailing: IconButton(
                icon: Icon(Icons.edit_outlined, color: AppColors.indigo),
                onPressed: () => _editName(context),
              ),
            ),
            const Divider(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.logout_rounded, color: AppColors.indigo),
              title: Text(context.tr('logout')),
              onTap: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                context.read<AuthProvider>().logout();
              },
            ),
          ]),
          section(context.tr('data'), [
            Row(
              children: [
                Icon(Icons.phone_iphone, size: 18, color: AppColors.subtle),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('storageInfo'),
                    style: TextStyle(color: AppColors.subtle, fontSize: 13),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _DataTile(
              icon: Icons.cloud_upload_outlined,
              title: context.tr('exportBackup'),
              desc: context.tr('exportBackupDesc'),
              onTap: () => _export(context, csv: false),
            ),
            _DataTile(
              icon: Icons.table_chart_outlined,
              title: context.tr('exportCsv'),
              desc: context.tr('exportCsvDesc'),
              onTap: () => _export(context, csv: true),
            ),
            _DataTile(
              icon: Icons.settings_backup_restore_rounded,
              title: context.tr('restoreBackup'),
              desc: context.tr('restoreBackupDesc'),
              onTap: () => _restore(context),
            ),
            const Divider(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
              title: Text(context.tr('clearAll'), style: const TextStyle(color: AppColors.danger)),
              onTap: () async {
                final ok = await confirmDialog(
                  context,
                  title: context.trr('clearAll'),
                  message: context.trr('clearAllConfirm'),
                  action: context.trr('delete'),
                );
                if (ok && context.mounted) {
                  await context.read<WorkoutProvider>().clearAll();
                }
              },
            ),
          ]),
          section(context.tr('about'), [
            Text('FitLog 1.0.0', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(context.tr('iconCredit'), style: TextStyle(color: AppColors.subtle, fontSize: 13)),
          ]),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.selected,
    required this.title,
    required this.desc,
    required this.preview,
    required this.onTap,
  });
  final bool selected;
  final String title;
  final String desc;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: selected ? AppColors.indigoSoft : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.indigo : AppColors.border,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 92, child: Center(child: preview)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.indigo : AppColors.ink,
                  ),
                ),
              ),
              AnimatedScale(
                scale: selected ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: Icon(Icons.check_circle_rounded, color: AppColors.indigo, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(desc, style: TextStyle(fontSize: 11.5, color: AppColors.subtle, height: 1.3)),
        ],
      ),
    ),
  );
}

class _FlowPreview extends StatelessWidget {
  const _FlowPreview();

  @override
  Widget build(BuildContext context) {
    Widget node() => Container(
      width: 64,
      height: 16,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.indigo, width: 1.2),
      ),
    );
    final arrow = Icon(Icons.arrow_downward_rounded, size: 13, color: AppColors.indigo);
    return Column(mainAxisSize: MainAxisSize.min, children: [node(), arrow, node(), arrow, node()]);
  }
}

class _ListPreview extends StatelessWidget {
  const _ListPreview();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: List.generate(
      4,
      (_) => Container(
        width: 34,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: AppColors.indigo, width: 1.2),
        ),
        child: Icon(Icons.check_rounded, size: 14, color: AppColors.indigo),
      ),
    ),
  );
}

class _DataTile extends StatelessWidget {
  const _DataTile({
    required this.icon,
    required this.title,
    required this.desc,
    required this.onTap,
  });
  final IconData icon;
  final String title, desc;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.indigoSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: AppColors.indigo, size: 21),
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(desc, style: TextStyle(color: AppColors.subtle, fontSize: 12.5)),
    trailing: Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
    onTap: onTap,
  );
}
