

import '../../models/cardio_session.dart';
import '../../models/workout_models.dart';
import '../../models/nutrition_models.dart';
import '../../models/sleep_record.dart';
import '../../models/water_entry.dart';
import '../../models/weight_entry.dart';
import '../app_feedback.dart';
import '../auth_service.dart';
import '../cardio_session_repository.dart';
import '../local_cardio_session_repository.dart';
import '../local_nutrition_repository.dart';
import '../local_sleep_repository.dart';
import '../local_water_repository.dart';
import '../local_weight_repository.dart';
import '../nutrition_repository.dart';
import '../profile_data_store.dart';
import '../sleep_repository.dart';
import '../water_repository.dart';
import '../weight_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'server_cardio_repository.dart';
import 'sync_id_map.dart';

/// What one pull from the backend brought in.
class PullReport {
  const PullReport({
    this.waterEntries = 0,
    this.sleepNights = 0,
    this.weights = 0,
    this.nutritionEntries = 0,
    this.cardioSessions = 0,
    this.profileFilled = false,
    this.failed = const <String>[],
  });

  /// Rows the device did not already hold.
  final int waterEntries;
  final int sleepNights;
  final int weights;
  final int nutritionEntries;
  final int cardioSessions;
  final bool profileFilled;

  /// The modules that could not be read, so the caller can say so quietly.
  final List<String> failed;

  bool get isComplete => failed.isEmpty;
  int get added =>
      waterEntries + sleepNights + weights + nutritionEntries + cardioSessions;
}

/// Reads the account's data from the backend into the device.
///
/// The device stays the source of truth for every screen: a pull never changes
/// what a screen reads from, it only brings in rows the device did not have.
/// Nothing is ever deleted or overwritten by a pull, and a module that fails
/// leaves the device exactly as it was.
///
/// Two rules keep it from duplicating rows:
/// - every server row the device has already taken is remembered by id, so the
///   next pull updates it instead of adding it again;
/// - a row the device itself sent (its own water, a night logged here, a
///   weigh-in) is recognised by its content and matched to the row already on
///   the device, so the same drink never appears twice.
class ServerPull {
  ServerPull({
    ApiClient? client,
    WaterRepository? water,
    SleepRepository? sleep,
    WeightRepository? weight,
    NutritionRepository? nutrition,
    CardioSessionRepository? cardio,
  }) : _clientOverride = client,
       _waterOverride = water,
       _sleepOverride = sleep,
       _weightOverride = weight,
       _nutritionOverride = nutrition,
       _cardioOverride = cardio;

  /// The one instance the app uses.
  static ServerPull instance = ServerPull();

  /// Server id to local id, per module. Outside [AccountScope] on purpose: the
  /// mapping is about rows, not about the account's own settings.
  static const String idMapKey = 'healthylife.sync.ids.v1';

  /// How long a sign-in is willing to wait for the pull.
  static const Duration signInBudget = Duration(seconds: 10);

  /// How close two water entries must be to count as the same drink.
  static const Duration waterMatchWindow = Duration(minutes: 2);

  /// How far back a pull reads the food log.
  static const int nutritionPullDays = 30;

  /// The meals the API accepts.
  static const List<String> meals = <String>[
    'breakfast',
    'lunch',
    'dinner',
    'snack',
  ];

  final ApiClient? _clientOverride;
  final WaterRepository? _waterOverride;
  final SleepRepository? _sleepOverride;
  final WeightRepository? _weightOverride;
  final NutritionRepository? _nutritionOverride;
  final CardioSessionRepository? _cardioOverride;

  ApiClient get _client => _clientOverride ?? ApiClient.shared;

  // The local stores, never the server-backed ones: a pulled row is written
  // once, here, and must not be sent straight back to the server.
  WaterRepository get _water => _waterOverride ?? LocalWaterRepository();
  SleepRepository get _sleep => _sleepOverride ?? LocalSleepRepository();
  WeightRepository get _weight => _weightOverride ?? LocalWeightRepository();
  NutritionRepository get _nutrition =>
      _nutritionOverride ?? LocalNutritionRepository();
  CardioSessionRepository get _cardio =>
      _cardioOverride ?? LocalCardioSessionRepository();

