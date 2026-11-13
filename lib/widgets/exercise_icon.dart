import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/exercise_catalog.dart';
import '../models/models.dart';

/// Looks up optional per-exercise artwork at `assets/exercises/<id>.png`.
/// When none exists we fall back to the Material icon placeholder.
class ExerciseArt {
  static final Set<String> _assets = {};

  static Future<void> init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _assets.addAll(manifest.listAssets().where((a) => a.startsWith('assets/exercises/')));
    } catch (_) {}
  }

  static String? pathFor(String id) {
    final p = 'assets/exercises/$id.png';
    return _assets.contains(p) ? p : null;
  }
}

class ExerciseIcon extends StatelessWidget {
  const ExerciseIcon(this.exercise, {super.key, this.size = 44});
  final Exercise exercise;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = groupColors[exercise.group]!;
    final art = ExerciseArt.pathFor(exercise.id);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: art != null
          ? Image.asset(art, width: size, height: size, fit: BoxFit.cover)
          : Icon(exercise.icon, size: size * 0.52, color: color),
    );
  }
}
