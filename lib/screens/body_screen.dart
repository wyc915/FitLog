import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/models.dart';
import '../providers/body_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/workout_provider.dart' show dayKey, parseDayKey;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/line_chart.dart';

const _metricColors = {
  BodyMetric.weight: null, // indigo
  BodyMetric.bodyFat: Color(0xFFEC4899),
  BodyMetric.waist: Color(0xFF0EA5E9),
};

String _metricKey(BodyMetric m) => switch (m) {
  BodyMetric.weight => 'bodyWeight',
  BodyMetric.bodyFat => 'bodyFat',
  BodyMetric.waist => 'waist',
};

class BodyScreen extends StatefulWidget {
  const BodyScreen({super.key});

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  BodyMetric _metric = BodyMetric.weight;
  int _range = 3; // 0=3M 1=6M 2=1Y 3=all

  Future<void> _edit([BodyRecord? r]) async {
    final body = context.read<BodyProvider>();
    final res = await showModalBottomSheet<BodyRecord>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BodyEditor(
        initial: r ?? body.recordFor(DateTime.now()) ?? _seed(body),
        existing: r != null || body.recordFor(DateTime.now()) != null,
      ),
    );
    if (res == null) return;
    // Date may have changed in the editor: drop the old record first.
    if (r != null && r.date != res.date) body.remove(r.date);
    body.upsert(res);
  }

  /// New record for today, pre-filled with the latest values.
  BodyRecord _seed(BodyProvider b) => BodyRecord(
    date: dayKey(DateTime.now()),
    weight: b.latestWith(BodyMetric.weight)?.weight,
    bodyFat: b.latestWith(BodyMetric.bodyFat)?.bodyFat,
    waist: b.latestWith(BodyMetric.waist)?.waist,
  );

  @override
  Widget build(BuildContext context) {
    final body = context.watch<BodyProvider>();
    final s = context.watch<SettingsProvider>();
    final records = body.records;
    final now = DateTime.now();
    final from = switch (_range) {
      0 => DateTime(now.year, now.month - 3, now.day),
      1 => DateTime(now.year, now.month - 6, now.day),
      2 => DateTime(now.year - 1, now.month, now.day),
      _ => DateTime(1970),
    };
    final pts = [
      for (final r in records)
        if (_metric.of(r) != null && !parseDayKey(r.date).isBefore(from))
          ChartPoint(parseDayKey(r.date), _metric.of(r)!),
    ];
    final short = DateFormat(s.lang == 'en' ? 'MMM d' : 'M/d', s.dateLocale);
    final shortY = DateFormat(s.lang == 'en' ? 'MMM d, y' : 'y/M/d', s.dateLocale);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('body'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        backgroundColor: AppColors.p.dark ? AppColors.brand : AppColors.indigo,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('addBody'), style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          Row(
            children: [
              for (final m in BodyMetric.values) ...[
                if (m != BodyMetric.values.first) const SizedBox(width: 10),
                Expanded(
                  child: _LatestCard(
                    metric: m,
                    records: records,
                    selected: m == _metric,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _metric = m);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
            decoration: cardDecoration(radius: 22),
            child: Column(
              children: [
                PillSwitch(
                  labels: [
                    context.tr('range3m'),
                    context.tr('range6m'),
                    context.tr('range1y'),
                    context.tr('rangeAll'),
                  ],
                  index: _range,
                  onChanged: (i) => setState(() => _range = i),
                ),
                const SizedBox(height: 12),
                if (pts.isEmpty)
                  SizedBox(
                    height: 210,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.monitor_weight_outlined,
                            size: 40,
                            color: AppColors.indigoLine,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr('bodyEmpty'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.subtle),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  TrendChart(
                    key: ValueKey('${_metric.name}-$_range-${pts.length}'),
                    points: pts,
                    unit: _metric.unit,
                    color: _metricColors[_metric],
                    formatDate: (d) =>
                        (pts.first.x.year != pts.last.x.year ? shortY : short).format(d),
                  ),
              ],
            ),
          ),
          if (records.isNotEmpty) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                context.tr('records'),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            for (final (i, r) in records.reversed.indexed)
              _RecordRow(
                    record: r,
                    date: shortY.format(parseDayKey(r.date)),
                    onTap: () => _edit(r),
                    onDelete: () => body.remove(r.date),
                  )
                  .animate(delay: (30 * i.clamp(0, 12)).ms)
                  .fadeIn(duration: 250.ms)
                  .slideY(begin: 0.1),
          ],
        ],
      ),
    );
  }
}