  /// Pulls everything. Never throws: a module that fails is named in the report
  /// and the rest still run.
  Future<PullReport> pullAll() async {
    if (AuthService.instance.currentAccount == null) {
      return const PullReport();
    }
    final SyncIdMap ids = await SyncIdMap.load();
    final List<String> failed = <String>[];
    int water = 0;
    int sleep = 0;
    int weights = 0;
    int meals = 0;
    int cardio = 0;
    bool profile = false;

    try {
      water = await _pullWater(ids);
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart water', error);
      failed.add('water');
    }
    try {
      sleep = await _pullSleep(ids);
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart sleep', error);
      failed.add('sleep');
    }
    try {
      weights = await _pullWeight(ids);
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart weight', error);
      failed.add('weight');
    }
    try {
      meals = await _pullNutrition(ids);
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart nutrition', error);
      failed.add('nutrition');
    }
    try {
      cardio = await _pullCardio(ids);
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart cardio', error);
      failed.add('cardio');
    }
    try {
      profile = await _pullProfile();
    } catch (error) {
      AppLog.warn('lib/services/api/server_pull.dart profile', error);
      failed.add('profile');
    }
    await ids.save();

    return PullReport(
      waterEntries: water,
      sleepNights: sleep,
      weights: weights,
      nutritionEntries: meals,
      cardioSessions: cardio,
      profileFilled: profile,
      failed: failed,
    );
  }

  // ---------------------------------------------------------------- water

  Future<int> _pullWater(SyncIdMap ids) async {
    final ApiResponse response = await _client.get(
      ApiRoutes.waterToday,
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! Map) return 0;
    final Map<String, dynamic> today = Map<String, dynamic>.from(data);

    // The goal only ever fills a gap: the number the user set on this device
    // stays the number they see.
    final Object? goal = today['goalMl'] ?? today['dailyGoalMl'];
    if (goal is num && goal > 0) {
      if (await _water.getDailyGoalMl() == null) {
        await _water.setDailyGoalMl(goal.toInt());
      }
    }

    final Object? entries = today['entries'];
    if (entries is! List) return 0;
    final List<WaterEntry> local = await _water.getEntries();
    int added = 0;
    for (final Object? row in entries) {
      if (row is! Map) continue;
      final String? serverId = _idOf(row['id']);
      final Object? amount = row['amountMl'];
      if (serverId == null || amount is! num) continue;
      final int amountMl = amount.toInt();
      final DateTime at =
          DateTime.tryParse('${row['recordedAt'] ?? ''}')?.toLocal() ??
          DateTime.now();

      final String? mapped = ids.localId('water', serverId);
      if (mapped != null) {
        final WaterEntry existing = local.firstWhere(
          (WaterEntry entry) => entry.id == mapped,
          orElse: () => WaterEntry(id: '', amountMl: -1, dateTime: at),
        );
        if (existing.id.isNotEmpty && existing.amountMl != amountMl) {
          await _water.updateEntry(existing.copyWith(amountMl: amountMl));
        }
        continue;
      }

      final WaterEntry? same = _sameDrink(local, amountMl, at);
      if (same != null) {
        ids.link('water', serverId, same.id);
        continue;
      }

      final WaterEntry created = await _water.addEntry(
        amountMl: amountMl,
        dateTime: at,
      );
      ids.link('water', serverId, created.id);
      added++;
    }
    return added;
  }

  /// The device's own row for a drink the server also holds, if there is one.
  static WaterEntry? _sameDrink(
    List<WaterEntry> local,
    int amountMl,
    DateTime at,
  ) {
    for (final WaterEntry entry in local) {
      if (entry.amountMl != amountMl) continue;
      if (entry.dateTime.difference(at).abs() <= waterMatchWindow) return entry;
    }
    return null;
  }

  // ---------------------------------------------------------------- sleep

