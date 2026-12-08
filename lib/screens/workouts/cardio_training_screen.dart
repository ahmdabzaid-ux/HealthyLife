import 'package:flutter/material.dart';

import '../../models/cardio_session.dart';
import '../../models/workout_models.dart';
import '../../services/cardio_session_repository.dart';
import '../../services/local_cardio_session_repository.dart';
import '../../services/local_weight_repository.dart';
import '../../services/weight_repository.dart';
import '../../services/workout_catalog.dart';
import 'cardio_activity_screen.dart';
import 'cardio_math.dart';
import 'cardio_ui.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';

/// The cardio catalogue: search, two filters that work together, the last
/// seven days, and the sessions logged in them.
class CardioTrainingScreen extends StatefulWidget {
  const CardioTrainingScreen({
    super.key,
    this.cardioRepository,
    this.weightRepository,
    this.today,
  });

  final CardioSessionRepository? cardioRepository;
  final WeightRepository? weightRepository;

  /// Fixed "today" for tests; the screens use the real date otherwise.
  final DateTime? today;

  @override
  State<CardioTrainingScreen> createState() => _CardioTrainingScreenState();
}

class _CardioTrainingScreenState extends State<CardioTrainingScreen> {
  late final CardioSessionRepository _cardio;
  late final WeightRepository _weights;

  final TextEditingController _search = TextEditingController();

  int _categoryIndex = 0;
  int _intensityIndex = 0;

  List<CardioSession> _sessions = <CardioSession>[];
  bool _loading = true;

  static const List<CardioCategory> _categories = <CardioCategory>[
    CardioCategory.indoor,
    CardioCategory.outdoor,
    CardioCategory.bodyweight,
  ];
  static const List<CardioIntensity> _intensities = <CardioIntensity>[
    CardioIntensity.light,
    CardioIntensity.moderate,
    CardioIntensity.high,
  ];

  DateTime get _today {
    final now = widget.today ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _cardio = widget.cardioRepository ?? LocalCardioSessionRepository();
    _weights = widget.weightRepository ?? LocalWeightRepository();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sessions = await _cardio.getSessions();
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _loading = false;
    });
  }

  List<CardioActivity> get _visible => filterCardioActivities(
    activities: WorkoutCatalog.cardioActivities,
    query: _search.text,
    category: _categoryIndex == 0 ? null : _categories[_categoryIndex - 1],
    intensity: _intensityIndex == 0 ? null : _intensities[_intensityIndex - 1],
  );

  bool get _filtersActive =>
      _search.text.trim().isNotEmpty ||
      _categoryIndex != 0 ||
      _intensityIndex != 0;

  void _clearFilters() {
    setState(() {
      _search.clear();
      _categoryIndex = 0;
      _intensityIndex = 0;
    });
  }

  Future<void> _openActivity(CardioActivity activity) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CardioActivityScreen(
          activity: activity,
          cardioRepository: _cardio,
          weightRepository: _weights,
          today: widget.today,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _editSession(CardioSession session) async {
    final activity = WorkoutCatalog.cardioActivities.firstWhere(
      (item) => item.id == session.activityId,
      orElse: () => WorkoutCatalog.cardioActivities.first,
    );
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CardioActivityScreen(
          activity: activity,
          session: session,
          cardioRepository: _cardio,
          weightRepository: _weights,
          today: widget.today,
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _deleteSession(CardioSession session) async {
    await _cardio.deleteSession(session.id);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr(context, 'sessionDeleted'))));
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = workoutIsArabic(context);
    final visible = _visible;
    final week = cardioWeek(_sessions, _today);
    final weekSessions = _sessions
        .where(
          (session) => !session.recordedAt.isBefore(
            _today.subtract(const Duration(days: 6)),
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(title: tr(context, 'cardioTraining')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: <Widget>[
                _searchField(isArabic),
                const SizedBox(height: 14),
                _filterLabel(tr(context, 'category')),
                const SizedBox(height: 8),
                CardioFilterChips(
                  labels: <List<String>>[
                    <String>['الكل', 'All'],
                    <String>['داخلي', 'Indoor'],
                    <String>['خارجي', 'Outdoor'],
                    <String>['وزن الجسم', 'Bodyweight'],
                  ],
                  index: _categoryIndex,
                  onChanged: (index) => setState(() => _categoryIndex = index),
                ),
                const SizedBox(height: 14),
                _filterLabel(tr(context, 'intensity')),
                const SizedBox(height: 8),
                CardioFilterChips(
                  labels: <List<String>>[
                    <String>['الكل', 'All'],
                    <String>['خفيف', 'Low impact'],
                    <String>['متوسط', 'Moderate'],
                    <String>['عالي', 'High intensity'],
                  ],
                  index: _intensityIndex,
                  onChanged: (index) => setState(() => _intensityIndex = index),
                ),
                const SizedBox(height: 16),
                CardioWeekStrip(week: week, today: _today),
                if (weekSessions.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  WorkoutSectionTitle(title: tr(context, 'thisWeek')),
                  const SizedBox(height: 8),
                  for (final session in weekSessions) ...<Widget>[
                    CardioSessionTile(
                      session: session,
                      onEdit: () => _editSession(session),
                      onDelete: () => _deleteSession(session),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: WorkoutSectionTitle(
                        title: tr(context, 'activities'),
                      ),
                    ),
                    Text(
                      cardioCountLabel(context, visible.length),
                      style: TextStyle(
                        color: WorkoutColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (visible.isEmpty)
                  _noResults(isArabic)
                else
                  for (final activity in visible) ...<Widget>[
                    CardioActivityCard(
                      activity: activity,
                      onTap: () => _openActivity(activity),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }

  Widget _searchField(bool isArabic) {
    return Container(
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WorkoutColors.border),
      ),
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        style: TextStyle(color: WorkoutColors.text, fontSize: 13),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          hintText: tr(context, 'searchCardioActivities'),
          hintStyle: TextStyle(color: WorkoutColors.muted, fontSize: 13),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: WorkoutColors.muted,
          ),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: tr(context, 'clearSearch'),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: WorkoutColors.muted,
                  ),
                  onPressed: () => setState(_search.clear),
                ),
        ),
      ),
    );
  }

  Widget _filterLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: WorkoutColors.text,
        fontSize: 13,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _noResults(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WorkoutColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            tr(context, 'noActivityMatchesThisSearchAndTheseFilters'),
            style: TextStyle(
              color: WorkoutColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _filtersActive ? _clearFilters : null,
              child: Text(tr(context, 'clearFilters')),
            ),
          ),
        ],
      ),
    );
  }
}
