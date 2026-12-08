import 'profile_data_store.dart';

/// The goals the app derives from the onboarding profile.
///
/// Height, weight, age, sex, activity level and goal are collected once during
/// onboarding; this class turns them into the numbers the rest of the app
/// already shows, so nothing has to be entered twice. Every method is a pure
/// function of [ProfileData] and returns null when the profile does not hold
/// enough information, which leaves that screen on its existing default.
class ProfileTargets {
  ProfileTargets._();

  /// Mifflin-St Jeor, the standard resting-energy estimate for adults:
  /// `10 x kg + 6.25 x cm - 5 x years + 5` for men,
  /// `10 x kg + 6.25 x cm - 5 x years - 161` for women.
  static const double maleConstant = 5;
  static const double femaleConstant = -161;

  /// The three levels the onboarding form offers, with the usual activity
  /// factors for a lightly, moderately and heavily active week.
  static const double lowActivityFactor = 1.375;
  static const double moderateActivityFactor = 1.55;
  static const double highActivityFactor = 1.725;

  /// Water: 35 ml per kilogram of body weight.
  static const double waterMlPerKg = 35;

  /// Derived water goals are rounded to the nearest 50 ml.
  static const int waterRoundToMl = 50;

  /// Derived daily calories are rounded to the nearest 10 kcal.
  static const int caloriesRoundToKcal = 10;

  /// The macro split of the calorie target: 30% protein, 40% carbs and 30% fat,
  /// at 4 kcal per gram of protein and carbs and 9 kcal per gram of fat.
  static const double proteinShare = 0.30;
  static const double carbsShare = 0.40;
  static const double fatShare = 0.30;
  static const double kcalPerGramProtein = 4;
  static const double kcalPerGramCarbs = 4;
  static const double kcalPerGramFat = 9;

  /// The onboarding goal moves the calorie target away from maintenance:
  /// a cutting goal takes 500 kcal a day off it, a bulking goal adds 300.
  static const double cutAdjustmentKcal = -500;
  static const double bulkAdjustmentKcal = 300;

  /// The activity factor for an onboarding level, or null when it is missing.
  static double? activityFactor(String? level) => switch (level) {
    'low' => lowActivityFactor,
    'moderate' => moderateActivityFactor,
    'high' => highActivityFactor,
    _ => null,
  };

  /// The calorie adjustment for an onboarding goal. Null when the goal is
  /// missing, and zero when the user wants to stay where they are.
  static double? goalAdjustmentKcal(String? goal) => switch (goal) {
    'lose' => cutAdjustmentKcal,
    'gain' => bulkAdjustmentKcal,
    'maintain' => 0,
    _ => null,
  };

  /// Whole years on [today], or null when [dateOfBirth] is missing or cannot be
  /// read. The sign-up picker writes `dd/MM/yyyy`; ISO dates are accepted too.
  static int? ageFrom(String dateOfBirth, {DateTime? today}) {
    final date = _parseDate(dateOfBirth);
    if (date == null) return null;
    final now = today ?? DateTime.now();
    var age = now.year - date.year;
    if (now.month < date.month ||
        (now.month == date.month && now.day < date.day)) {
      age -= 1;
    }
    return age >= 0 && age <= 120 ? age : null;
  }

  static DateTime? _parseDate(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    final iso = DateTime.tryParse(text);
    if (iso != null) return iso;
    final parts = text.split(RegExp(r'[/\-.]'));
    if (parts.length != 3) return null;
    final numbers = parts.map(int.tryParse).toList();
    if (numbers.any((part) => part == null)) return null;
    final int day;
    final int month;
    final int year;
    if (parts.first.length == 4) {
      // yyyy/MM/dd
      year = numbers[0]!;
      month = numbers[1]!;
      day = numbers[2]!;
    } else {
      // dd/MM/yyyy, the order the onboarding picker writes.
      day = numbers[0]!;
      month = numbers[1]!;
      year = numbers[2]!;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final date = DateTime(year, month, day);
    if (date.month != month || date.day != day) return null;
    return date;
  }

  /// Mifflin-St Jeor basal metabolic rate, or null when the profile is missing
  /// weight, height, age or sex.
  static double? bmr(ProfileData profile, {DateTime? today}) {
    final weight = profile.currentWeightKg;
    final height = profile.heightCm;
    final age = ageFrom(profile.dateOfBirth, today: today);
    final constant = switch (profile.gender) {
      'male' => maleConstant,
      'female' => femaleConstant,
      _ => null,
    };
    if (weight == null || height == null || age == null || constant == null) {
      return null;
    }
    if (weight <= 0 || height <= 0) return null;
    return 10 * weight + 6.25 * height - 5 * age + constant;
  }

  /// BMR times the onboarding activity level, moved by the onboarding goal and
  /// rounded to the nearest 10 kcal. The goal is only ever the starting point:
  /// a calorie target saved on the goals screen still wins over this one.
  static double? dailyCalories(ProfileData profile, {DateTime? today}) {
    final base = bmr(profile, today: today);
    final factor = activityFactor(profile.activityLevel);
    if (base == null || factor == null) return null;
    final maintenance = base * factor;
    final adjustment = goalAdjustmentKcal(profile.goal) ?? 0;
    return _roundTo(maintenance + adjustment, caloriesRoundToKcal);
  }

  /// The macro grams for a calorie target, rounded to whole grams. Null when
  /// there is no calorie target to split.
  static MacroTargets? macrosFor(double? caloriesKcal) {
    if (caloriesKcal == null || caloriesKcal <= 0) return null;
    return MacroTargets(
      proteinG: (caloriesKcal * proteinShare / kcalPerGramProtein).round(),
      carbsG: (caloriesKcal * carbsShare / kcalPerGramCarbs).round(),
      fatG: (caloriesKcal * fatShare / kcalPerGramFat).round(),
    );
  }

  /// 35 ml per kilogram of body weight, rounded to the nearest 50 ml.
  static int? waterGoalMl(ProfileData profile) {
    final weight = profile.currentWeightKg;
    if (weight == null || weight <= 0) return null;
    return _roundTo(weight * waterMlPerKg, waterRoundToMl).round();
  }

  static double _roundTo(double value, int step) =>
      ((value / step).round() * step).toDouble();
}

/// Whole grams of each macro for one calorie target.
class MacroTargets {
  const MacroTargets({
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final int proteinG;
  final int carbsG;
  final int fatG;
}