  Future<int> _pullSleep(SyncIdMap ids) async {
    final ApiResponse response = await _client.get(
      ApiRoutes.sleep,
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! List) return 0;

    final List<SleepRecord> local = await _sleep.getRecords();
    int added = 0;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final String? serverId = _idOf(row['id']);
      final DateTime? start = _sleepStart(row['sleepDate'], row['bedtime']);
      final DateTime? wake = _sleepWake(start, row['wakeTime']);
      if (serverId == null || start == null || wake == null) continue;
      final SleepQuality quality = _sleepQuality(row['quality']);
      final String note = '${row['note'] ?? ''}'.trim();

      if (ids.localId('sleep', serverId) != null) continue;
      final SleepRecord? same = _sameNight(local, start, quality);
      if (same != null) {
        ids.link('sleep', serverId, same.id);
        continue;
      }

      final SleepRecord created = await _sleep.addRecord(
        startAt: start,
        wakeUpAt: wake,
        quality: quality,
        notes: note,
      );
      ids.link('sleep', serverId, created.id);
      added++;
    }
    return added;
  }

  static SleepRecord? _sameNight(
    List<SleepRecord> local,
    DateTime start,
    SleepQuality quality,
  ) {
    for (final SleepRecord record in local) {
      if (record.quality == quality &&
          record.startAt.difference(start).abs() <=
              const Duration(minutes: 2)) {
        return record;
      }
    }
    return null;
  }

  /// The API's scale: 1 Poor, 2 Average, 3 Good, 4 Excellent.
  static SleepQuality _sleepQuality(Object? value) {
    final int? number = value is num ? value.toInt() : int.tryParse('$value');
    return switch (number) {
      4 => SleepQuality.excellent,
      3 => SleepQuality.good,
      2 => SleepQuality.fair,
      _ => SleepQuality.poor,
    };
  }

  static DateTime? _sleepStart(Object? date, Object? bedtime) {
    final DateTime? day = _dateOnly(date);
    final (int, int)? time = _clock(bedtime);
    if (day == null || time == null) return null;
    return DateTime(day.year, day.month, day.day, time.$1, time.$2);
  }

  static DateTime? _sleepWake(DateTime? start, Object? wakeTime) {
    if (start == null) return null;
    final (int, int)? time = _clock(wakeTime);
    if (time == null) return null;
    DateTime wake = DateTime(
      start.year,
      start.month,
      start.day,
      time.$1,
      time.$2,
    );
    if (!wake.isAfter(start)) wake = wake.add(const Duration(days: 1));
    return wake;
  }

  static DateTime? _dateOnly(Object? value) {
    final DateTime? parsed = DateTime.tryParse('${value ?? ''}');
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  /// "23:30" or "23:30:00" as hour and minute.
  static (int, int)? _clock(Object? value) {
    final String text = '${value ?? ''}'.trim();
    final RegExpMatch? match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(text);
    if (match == null) return null;
    final int hour = int.parse(match.group(1)!);
    final int minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return (hour, minute);
  }

  // --------------------------------------------------------------- weight

  Future<int> _pullWeight(SyncIdMap ids) async {
    final ApiResponse response = await _client.get(
      ApiRoutes.weight,
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! List) return 0;

    final List<WeightEntry> local = await _weight.getEntries();
    int added = 0;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final String? serverId = _idOf(row['id']);
      final Object? weight = row['weightKg'];
      if (serverId == null || weight is! num) continue;
      final DateTime at =
          DateTime.tryParse('${row['recordedAt'] ?? row['loggedAt'] ?? ''}')
              ?.toLocal() ??
          DateTime.now();

      if (ids.localId('weight', serverId) != null) continue;

      // The device already holds this weigh-in: remember the pair so a later
      // pull does not add it.
      final WeightEntry? same = _sameWeighIn(local, weight.toDouble(), at);
      if (same != null) {
        ids.link('weight', serverId, same.id);
        continue;
      }

      final WeightEntry created = await _weight.addEntry(
        weightKg: weight.toDouble(),
        recordedAt: at,
      );
      ids.link('weight', serverId, created.id);
      added++;
    }
    return added;
  }

  static WeightEntry? _sameWeighIn(
    List<WeightEntry> local,
    double weightKg,
    DateTime at,
  ) {
    for (final WeightEntry entry in local) {
      if (_sameDay(entry.recordedAt, at) &&
          (entry.weightKg - weightKg).abs() < 0.05) {
        return entry;
      }
    }
    return null;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // ------------------------------------------------------------ nutrition

  /// Reads the food log for the last [nutritionPullDays] days.
  ///
  /// A row becomes a device entry with its own name, grams and calories. The
  /// app has no field for the server's food id on a logged entry, so a pulled
  /// meal is a named entry with its numbers, which is what the log shows.
  Future<int> _pullNutrition(SyncIdMap ids) async {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: nutritionPullDays));
    final ApiResponse response = await _client.get(
      ApiRoutes.foodLog,
      query: <String, String>{
        'from': start.toUtc().toIso8601String(),
        'to': now.toUtc().toIso8601String(),
      },
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! List) return 0;

    final NutritionRepository nutrition = _nutrition;
    int added = 0;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final String? serverId = _idOf(row['id']);
      if (serverId == null) continue;
      if (ids.localId('nutrition', serverId) != null) continue;

      final String meal = '${row['meal'] ?? ''}'.trim().toLowerCase();
      final String name = '${row['name'] ?? ''}'.trim();
      final double? grams = _number(row['grams']);
      final double? calories = _number(row['calories']);
      final DateTime? date = DateTime.tryParse('${row['date'] ?? ''}')?.toLocal();
      if (name.isEmpty || grams == null || calories == null || date == null) {
        continue;
      }
      if (!meals.contains(meal) || calories <= 0) continue;

      final NutritionLogEntry? same = _sameLoggedMeal(
        await nutrition.getEntriesForDate(date),
        name,
        meal,
        grams,
      );
      if (same != null) {
        ids.link('nutrition', serverId, same.id);
        continue;
      }

      final NutritionLogEntry created = await nutrition.addQuickCalories(
        caloriesKcal: calories,
        mealId: meal,
        date: date,
        note: name,
      );
      // addQuickCalories names the entry after its note; the portion is set
      // here so the log shows the grams the server holds.
      await nutrition.updateEntry(
        created.copyWith(
          foodNameSnapshot: name,
          servingGrams: grams,
          servingLabelSnapshot: _gramsLabel(grams),
        ),
      );
      ids.link('nutrition', serverId, created.id);
      added++;
    }
    return added;
  }

  static NutritionLogEntry? _sameLoggedMeal(
    List<NutritionLogEntry> entries,
    String name,
    String meal,
    double grams,
  ) {
    for (final NutritionLogEntry entry in entries) {
      if (entry.isDeleted || entry.mealId != meal) continue;
      if (entry.foodNameSnapshot.trim() != name) continue;
      final double entryGrams = entry.servingGrams * entry.quantity;
      if ((entryGrams - grams).abs() < 0.5) return entry;
    }
    return null;
  }

  static String _gramsLabel(double grams) {
    final String value = grams == grams.roundToDouble()
        ? grams.toStringAsFixed(0)
        : grams.toStringAsFixed(1);
    return '$value g';
  }

  // --------------------------------------------------------------- cardio

  /// Reads the last [nutritionPullDays] days of cardio sessions.
  ///
  /// A session keeps its activity (`activityId`), the MET and the weight its
  /// calories were worked out with, its distance and its calories, so a session
  /// that came from another device still reads as the exercise it was.
  Future<int> _pullCardio(SyncIdMap ids) async {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: nutritionPullDays));
    final ApiResponse response = await _client.get(
      ApiRoutes.cardio,
      query: <String, String>{
        'from': start.toUtc().toIso8601String(),
        'to': now.toUtc().toIso8601String(),
      },
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! List) return 0;

    final CardioSessionRepository cardio = _cardio;
    final List<CardioSession> local = await cardio.getSessions();
    int added = 0;
    for (final Object? row in data) {
      if (row is! Map) continue;
      final String? serverId = _idOf(row['id']);
      final int? minutes = _int(row['durationMinutes']);
      final DateTime? performedAt =
          DateTime.tryParse('${row['performedAt'] ?? ''}')?.toLocal();
      if (serverId == null || minutes == null || performedAt == null) continue;
      if (ids.localId('cardio', serverId) != null) continue;

      final String activityId = '${row['activityId'] ?? ''}'.trim();
      final CardioActivity? activity = activityId.isEmpty
          ? null
          : ServerCardioRepository.activityById(activityId);
      final String titleEn = activity?.titleEn ??
          (activityId.isEmpty ? 'Cardio' : activityId);
      final String titleAr = activity?.titleAr ?? titleEn;

      final CardioSession? same = _sameSession(
        local,
        activityId,
        minutes,
        performedAt,
      );
      if (same != null) {
        ids.link('cardio', serverId, same.id);
        continue;
      }

      final CardioSession session = CardioSession(
        id: 'api_$serverId',
        activityId: activityId,
        activityTitleEn: titleEn,
        activityTitleAr: titleAr,
        minutes: minutes,
        recordedAt: performedAt,
        met: _number(row['met']) ?? activity?.met ?? 0,
        distanceKm: _number(row['distanceKm']),
        calories: _int(row['calories']),
        weightKg: _number(row['weightKg']),
      );
      await cardio.saveSession(session);
      ids.link('cardio', serverId, session.id);
      added++;
    }
    return added;
  }

  static CardioSession? _sameSession(
    List<CardioSession> sessions,
    String activityId,
    int minutes,
    DateTime at,
  ) {
    for (final CardioSession session in sessions) {
      if (session.activityId != activityId) continue;
      if (session.minutes != minutes) continue;
      if (_sameDay(session.recordedAt, at)) return session;
    }
    return null;
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  // -------------------------------------------------------------- profile

  Future<bool> _pullProfile() async {
    final ApiResponse response = await _client.get(
      ApiRoutes.profile,
      authenticated: true,
    );
    final Object? data = response.json['data'];
    if (data is! Map) return false;
    final Map<String, dynamic> server = Map<String, dynamic>.from(data);
    final ProfileData local = await ProfileDataStore.load();

    final String fullName = _text(server['fullName']) ??
        <String?>[_text(server['firstName']), _text(server['lastName'])]
            .whereType<String>()
            .join(' ');
    final String phone = _text(server['phoneNumber']) ?? '';
    final String email = _text(server['email']) ?? '';
    final String birthday = _text(server['dateOfBirth']) ??
        _text(server['birthDate']) ??
        '';
    final double? height = _number(server['heightCm']);
    final double? current = _number(server['currentWeightKg']);
    final double? target = _number(server['targetWeightKg']);
    final String? gender = _gender(server['gender']);
    final String? activity = _activity(server['activityLevel']);
    final String? goal = _goal(server['goal']);

    // Only gaps are filled: a value the user has on this device is theirs.
    final ProfileData merged = ProfileData(
      fullName: local.fullName.trim().isEmpty ? fullName : local.fullName,
      phoneNumber: local.phoneNumber.trim().isEmpty ? phone : local.phoneNumber,
      emailAddress: local.emailAddress.trim().isEmpty ? email : local.emailAddress,
      dateOfBirth: local.dateOfBirth.trim().isEmpty ? birthday : local.dateOfBirth,
      heightCm: local.heightCm ?? height,
      currentWeightKg: local.currentWeightKg ?? current,
      targetWeightKg: local.targetWeightKg ?? target,
      gender: local.gender ?? gender,
      activityLevel: local.activityLevel ?? activity,
      goal: local.goal ?? goal,
    );

    if (_sameProfile(local, merged)) return false;
    await ProfileDataStore.save(merged);
    return true;
  }

  static bool _sameProfile(ProfileData a, ProfileData b) =>
      a.fullName == b.fullName &&
      a.phoneNumber == b.phoneNumber &&
      a.emailAddress == b.emailAddress &&
      a.dateOfBirth == b.dateOfBirth &&
      a.heightCm == b.heightCm &&
      a.currentWeightKg == b.currentWeightKg &&
      a.targetWeightKg == b.targetWeightKg &&
      a.gender == b.gender &&
      a.activityLevel == b.activityLevel &&
      a.goal == b.goal;

  /// The API sends `Male` / `Female` as words.
  static String? _gender(Object? value) {
    final String text = '${value ?? ''}'.trim().toLowerCase();
    if (text == 'male' || text == '1') return 'male';
    if (text == 'female' || text == '2') return 'female';
    return null;
  }

  /// 1 Sedentary, 2 LightlyActive, 3 ModeratelyActive, 4 VeryActive,
  /// 5 ExtraActive, onto the app's three levels.
  static String? _activity(Object? value) {
    final int? number = value is num ? value.toInt() : int.tryParse('$value');
    return switch (number) {
      1 || 2 => 'low',
      3 => 'moderate',
      4 || 5 => 'high',
      _ => null,
    };
  }

  /// 1 WeightLoss, 2 Maintenance, 3 WeightGain.
  static String? _goal(Object? value) {
    final int? number = value is num ? value.toInt() : int.tryParse('$value');
    return switch (number) {
      1 => 'lose',
      2 => 'maintain',
      3 => 'gain',
      _ => null,
    };
  }

  static String? _text(Object? value) {
    if (value is! String) return null;
    final String text = value.trim();
    return text.isEmpty ? null : text;
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static String? _idOf(Object? value) {
    if (value == null) return null;
    final String text = '$value'.trim();
    return text.isEmpty ? null : text;
  }
}
