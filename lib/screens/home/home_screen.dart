import 'package:flutter/material.dart';

import '../water/water_home_screen.dart';
import '../../app/app_locale.dart';
import '../../app/app_theme.dart';
import '../common/day_watcher.dart';
import '../profile/notification_settings_screen.dart';
import '../profile/profile_screen.dart';
import '../progress/progress_screen.dart';
import 'home_tabs.dart';
import '../../services/local_water_repository.dart';
import '../../services/profile_data_store.dart';
import '../nutrition/nutrition_home_screen.dart';
import '../sleep/sleep_home_screen.dart';
import '../../services/local_nutrition_repository.dart';
import '../../services/local_sleep_repository.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/workout_daily_summary.dart';
import '../../services/workout_history_repository.dart';
import '../workouts/workout_ui.dart';
import '../workouts/workouts_home_screen.dart';

/// HealthyLife Home Page.
///
/// The nutrition, water, sleep and workout cards read the same local storage
/// their tabs write to. Steps have no data source yet, so that card says so
/// instead of showing a number.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  // Reloads the dashboard when the calendar day changes under an open app.
  late final DayWatcher _dayWatcher = DayWatcher((_) => _reloadAll());

  // Water repository and daily summary
  final LocalWaterRepository _waterRepository = LocalWaterRepository();

  // Workout repository and today's summary
  final WorkoutHistoryRepository _workoutRepository =
      LocalWorkoutHistoryRepository();

  WorkoutDailySummary _workoutSummary = WorkoutDailySummary.empty;
  bool _workoutSummaryLoading = true;

  int _waterConsumedMl = 0;
  int? _waterGoalMl;

  // Profile information
  String _profileFullName = ProfileDataStore.defaultProfile.fullName;
  // Nutrition repository and daily summary
  final LocalNutritionRepository _nutritionRepository =
      LocalNutritionRepository();

  double _nutritionConsumedKcal = 0;
  double? _nutritionGoalKcal;
  bool _nutritionSummaryLoading = true;

  // Sleep repository and today's summary
  final LocalSleepRepository _sleepRepository = LocalSleepRepository();

  int _todaySleepMinutes = 0;
  int _sleepGoalMinutes = 8 * 60;

  bool _hasTodaySleepRecord = false;
  bool _sleepSummaryLoading = true;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    HomeTabController.requested.addListener(_handleTabRequest);

    _reloadAll();
  }

  @override
  void dispose() {
    HomeTabController.requested.removeListener(_handleTabRequest);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is the usual way an overnight day change shows up.
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  void _reloadAll() {
    _loadWaterSummary();
    _loadProfileName();
    _loadNutritionSummary();
    _loadTodaySleepSummary();
    _loadWorkoutSummary();
  }

  // A pushed screen (Profile) asks the shell to show one of its tabs.
  void _handleTabRequest() {
    final index = HomeTabController.requested.value;
    if (index == null) return;

    HomeTabController.consume();
    if (!mounted) return;

    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _selectedIndex = index);
    _reloadAll();
  }

  // Load today's workout summary from the saved sessions
  Future<void> _loadWorkoutSummary() async {
    try {
      final sessions = await _workoutRepository.getSessions();

      if (!mounted) return;

      setState(() {
        _workoutSummary = WorkoutDailySummary.fromSessions(sessions);
        _workoutSummaryLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to load workout summary: $error');

      if (!mounted) return;

      setState(() {
        _workoutSummaryLoading = false;
      });
    }
  }

  // Load today's nutrition summary
  Future<void> _loadNutritionSummary() async {
    try {
      final today = DateTime.now();

      final entries = await _nutritionRepository.getEntriesForDate(today);

      final targets = await _nutritionRepository.getTargetsForDate(today);

      final consumed = entries
          .map((entry) => entry.nutrientsSnapshot.caloriesKcal)
          .whereType<double>()
          .fold<double>(0, (total, calories) => total + calories);

      if (!mounted) return;

      setState(() {
        _nutritionConsumedKcal = consumed;
        _nutritionGoalKcal = targets.caloriesKcal;
        _nutritionSummaryLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to load nutrition summary: $error');

      if (!mounted) return;

      setState(() {
        _nutritionSummaryLoading = false;
      });
    }
  }

  // Load today's sleep records and sleep goal
  Future<void> _loadTodaySleepSummary() async {
    try {
      final today = DateTime.now();

      final records = await _sleepRepository.getRecords();

      final goal = await _sleepRepository.getSleepGoalMinutes();

      // Count sleep sessions by the date the user woke up.
      final todayRecords = records.where((record) {
        final wakeUp = record.wakeUpAt;

        return wakeUp.year == today.year &&
            wakeUp.month == today.month &&
            wakeUp.day == today.day;
      }).toList();

      // Add all sleep sessions completed today.
      final totalMinutes = todayRecords.fold<int>(
        0,
        (total, record) => total + record.durationMinutes,
      );

      if (!mounted) return;

      setState(() {
        _todaySleepMinutes = totalMinutes;
        _sleepGoalMinutes = goal;
        _hasTodaySleepRecord = todayRecords.isNotEmpty;
        _sleepSummaryLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to load sleep summary: $error');

      if (!mounted) return;

      setState(() {
        _sleepSummaryLoading = false;
      });
    }
  }

  // Format calorie values
  String _formatNutritionCalories(double calories) {
    return calories.round().toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  // Format sleep duration
  String _formatSleepDuration(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (_isArabic) {
      if (minutes == 0) return '$hours ساعات';
      return '$hours ساعات و$minutes دقيقة';
    }

    return '${hours} h ${minutes.toString().padLeft(2, '0')} min';
  }

  // Format sleep goal
  String _formatSleepGoal(int totalMinutes) {
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (_isArabic) {
      if (minutes == 0) return '$hours ساعات';
      return '$hours ساعات و$minutes دقيقة';
    }

    if (minutes == 0) return '${hours} h';

    return '${hours} h ${minutes} min';
  }

  // Load today's water consumption and daily goal
  Future<void> _loadWaterSummary() async {
    try {
      final entries = await _waterRepository.getEntries();
      final goal = await _waterRepository.getDailyGoalMl();

      final today = DateTime.now();

      final consumed = entries
          .where(
            (entry) =>
                entry.dateTime.year == today.year &&
                entry.dateTime.month == today.month &&
                entry.dateTime.day == today.day,
          )
          .fold<int>(0, (total, entry) => total + entry.amountMl);

      if (!mounted) return;

      setState(() {
        _waterConsumedMl = consumed;
        _waterGoalMl = goal;
      });
    } catch (error) {
      debugPrint('Failed to load water summary: $error');
    }
  }

  // Load the saved profile information
  Future<void> _loadProfileName() async {
    try {
      final profile = await ProfileDataStore.load();

      if (!mounted) return;

      setState(() {
        _profileFullName = profile.fullName.trim().isNotEmpty
            ? profile.fullName.trim()
            : ProfileDataStore.defaultProfile.fullName;
      });
    } catch (error) {
      debugPrint('Failed to load profile name: $error');
    }
  }

  // Format water amounts
  String _formatWaterVolume(int amountMl) {
    if (amountMl < 1000) {
      return '$amountMl ml';
    }

    final liters = (amountMl / 1000)
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');

    return '$liters L';
  }

  // Get the user's first name
  String _getGreetingName() {
    final name = _profileFullName.trim();

    if (name.isEmpty) {
      return _isArabic ? 'صديقي' : 'there';
    }

    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    _dayWatcher.scheduleCheck();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 1:
        return NutritionHomeScreen(
          onBack: () {
            setState(() => _selectedIndex = 0);
            _loadNutritionSummary();
          },
        );
      case 2:
        return WorkoutsHomeScreen(
          onBack: () {
            setState(() => _selectedIndex = 0);
            _reloadAll();
          },
        );
      case 3:
        return SleepHomeScreen(
          onBack: () {
            setState(() => _selectedIndex = 0);
            _loadTodaySleepSummary();
          },
        );
      case 4:
        return ProgressScreen(
          onBack: () {
            setState(() => _selectedIndex = 0);
            _reloadAll();
          },
        );
      default:
        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildDateRow(),
                const SizedBox(height: 14),
                _StepsProgressCard(
                  isArabic: _isArabic,
                  onTap: _openActivityDetails,
                ),
                const SizedBox(height: 20),
                Text(
                  _homeText(context, 'healthSummary'),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                _buildHealthGrid(),
                const SizedBox(height: 16),
                _buildAiAssistantCard(),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
    }
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              onTap: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                );

                await _loadProfileName();
              },
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  children: [
                    // Profile Avatar
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFDDEBFF),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_rounded,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),

                    const SizedBox(width: 10),

                    // User Name and Greeting
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isArabic
                                ? 'أهلًا ، ${_getGreetingName()}!'
                                : 'Hello, ${_getGreetingName()}!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _homeText(context, 'greetingSubtitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 4),

        // Language Selector
        _LanguageToggle(isArabic: _isArabic),

        // Notifications: opens the real settings screen; there is no unread
        // badge because the app has no notification inbox.
        IconButton(
          tooltip: _homeText(context, 'notifications'),
          onPressed: () async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            );
          },
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.text,
            size: 27,
          ),
        ),
      ],
    );
  }

  Widget _buildDateRow() {
    return Row(
      children: [
        const Icon(
          Icons.calendar_month_rounded,
          color: AppColors.primary,
          size: 21,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _formattedDate(_isArabic),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHealthGrid() {
    final metrics = <_MetricData>[
      _MetricData(
        title: _homeText(context, 'nutrition'),
        value: _nutritionSummaryLoading
            ? '...'
            : '${_formatNutritionCalories(_nutritionConsumedKcal)} kcal',
        subtitle: _nutritionGoalKcal == null || _nutritionGoalKcal! <= 0
            ? (_isArabic ? 'حدد هدف السعرات' : 'Set calorie goal')
            : (_isArabic
                  ? 'المستهلك من ${_formatNutritionCalories(_nutritionGoalKcal!)} كالوري'
                  : 'Consumed of ${_formatNutritionCalories(_nutritionGoalKcal!)} kcal'),
        icon: Icons.restaurant_rounded,
        iconColor: const Color(0xFFFF8B25),
        iconBackground: const Color(0xFFFFF0E4),
        progress: _nutritionGoalKcal == null || _nutritionGoalKcal! <= 0
            ? 0.0
            : (_nutritionConsumedKcal / _nutritionGoalKcal!)
                  .clamp(0.0, 1.0)
                  .toDouble(),
        progressColor: const Color(0xFFFF982F),
        onTap: () {
          setState(() => _selectedIndex = 1);
        },
      ),
      _MetricData(
        title: _homeText(context, 'sleep'),

        value: _sleepSummaryLoading
            ? '...'
            : _hasTodaySleepRecord
            ? _formatSleepDuration(_todaySleepMinutes)
            : (_isArabic ? 'لم تسجل نوم اليوم' : 'Not logged today'),

        subtitle: _sleepSummaryLoading
            ? '...'
            : (_isArabic
                  ? 'هدف النوم: ${_formatSleepGoal(_sleepGoalMinutes)}'
                  : 'Sleep goal: ${_formatSleepGoal(_sleepGoalMinutes)}'),

        icon: Icons.bedtime_rounded,
        iconColor: const Color(0xFF8158F5),
        iconBackground: const Color(0xFFF0EAFE),

        progress:
            _sleepSummaryLoading ||
                !_hasTodaySleepRecord ||
                _sleepGoalMinutes <= 0
            ? 0.0
            : (_todaySleepMinutes / _sleepGoalMinutes)
                  .clamp(0.0, 1.0)
                  .toDouble(),

        progressColor: const Color(0xFF8A61F6),

        onTap: () => setState(() => _selectedIndex = 3),
      ),
      _MetricData(
        title: _homeText(context, 'water'),
        value: _formatWaterVolume(_waterConsumedMl),
        subtitle: _waterGoalMl == null || _waterGoalMl! <= 0
            ? (_isArabic ? 'حدد هدفك اليومي' : 'Set your daily goal')
            : (_isArabic
                  ? 'الهدف اليومي ${_formatWaterVolume(_waterGoalMl!)}'
                  : 'of ${_formatWaterVolume(_waterGoalMl!)} daily goal'),
        icon: Icons.water_drop_rounded,
        iconColor: const Color(0xFF1687FF),
        iconBackground: const Color(0xFFE7F3FF),
        progress: _waterGoalMl == null || _waterGoalMl! <= 0
            ? 0.0
            : (_waterConsumedMl / _waterGoalMl!).clamp(0.0, 1.0).toDouble(),
        progressColor: const Color(0xFF1687FF),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => WaterHomeScreen(repository: _waterRepository),
            ),
          );
          await _loadWaterSummary();
        },
      ),
      _MetricData(
        title: _homeText(context, 'workouts'),
        value: _workoutSummaryLoading
            ? '...'
            : workoutTodayWorkoutsLabel(context, _workoutSummary.workouts),
        subtitle: _workoutSummaryLoading
            ? '...'
            : workoutTodayDetailLabel(
                context,
                _workoutSummary.minutes,
                _workoutSummary.exercises,
              ),
        icon: Icons.fitness_center_rounded,
        iconColor: const Color(0xFF245BFF),
        iconBackground: const Color(0xFFE8F0FF),
        progress: null,
        progressColor: const Color(0xFF245BFF),
        onTap: () => setState(() => _selectedIndex = 2),
      ),
    ];

    return GridView.builder(
      itemCount: metrics.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.13,
      ),
      itemBuilder: (context, index) => _MetricCard(data: metrics[index]),
    );
  }

  Widget _buildAiAssistantCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFFF1F7FF), Color(0xFFE4F0FF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDDEBFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _homeText(context, 'aiTitle'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _homeText(context, 'aiDescription'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xD1FFFFFF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.smart_toy_rounded,
                  color: AppColors.primary,
                  size: 39,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => _showMessage(_homeText(context, 'aiLater')),
              icon: Icon(
                _isArabic
                    ? Icons.arrow_back_rounded
                    : Icons.arrow_forward_rounded,
                size: 19,
              ),
              label: Text(_homeText(context, 'startAnalysis')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0x14233C72),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() => _selectedIndex = index);

            // Every tab reloads its own data; the dashboard refreshes here so
            // it never shows numbers from an earlier visit.
            if (index == 0) _reloadAll();
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: const Color(0xFF8290AA),
          selectedFontSize: 10.5,
          unselectedFontSize: 10,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          showUnselectedLabels: true,
          showSelectedLabels: true,
          iconSize: 23,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_rounded),
              label: _homeText(context, 'navHome'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.restaurant_rounded),
              label: _homeText(context, 'nutrition'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.fitness_center_rounded),
              label: _homeText(context, 'workouts'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bedtime_rounded),
              label: _homeText(context, 'sleep'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.insights_rounded),
              label: _homeText(context, 'progress'),
            ),
          ],
        ),
      ),
    );
  }

  void _openActivityDetails() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ActivityDetailsScreen()),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.isArabic});

  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEAF1FF),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: AppLocale.toggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Text(
            isArabic ? 'ع | EN' : 'EN | ع',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepsProgressCard extends StatelessWidget {
  const _StepsProgressCard({
    required this.isArabic,
    required this.onTap,
    this.showAction = true,
  });

  final bool isArabic;
  final VoidCallback? onTap;
  final bool showAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xFF3287FF), Color(0xFF0758F6)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: const Color(0x331C65F5),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.directions_walk_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _homeText(context, 'stepsProgress'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (showAction) ...[
                    const SizedBox(width: 5),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0x2EFFFFFF),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _homeText(context, 'viewActivity'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              isArabic
                                  ? Icons.chevron_left_rounded
                                  : Icons.chevron_right_rounded,
                              size: 17,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(3),
                          child: CircularProgressIndicator(
                            value: 0,
                            strokeWidth: 9,
                            backgroundColor: const Color(0x667DB6FF),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.directions_walk_rounded,
                              size: 28,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _homeText(context, 'stepsNoValue'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            _homeText(context, 'stepsNoValue'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 31,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _homeText(context, 'stepGoal'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Container(height: 1, color: const Color(0x55FFFFFF)),
                        const SizedBox(height: 8),
                        Text(
                          _homeText(context, 'stepsNotConnected'),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.progress,
    required this.progressColor,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final double? progress;
  final Color progressColor;
  final VoidCallback onTap;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});

  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEAF0FA)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D263B68),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: data.iconBackground,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Icon(data.icon, size: 22, color: data.iconColor),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    isArabic
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: const Color(0xFF52678D),
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  data.value,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 10.5,
                  height: 1.2,
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 6,
                child: data.progress == null
                    ? const SizedBox.shrink()
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: data.progress!,
                          backgroundColor: const Color(0xFFE7ECF5),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            data.progressColor,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivityDetailsScreen extends StatelessWidget {
  const ActivityDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: Text(_homeText(context, 'activityDetails')),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: AppColors.text,
        elevation: 0,
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StepsProgressCard(
                isArabic: Localizations.localeOf(context).languageCode == 'ar',
                onTap: null,
                showAction: false,
              ),
              const SizedBox(height: 18),
              Text(
                _homeText(context, 'activityBreakdown'),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ActivityStatCard(
                      icon: Icons.route_rounded,
                      label: _homeText(context, 'distance'),
                      value: _homeText(context, 'distanceValue'),
                      color: const Color(0xFF1687FF),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActivityStatCard(
                      icon: Icons.timer_outlined,
                      label: _homeText(context, 'activeTime'),
                      value: _homeText(context, 'activeTimeValue'),
                      color: const Color(0xFF20B87A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ActivityStatCard(
                icon: Icons.local_fire_department_rounded,
                label: _homeText(context, 'activeCalories'),
                value: _homeText(context, 'activeCaloriesValue'),
                color: const Color(0xFFFF8B25),
                horizontal: true,
              ),
              const SizedBox(height: 14),
              Text(
                _homeText(context, 'sampleDataNotice'),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityStatCard extends StatelessWidget {
  const _ActivityStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.horizontal = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAF0FA)),
      ),
      child: horizontal
          ? Row(
              children: [
                _iconBubble(),
                const SizedBox(width: 12),
                Expanded(child: _labels()),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_iconBubble(), const SizedBox(height: 12), _labels()],
            ),
    );
  }

  Widget _iconBubble() {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Color.fromARGB(31, color.red, color.green, color.blue),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: 24),
    );
  }

  Widget _labels() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

String _formattedDate(bool isArabic) {
  final now = DateTime.now();
  const englishWeekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const arabicWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  const englishMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const arabicMonths = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final weekday = now.weekday - 1;
  final month = now.month - 1;
  if (isArabic) {
    return '${arabicWeekdays[weekday]}، ${now.day} ${arabicMonths[month]} ${now.year}';
  }
  return '${englishWeekdays[weekday]}, ${englishMonths[month]} ${now.day}, ${now.year}';
}

String _homeText(BuildContext context, String key) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final pair = _homeStrings[key];
  if (pair == null) return key;
  return pair[isArabic ? 1 : 0];
}

const Map<String, List<String>> _homeStrings = {
  'greeting': ['Good morning, Ahmed!', 'صباح الخير، أحمد!'],
  'greetingSubtitle': ["Let's make today healthier.", 'لنجعل اليوم أكثر صحة.'],
  'notifications': ['Notifications', 'الإشعارات'],
  'healthSummary': ["Today's Health Summary", 'ملخص صحتك اليوم'],
  'stepsProgress': ['Steps Progress', 'تقدم الخطوات'],
  'viewActivity': ['View Activity', 'عرض النشاط'],
  'stepGoal': ['of 10,000 steps', 'من 10,000 خطوة'],
  'stepsNoValue': ['—', '—'],
  'stepsNotConnected': [
    'Step counting is not connected yet. Your daily total will appear here once a step source is added.',
    'عدّ الخطوات مش متوصل لحد الآن. مجموعك اليومي هيظهر هنا لما يتوصل مصدر للخطوات.',
  ],
  'nutrition': ['Nutrition', 'التغذية'],
  'nutritionGoal': ['Consumed of 2,500 kcal', 'المستهلك من 2,500 سعرة'],
  'sleep': ['Sleep', 'النوم'],
  'sleepValue': ['7 h 20 min', '7 ساعات و20 دقيقة'],
  'sleepGoal': ['Sleep goal: 8 h', 'الهدف: 8 ساعات'],
  'water': ['Water', 'المياه'],
  'waterValue': ['1.8 L', '1.8 لتر'],
  'waterGoal': ['of 2.5 L daily goal', 'من هدف يومي 2.5 لتر'],
  'weight': ['Weight', 'الوزن'],
  'weightValue': ['82 kg', '82 كجم'],
  'weightGoal': ['Target: 78 kg', 'الهدف: 78 كجم'],
  'aiTitle': ['AI Exercise Assistant', 'المساعد الذكي للتمارين'],
  'aiDescription': [
    'Analyze your exercise and get personalized feedback.',
    'حلل تمارينك واحصل على ملاحظات مخصصة.',
  ],
  'startAnalysis': ['Start Analysis', 'ابدأ التحليل'],
  'aiLater': [
    'The exercise assistant needs the account server. It will work here once the server is connected.',
    'المساعد الذكي للتمارين محتاج السيرفر. هيشتغل هنا لما السيرفر يتوصل.',
  ],
  'navHome': ['Home', 'الرئيسية'],
  'workouts': ['Workouts', 'التمارين'],
  'progress': ['Progress', 'التقدم'],
  'activityDetails': ['Activity Details', 'تفاصيل النشاط'],
  'activityBreakdown': ['Activity Overview', 'ملخص النشاط'],
  'distance': ['Distance', 'المسافة'],
  'distanceValue': ['—', '—'],
  'activeTime': ['Active Time', 'مدة النشاط'],
  'activeTimeValue': ['—', '—'],
  'activeCalories': ['Active Calories', 'السعرات المحروقة بالنشاط'],
  'activeCaloriesValue': ['—', '—'],
  'sampleDataNotice': [
    'Step and activity data is not connected yet. These numbers will fill in when a step source is added.',
    'بيانات الخطوات والنشاط مش متوصلة لحد الآن. الأرقام دي هتتعبأ لما يتوصل مصدر للخطوات.',
  ],
};
