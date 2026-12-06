import 'package:flutter/material.dart';

/// A training split shown in the Workouts library.
class WorkoutSplit {
  const WorkoutSplit({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.icon,
    this.imageAsset,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final IconData icon;
  final String? imageAsset;
}

/// Where a cardio activity happens. The cardio catalogue groups its activities
/// by this, and the screen filters on it.
enum CardioCategory { indoor, outdoor, bodyweight }

/// How hard the activity is, as the catalogue labels it. The label follows the
/// activity's MET value: light under 4, moderate from 4 to 8, high from 8 up.
enum CardioIntensity { light, moderate, high }

/// Who the activity suits.
enum CardioLevel { beginner, intermediate, advanced }

/// A cardio activity in the catalogue.
///
/// [met] is the metabolic equivalent from the 2024 Adult Compendium of Physical
/// Activities (Herrmann et al.), and [metCode] is that Compendium's activity
/// code, so the number can be traced back to its row. Calories are estimated
/// from it with `0.0175 x MET x weight in kg x minutes`.
class CardioActivity {
  const CardioActivity({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.icon,
    required this.category,
    required this.intensity,
    required this.level,
    required this.goalEn,
    required this.goalAr,
    required this.minMinutes,
    required this.maxMinutes,
    required this.met,
    required this.metCode,
    this.imageAsset,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final IconData icon;
  final CardioCategory category;
  final CardioIntensity intensity;
  final CardioLevel level;

  /// What the activity trains, such as "Cardiovascular endurance".
  final String goalEn;
  final String goalAr;

  /// The suggested session length, in minutes.
  final int minMinutes;
  final int maxMinutes;

  final double met;
  final String metCode;

  /// The photo of someone doing this activity, under `assets/workouts/cardio/`.
  ///
  /// Null for now: the catalogue shows the activity icon instead. Adding a
  /// photo later is a data change here and nothing in the screens moves.
  final String? imageAsset;
}
