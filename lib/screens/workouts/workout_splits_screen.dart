import 'package:flutter/material.dart';

import '../../models/workout_models.dart';
import '../../services/workout_catalog.dart';
import '../../services/workout_plan_selection_repository.dart';
import 'workout_split_preview_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

class WorkoutSplitsScreen extends StatefulWidget {
  const WorkoutSplitsScreen({super.key});

  @override
  State<WorkoutSplitsScreen> createState() => _WorkoutSplitsScreenState();
}

class _WorkoutSplitsScreenState extends State<WorkoutSplitsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final WorkoutPlanSelectionRepository _selectionRepository =
      WorkoutPlanSelectionRepository();
  String _query = '';
  String? _selectedSplitId;

  @override
  void initState() {
    super.initState();
    _loadSelection();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Marks the plan the user picked, so the list shows which one is active.
  Future<void> _loadSelection() async {
    try {
      final String? selected = await _selectionRepository.getSelectedSplitId();
      if (!mounted) return;
      setState(() => _selectedSplitId = selected);
    } catch (error) {
      AppLog.warn('lib/screens/workouts/workout_splits_screen.dart', error);
      // A missing selection just means no plan is marked.
    }
  }

  Future<void> _openSplit(WorkoutSplit split) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSplitPreviewScreen(split: split),
      ),
    );
    if (mounted) await _loadSelection();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = workoutIsArabic(context);
    final query = _query.trim().toLowerCase();
    final splits = WorkoutCatalog.splits.where((split) {
      if (query.isEmpty) return true;
      return split.titleEn.toLowerCase().contains(query) ||
          split.titleAr.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(
          context,
          'Strength Training Plans',
          'خطط تمارين الحديد',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: workoutText(
                context,
                'Search workout splits...',
                'ابحث عن تقسيمة...',
              ),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: workoutText(
                        context,
                        'Clear search',
                        'مسح البحث',
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: appPalette.onPrimary,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: WorkoutColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: WorkoutColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: WorkoutColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 15),
          if (splits.isEmpty)
            WorkoutGlassCard(
              child: Text(
                isArabic
                    ? 'لا توجد نتائج مطابقة.'
                    : 'No matching splits found.',
                style: TextStyle(color: WorkoutColors.muted),
              ),
            )
          else
            ...splits.map(
              (split) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: WorkoutSplitCard(
                  split: split,
                  isSelected: split.id == _selectedSplitId,
                  onTap: () => _openSplit(split),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
