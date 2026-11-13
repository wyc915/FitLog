import 'package:flutter/material.dart';

import '../models/models.dart';

/// Placeholder icons come from Material Icons (Apache 2.0, bundled with
/// Flutter). Cardio moves have a fitting glyph; strength moves fall back to
/// a muscle-group glyph until custom illustrations are generated
/// (see ICON_TODO.md). Drop `assets/exercises/<id>.png` in to override.
const Map<MuscleGroup, IconData> groupIcons = {
  MuscleGroup.chest: Icons.fitness_center,
  MuscleGroup.back: Icons.rowing,
  MuscleGroup.legs: Icons.directions_walk,
  MuscleGroup.shoulders: Icons.accessibility_new,
  MuscleGroup.arms: Icons.sports_mma,
  MuscleGroup.core: Icons.self_improvement,
  MuscleGroup.cardio: Icons.favorite,
  MuscleGroup.other: Icons.star_rounded,
};

const Map<MuscleGroup, Color> groupColors = {
  MuscleGroup.chest: Color(0xFF4F46E5),
  MuscleGroup.back: Color(0xFF0EA5E9),
  MuscleGroup.legs: Color(0xFF10B981),
  MuscleGroup.shoulders: Color(0xFFF59E0B),
  MuscleGroup.arms: Color(0xFFEC4899),
  MuscleGroup.core: Color(0xFF8B5CF6),
  MuscleGroup.cardio: Color(0xFFEF4444),
  MuscleGroup.other: Color(0xFF64748B),
};

Exercise _s(String id, MuscleGroup g, String zh, String en,
        {TrackType type = TrackType.weightReps, IconData? icon}) =>
    Exercise(id: id, group: g, type: type, zh: zh, en: en, icon: icon ?? groupIcons[g]!);