class _LatestCard extends StatelessWidget {
  const _LatestCard({
    required this.metric,
    required this.records,
    required this.selected,
    required this.onTap,
  });
  final BodyMetric metric;
  final List<BodyRecord> records;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vals = [
      for (final r in records)
        if (metric.of(r) != null) metric.of(r)!,
    ];
    final latest = vals.isEmpty ? null : vals.last;
    final diff = vals.length < 2 ? null : vals.last - vals[vals.length - 2];
    final color = _metricColors[metric] ?? AppColors.indigo;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: AppColors.p.dark ? 0.18 : 0.09)
              : AppColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? color : AppColors.border.withValues(alpha: 0.6),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(_metricKey(metric)),
              style: TextStyle(
                color: selected ? color : AppColors.subtle,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: latest == null ? '—' : fmtNum(latest),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    if (latest != null)
                      TextSpan(
                        text: ' ${metric.unit}',
                        style: TextStyle(fontSize: 12, color: AppColors.subtle),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              diff == null
                  ? ' '
                  : '${diff > 0
                        ? '▲'
                        : diff < 0
                        ? '▼'
                        : '•'} ${fmtNum(diff.abs())}',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.subtle,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.record,
    required this.date,
    required this.onTap,
    required this.onDelete,
  });
  final BodyRecord record;
  final String date;
  final VoidCallback onTap, onDelete;

  @override
  Widget build(BuildContext context) {
    final parts = [
      for (final m in BodyMetric.values)
        if (m.of(record) != null) '${fmtNum(m.of(record)!)} ${m.unit}',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('body-${record.date}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => confirmDialog(
          context,
          title: context.trr('delete'),
          message: date,
          action: context.trr('delete'),
        ),
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: AppColors.danger.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.delete_outline, color: AppColors.danger),
        ),
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(date, style: TextStyle(color: AppColors.subtle, fontSize: 13)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          parts.isEmpty ? '—' : parts.join(' · '),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (record.note.isNotEmpty)
                          Text(
                            record.note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: AppColors.subtle, fontSize: 12.5),
                          ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BodyEditor extends StatefulWidget {
  const _BodyEditor({required this.initial, required this.existing});
  final BodyRecord initial;
  final bool existing;

  @override
  State<_BodyEditor> createState() => _BodyEditorState();
}

class _BodyEditorState extends State<_BodyEditor> {
  late final BodyRecord r = widget.initial.copy();
  late final _note = TextEditingController(text: r.note);
  late final _ctl = {
    for (final m in BodyMetric.values)
      m: TextEditingController(text: m.of(r) == null ? '' : fmtNum(m.of(r)!)),
  };
  late DateTime _date = parseDayKey(r.date);
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(BodyMetric m) {
    final v = double.tryParse(_ctl[m]!.text.trim());
    return (v == null || v <= 0) ? null : v;
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  void _save() {
    final out = BodyRecord(
      date: dayKey(_date),
      weight: _num(BodyMetric.weight),
      bodyFat: _num(BodyMetric.bodyFat),
      waist: _num(BodyMetric.waist),
      note: _note.text.trim(),
    );
    if (out.weight == null && out.bodyFat == null && out.waist == null) {
      setState(() => _error = context.tr('bodyNeedOne'));
      HapticFeedback.mediumImpact();
      return;
    }
    Navigator.pop(context, out);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    Widget field(BodyMetric m, IconData icon) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _ctl[m],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        decoration: InputDecoration(
          labelText: context.tr(_metricKey(m)),
          prefixIcon: Icon(icon, color: _metricColors[m] ?? AppColors.indigo),
          suffixText: m.unit,
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(widget.existing ? 'editBody' : 'addBody'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Material(
              color: AppColors.indigoSoft,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.event_rounded, color: AppColors.indigo),
                      const SizedBox(width: 10),
                      Text(context.tr('date'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Text(
                        DateFormat(
                          s.lang == 'en' ? 'MMM d, y' : 'y/M/d',
                          s.dateLocale,
                        ).format(_date),
                        style: TextStyle(
                          color: AppColors.indigo,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: AppColors.indigo),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            field(BodyMetric.weight, Icons.monitor_weight_outlined),
            field(BodyMetric.bodyFat, Icons.percent_rounded),
            field(BodyMetric.waist, Icons.straighten_rounded),
            TextField(
              controller: _note,
              decoration: InputDecoration(
                hintText: context.tr('bodyNoteHint'),
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: _error == null
                  ? const SizedBox(height: 12)
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
            SafeArea(
              top: false,
              child: FilledButton(onPressed: _save, child: Text(context.tr('save'))),
            ),
          ],
        ),
      ),
    );
  }
}
