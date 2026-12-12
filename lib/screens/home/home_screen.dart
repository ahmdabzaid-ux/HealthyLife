import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../water/water_home_screen.dart';
import '../../app/app_locale.dart';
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
import '../../services/repositories.dart';
import '../../services/sleep_repository.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/workout_daily_summary.dart';
import '../../services/workout_history_repository.dart';
import '../workouts/workout_ui.dart';
import '../workouts/workouts_home_screen.dart';
import '../common/app_format.dart';
import '../nutrition/nutrition_ui.dart';
import '../sleep/sleep_ui.dart';
import '../water/water_ui.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../services/steps/steps_controller.dart';
import '../../services/steps/steps_service_factory.dart';
import '../../services/steps/steps_snapshot.dart';
import '../../widgets/theme_mode_picker.dart';
import '../../widgets/app_page_header.dart';

part 'home_cards.dart';
part 'activity_details_screen.dart';

/// HealthyLife Home Page.
///
/// The nutrition, water, sleep and workout cards read the same local storage
/// their tabs write to. Steps have no data source yet, so that card says so
/// instead of showing a number.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.stepsController});

  /// Tests and previews pass their own controller so the screen never touches
  /// the phone's health store.
  final StepsController? stepsController;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  // Reloads the dashboard when the calendar day changes under an open app.
  late final DayWatcher _dayWatcher = DayWatcher((_) => _reloadAll());

  // Steps from the phone's health store.
  StepsController? _steps;
  bool _ownsStepsController = false;

  // Water repository and daily summary
  final LocalWaterRepository _waterRepository = LocalWaterRepository();

  // Workout repository and today's summary
  final WorkoutHistoryRepository _workoutRepository =
      CardioMergedWorkoutHistoryRepository();

  WorkoutDailySummary _workoutSummary = WorkoutDailySummary.empty;
  bool _workoutSummaryLoading = true;
  bool _workoutSummaryFailed = false;

  int _waterConsumedMl = 0;
  int? _waterGoalMl;
  bool _waterSummaryLoading = true;
  bool _waterSummaryFailed = false;

  // Profile information
  String _profileFullName = ProfileDataStore.defaultProfile.fullName;
  // Nutrition repository and daily summary
  final LocalNutritionRepository _nutritionRepository =
      LocalNutritionRepository();

  double _nutritionConsumedKcal = 0;
  double? _nutritionGoalKcal;
  bool _nutritionSummaryLoading = true;
  bool _nutritionSummaryFailed = false;

  // Sleep repository and today's summary
  final SleepRepository _sleepRepository = createSleepRepository();

  int _todaySleepMinutes = 0;
  int _sleepGoalMinutes = 8 * 60;

  bool _hasTodaySleepRecord = false;
  bool _sleepSummaryLoading = true;
  bool _sleepSummaryFailed = false;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    HomeTabController.requested.addListener(_handleTabRequest);

    _reloadAll();

    _steps =
        widget.stepsController ??
        StepsController(service: createStepsService());
    _ownsStepsController = widget.stepsController == null;
    _steps!.addListener(_handleStepsChanged);
    // Opening the app is the moment to ask, and to refresh today's count.
    _steps!.load(askPermission: true);
  }

  void _handleStepsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    HomeTabController.requested.removeListener(_handleTabRequest);
    WidgetsBinding.instance.removeObserver(this);
    _steps?.removeListener(_handleStepsChanged);
    if (_ownsStepsController) _steps?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the app is the usual way an overnight day change shows up.
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      // The step count moves while the app is in the background.
      _steps?.load();
    }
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
      if (kDebugMode) {
        debugPrint('Failed to load workout summary: $error');
      }
      if (!mounted) return;

      setState(() {
        _workoutSummaryLoading = false;
        _workoutSummaryFailed = true;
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
      if (kDebugMode) {
        debugPrint('Failed to load nutrition summary: $error');
      }
      if (!mounted) return;

      setState(() {
        _nutritionSummaryLoading = false;
        _nutritionSummaryFailed = true;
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
      if (kDebugMode) {
        debugPrint('Failed to load sleep summary: $error');
      }
      if (!mounted) return;

      setState(() {
        _sleepSummaryLoading = false;
        _sleepSummaryFailed = true;
      });
    }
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
        _waterSummaryLoading = false;
      });
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Failed to load water summary: $error');
      }
      if (!mounted) return;

      setState(() {
        _waterSummaryLoading = false;
        _waterSummaryFailed = true;
      });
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
      if (kDebugMode) {
        debugPrint('Failed to load profile name: $error');
      }
    }
  }

  // Get the user's first name
  String _getGreetingName() {
    final name = _profileFullName.trim();

    if (name.isEmpty) {
      return tr(context, 'there');
    }

    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    _dayWatcher.scheduleCheck();

    return Scaffold(
      backgroundColor: appPalette.background,
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  /// The Water page has no bottom-navigation entry, so Progress opens it the
  /// same way the home dashboard does.
  Future<void> _openWaterPage() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WaterHomeScreen(repository: _waterRepository),
      ),
    );
    await _loadWaterSummary();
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
          // The Progress indicators jump to the tab that owns the number.
          onOpenTab: (index) => setState(() => _selectedIndex = index),
          onOpenWater: _openWaterPage,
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
                  snapshot: _steps?.snapshot ?? const StepsSnapshot.loading(),
                  onTap: _handleStepsTap,
                  onOpenSettings: _steps?.openSettings,
                ),
                const SizedBox(height: 20),
                Text(
                  _homeText(context, 'healthSummary'),
                  style: TextStyle(
                    color: appPalette.text,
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
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: appPalette.tintBlue,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.person_rounded,
                        size: 30,
                        color: appPalette.accent,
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
                                ? 'أهلًا، ${_getGreetingName()}!'
                                : 'Hello, ${_getGreetingName()}!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: appPalette.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _homeText(context, 'greetingSubtitle'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: appPalette.muted,
                              fontSize: 13,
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

        // Light / dark / system: the same choice the settings row offers.
        const ThemeModeButton(),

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
          icon: Icon(
            Icons.notifications_none_rounded,
            color: appPalette.text,
            size: 27,
          ),
        ),
      ],
    );
  }

  Widget _buildDateRow() {
    return Row(
      children: [
        Icon(Icons.calendar_month_rounded, color: appPalette.accent, size: 21),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            appFormatDate(context, DateTime.now()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: appPalette.text,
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
        loading: _nutritionSummaryLoading,
        value: nutritionAmount(context, _nutritionConsumedKcal, 'kcal'),
        subtitle: _nutritionSummaryFailed
            ? appLoadFailedLabel(context)
            : _nutritionGoalKcal == null || _nutritionGoalKcal! <= 0
            ? appText(context, 'Set calorie goal', 'حدد هدف السعرات')
            : appText(
                context,
                'Consumed of ${nutritionAmount(context, _nutritionGoalKcal, 'kcal')}',
                'المستهلك من ${nutritionAmount(context, _nutritionGoalKcal, 'kcal')}',
              ),
        icon: Icons.restaurant_rounded,
        iconColor: appPalette.orange,
        iconBackground: appPalette.tint(appPalette.orange),
        progress:
            _nutritionSummaryFailed ||
                _nutritionGoalKcal == null ||
                _nutritionGoalKcal! <= 0
            ? 0.0
            : (_nutritionConsumedKcal / _nutritionGoalKcal!)
                  .clamp(0.0, 1.0)
                  .toDouble(),
        progressColor: appPalette.orange,
        onTap: () {
          setState(() => _selectedIndex = 1);
        },
      ),
      _MetricData(
        title: _homeText(context, 'sleep'),
        loading: _sleepSummaryLoading,
        value: _hasTodaySleepRecord
            ? sleepLocalizedDuration(context, _todaySleepMinutes)
            : appText(context, 'Not logged today', 'لا يوجد تسجيل اليوم'),
        subtitle: _sleepSummaryFailed
            ? appLoadFailedLabel(context)
            : appText(
                context,
                'Sleep goal: ${sleepLocalizedDuration(context, _sleepGoalMinutes)}',
                'هدف النوم: ${sleepLocalizedDuration(context, _sleepGoalMinutes)}',
              ),
        icon: Icons.bedtime_rounded,
        iconColor: appPalette.purple,
        iconBackground: appPalette.tintPurple,
        progress:
            _sleepSummaryFailed ||
                !_hasTodaySleepRecord ||
                _sleepGoalMinutes <= 0
            ? 0.0
            : (_todaySleepMinutes / _sleepGoalMinutes)
                  .clamp(0.0, 1.0)
                  .toDouble(),
        progressColor: appPalette.purple,
        onTap: () => setState(() => _selectedIndex = 3),
      ),
      _MetricData(
        title: _homeText(context, 'water'),
        loading: _waterSummaryLoading,
        value: waterAmountText(context, _waterConsumedMl),
        subtitle: _waterSummaryFailed
            ? appLoadFailedLabel(context)
            : _waterGoalMl == null || _waterGoalMl! <= 0
            ? appText(context, 'Set your daily goal', 'حدد هدفك اليومي')
            : appText(
                context,
                'of ${waterAmountText(context, _waterGoalMl!)} daily goal',
                'الهدف اليومي ${waterAmountText(context, _waterGoalMl!)}',
              ),
        icon: Icons.water_drop_rounded,
        iconColor: appPalette.waterBlue,
        iconBackground: appPalette.tint(appPalette.waterBlue),
        progress:
            _waterSummaryFailed || _waterGoalMl == null || _waterGoalMl! <= 0
            ? 0.0
            : (_waterConsumedMl / _waterGoalMl!).clamp(0.0, 1.0).toDouble(),
        progressColor: appPalette.waterBlue,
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
        loading: _workoutSummaryLoading,
        value: workoutTodayWorkoutsLabel(context, _workoutSummary.workouts),
        subtitle: _workoutSummaryFailed
            ? appLoadFailedLabel(context)
            : workoutTodayDetailLabel(
                context,
                _workoutSummary.minutes,
                _workoutSummary.exercises,
              ),
        icon: Icons.fitness_center_rounded,
        iconColor: appPalette.accent,
        iconBackground: appPalette.tintBlue,
        progress: null,
        progressColor: appPalette.accent,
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
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [appPalette.surface, appPalette.tintBlueSolid],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: appPalette.border),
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
                  color: appPalette.surface,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: appPalette.accent,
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
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _homeText(context, 'aiDescription'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.muted,
                        fontSize: 13,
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
                  color: appPalette.hero,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.smart_toy_rounded,
                  color: appPalette.accent,
                  size: 39,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () =>
                  _showMessage(tr(context, 'startAnalysisUnavailable')),
              icon: Icon(Icons.arrow_forward_rounded, size: 19),
              label: Text(_homeText(context, 'startAnalysis')),
              style: ElevatedButton.styleFrom(
                backgroundColor: appPalette.primary,
                foregroundColor: appPalette.onPrimary,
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
        color: appPalette.elevated,
        boxShadow: [
          BoxShadow(
            color: appPalette.shadow,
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
          backgroundColor: appPalette.elevated,
          elevation: 0,
          selectedItemColor: appPalette.navActive,
          unselectedItemColor: appPalette.muted,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
          showUnselectedLabels: true,
          showSelectedLabels: true,
          iconSize: 23,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home_rounded),
              label: _homeText(context, 'navHome'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.restaurant_outlined),
              activeIcon: const Icon(Icons.restaurant_rounded),
              label: _homeText(context, 'nutrition'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.fitness_center_outlined),
              activeIcon: const Icon(Icons.fitness_center_rounded),
              label: _homeText(context, 'workouts'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bedtime_outlined),
              activeIcon: const Icon(Icons.bedtime_rounded),
              label: _homeText(context, 'sleep'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.insights_outlined),
              activeIcon: const Icon(Icons.insights_rounded),
              label: _homeText(context, 'progress'),
            ),
          ],
        ),
      ),
    );
  }

  /// A tap on the steps card asks for the health permission while the card has
  /// no count to show, and opens the activity details once it has one.
  void _handleStepsTap() {
    final StepsCardState? state = _steps?.snapshot.state;
    if (state == StepsCardState.data) {
      _openActivityDetails();
      return;
    }
    _steps?.requestAccess();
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