final List<Exercise> builtInExercises = [
  // ── Chest 胸 ──
  _s('bench_press', MuscleGroup.chest, '槓鈴臥推', 'Barbell Bench Press'),
  _s('incline_bench_press', MuscleGroup.chest, '上斜槓鈴臥推', 'Incline Bench Press'),
  _s('dumbbell_bench_press', MuscleGroup.chest, '啞鈴臥推', 'Dumbbell Bench Press'),
  _s('incline_dumbbell_press', MuscleGroup.chest, '上斜啞鈴臥推', 'Incline Dumbbell Press'),
  _s('dumbbell_fly', MuscleGroup.chest, '啞鈴飛鳥', 'Dumbbell Fly'),
  _s('cable_crossover', MuscleGroup.chest, '繩索夾胸', 'Cable Crossover'),
  _s('chest_press_machine', MuscleGroup.chest, '坐姿推胸機', 'Machine Chest Press'),
  _s('pec_deck', MuscleGroup.chest, '蝴蝶機夾胸', 'Pec Deck'),
  _s('push_up', MuscleGroup.chest, '伏地挺身', 'Push-up', type: TrackType.reps),
  _s('dip', MuscleGroup.chest, '雙槓撐體', 'Dip', type: TrackType.reps),

  // ── Back 背 ──
  _s('deadlift', MuscleGroup.back, '傳統硬舉', 'Deadlift'),
  _s('pull_up', MuscleGroup.back, '引體向上', 'Pull-up', type: TrackType.reps),
  _s('chin_up', MuscleGroup.back, '反手引體向上', 'Chin-up', type: TrackType.reps),
  _s('lat_pulldown', MuscleGroup.back, '滑輪下拉', 'Lat Pulldown'),
  _s('barbell_row', MuscleGroup.back, '槓鈴划船', 'Barbell Row'),
  _s('dumbbell_row', MuscleGroup.back, '單臂啞鈴划船', 'One-arm Dumbbell Row'),
  _s('seated_cable_row', MuscleGroup.back, '坐姿繩索划船', 'Seated Cable Row'),
  _s('t_bar_row', MuscleGroup.back, 'T 槓划船', 'T-bar Row'),
  _s('back_extension', MuscleGroup.back, '背伸展', 'Back Extension', type: TrackType.reps),

  // ── Legs 腿 / 臀 ──
  _s('squat', MuscleGroup.legs, '槓鈴深蹲', 'Barbell Squat'),
  _s('front_squat', MuscleGroup.legs, '前蹲舉', 'Front Squat'),
  _s('leg_press', MuscleGroup.legs, '腿推機', 'Leg Press'),
  _s('romanian_deadlift', MuscleGroup.legs, '羅馬尼亞硬舉', 'Romanian Deadlift'),
  _s('lunge', MuscleGroup.legs, '弓箭步', 'Lunge'),
  _s('bulgarian_split_squat', MuscleGroup.legs, '保加利亞分腿蹲', 'Bulgarian Split Squat'),
  _s('hack_squat', MuscleGroup.legs, '哈克深蹲', 'Hack Squat'),
  _s('leg_extension', MuscleGroup.legs, '腿伸展', 'Leg Extension'),
  _s('leg_curl', MuscleGroup.legs, '腿彎舉', 'Leg Curl'),
  _s('hip_thrust', MuscleGroup.legs, '臀推', 'Hip Thrust'),
  _s('calf_raise', MuscleGroup.legs, '提踵', 'Calf Raise'),

  // ── Shoulders 肩 ──
  _s('overhead_press', MuscleGroup.shoulders, '槓鈴肩推', 'Overhead Press'),
  _s('dumbbell_shoulder_press', MuscleGroup.shoulders, '啞鈴肩推', 'Dumbbell Shoulder Press'),
  _s('lateral_raise', MuscleGroup.shoulders, '側平舉', 'Lateral Raise'),
  _s('front_raise', MuscleGroup.shoulders, '前平舉', 'Front Raise'),
  _s('rear_delt_fly', MuscleGroup.shoulders, '反向飛鳥', 'Rear Delt Fly'),
  _s('face_pull', MuscleGroup.shoulders, '臉拉', 'Face Pull'),
  _s('shrug', MuscleGroup.shoulders, '聳肩', 'Shrug'),

  // ── Arms 手臂 ──
  _s('barbell_curl', MuscleGroup.arms, '槓鈴彎舉', 'Barbell Curl'),
  _s('dumbbell_curl', MuscleGroup.arms, '啞鈴彎舉', 'Dumbbell Curl'),
  _s('hammer_curl', MuscleGroup.arms, '錘式彎舉', 'Hammer Curl'),
  _s('preacher_curl', MuscleGroup.arms, '牧師椅彎舉', 'Preacher Curl'),
  _s('tricep_pushdown', MuscleGroup.arms, '三頭肌下壓', 'Triceps Pushdown'),
  _s('skull_crusher', MuscleGroup.arms, '仰臥三頭伸展', 'Skull Crusher'),
  _s('overhead_tricep_extension', MuscleGroup.arms, '過頭三頭伸展', 'Overhead Triceps Extension'),
  _s('close_grip_bench', MuscleGroup.arms, '窄握臥推', 'Close-grip Bench Press'),

  // ── Core 核心 ──
  _s('plank', MuscleGroup.core, '棒式', 'Plank', type: TrackType.time),
  _s('crunch', MuscleGroup.core, '捲腹', 'Crunch', type: TrackType.reps),
  _s('hanging_leg_raise', MuscleGroup.core, '懸吊舉腿', 'Hanging Leg Raise', type: TrackType.reps),
  _s('russian_twist', MuscleGroup.core, '俄羅斯轉體', 'Russian Twist', type: TrackType.reps),
  _s('ab_wheel', MuscleGroup.core, '健腹輪', 'Ab Wheel Rollout', type: TrackType.reps),
  _s('cable_crunch', MuscleGroup.core, '繩索捲腹', 'Cable Crunch'),

  // ── Cardio 有氧（主流項目） ──
  _s('running', MuscleGroup.cardio, '跑步', 'Running',
      type: TrackType.cardio, icon: Icons.directions_run),
  _s('walking', MuscleGroup.cardio, '快走 / 坡度走', 'Walking / Incline Walk',
      type: TrackType.cardio, icon: Icons.directions_walk),
  _s('cycling', MuscleGroup.cardio, '飛輪 / 騎車', 'Cycling',
      type: TrackType.cardio, icon: Icons.directions_bike),
  _s('swimming', MuscleGroup.cardio, '游泳', 'Swimming',
      type: TrackType.cardio, icon: Icons.pool),
  _s('rowing_machine', MuscleGroup.cardio, '划船機', 'Rowing Machine',
      type: TrackType.cardio, icon: Icons.rowing),
  _s('elliptical', MuscleGroup.cardio, '滑步機', 'Elliptical',
      type: TrackType.cardio, icon: Icons.nordic_walking),
  _s('stair_climber', MuscleGroup.cardio, '爬梯機', 'Stair Climber',
      type: TrackType.cardio, icon: Icons.stairs),
  _s('jump_rope', MuscleGroup.cardio, '跳繩', 'Jump Rope',
      type: TrackType.cardio, icon: Icons.cable),
  _s('hiit', MuscleGroup.cardio, 'HIIT 間歇訓練', 'HIIT',
      type: TrackType.cardio, icon: Icons.bolt),
];

final Map<String, Exercise> _builtInById = {for (final e in builtInExercises) e.id: e};

Exercise? builtInById(String id) => _builtInById[id];

Exercise customFromJson(Map<String, dynamic> j) {
  final g = MuscleGroup.values.firstWhere((v) => v.name == j['group'],
      orElse: () => MuscleGroup.other);
  final t = TrackType.values.firstWhere((v) => v.name == j['type'],
      orElse: () => TrackType.weightReps);
  return Exercise(
    id: j['id'] as String,
    group: g,
    type: t,
    zh: j['zh'] as String,
    en: j['en'] as String,
    icon: groupIcons[g]!,
    custom: true,
  );
}
