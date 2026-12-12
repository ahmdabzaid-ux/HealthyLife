import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../models/nutrition_models.dart';
import 'nutrition_ui.dart';

/// The two tabs at the top of the nutrition screen: the log, and the day's plan.
class NutritionMealsTabs extends StatelessWidget {
  const NutritionMealsTabs({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: nutritionPaleBlue,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: <Widget>[
        Expanded(
          child: _NutritionTabButton(
            label: tr(context, 'myMeals'),
            selected: index == 0,
            onTap: () => onChanged(0),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _NutritionTabButton(
            label: tr(context, 'todayPlan'),
            selected: index == 1,
            onTap: () => onChanged(1),
          ),
        ),
      ],
    ),
  );
}

class _NutritionTabButton extends StatelessWidget {
  const _NutritionTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      // The chosen tab is the raised white pill on the pale track.
      color: selected ? appPalette.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      boxShadow: selected
          ? <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ]
          : null,
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: selected ? null : onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? nutritionBlue : nutritionMuted,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    ),
  );
}

/// "What's left today": the calories still available, and one dish that fits
/// them. It sits at the top of the log, above the day navigation.
class NutritionLeftTodayCard extends StatelessWidget {
  const NutritionLeftTodayCard({
    super.key,
    required this.remainingKcal,
    this.suggestionName,
    this.suggestionKcal,
    this.onRefresh,
    this.onOpenSuggestion,
  });

  /// Null when no calorie goal is set, so there is nothing to subtract from.
  final double? remainingKcal;
  final String? suggestionName;
  final double? suggestionKcal;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenSuggestion;

  @override
  Widget build(BuildContext context) {
    final remaining = remainingKcal;
    final name = suggestionName;
    return NutritionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.local_fire_department_rounded,
                color: appPalette.orange,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(context, 'leftToday'),
                  style: TextStyle(
                    color: nutritionText,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: tr(context, 'refresh'),
                onPressed: onRefresh,
                icon: Icon(Icons.refresh_rounded, color: nutritionMuted),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                remaining == null ? '—' : nutritionNumber(remaining),
                style: TextStyle(
                  color: nutritionBlue,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  remaining == null
                      ? tr(context, 'setYourGoal')
                      : tr(context, 'kcalLeft'),
                  style: TextStyle(color: nutritionMuted, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            color: appPalette.tintBlue,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: name == null ? null : onOpenSuggestion,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 10, 10),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: appPalette.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        name == null
                            ? Icons.restaurant_rounded
                            : Icons.restaurant_menu_rounded,
                        color: nutritionBlue,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            tr(context, 'suggestedForYou'),
                            style: TextStyle(
                              color: nutritionMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name ?? tr(context, 'nothingToSuggestYet'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: nutritionText,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (name != null && suggestionKcal != null)
                            Text(
                              nutritionAmount(context, suggestionKcal, 'kcal'),
                              style: TextStyle(
                                color: nutritionMuted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (name != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: nutritionMuted,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The "today's plan" tab: the goal the plan was built for, how much of it is
/// eaten, and every meal with its dishes.
class NutritionTodayPlanView extends StatelessWidget {
  const NutritionTodayPlanView({
    super.key,
    required this.plan,
    required this.emptyMessage,
    this.canGenerate = true,
    this.busy = false,
    this.onGenerate,
    this.onToggleItem,
    this.onMarkMeal,
  });

  final NutritionDayPlan? plan;

  /// Why there is no plan yet, in the user's language.
  final String emptyMessage;
  final bool canGenerate;
  final bool busy;
  final VoidCallback? onGenerate;
  final ValueChanged<NutritionPlanItem>? onToggleItem;
  final ValueChanged<String>? onMarkMeal;

  @override
  Widget build(BuildContext context) {
    final current = plan;
    if (current == null || current.isEmpty) {
      return NutritionCard(
        child: NutritionEmptyState(
          title: tr(context, 'noPlanYet'),
          message: emptyMessage,
          actionLabel: canGenerate ? tr(context, 'generatePlan') : null,
          onAction: canGenerate && !busy ? onGenerate : null,
        ),
      );
    }
    final target = current.targetCaloriesKcal;
    final progress = NutritionValues.safeProgress(
      current.consumedCaloriesKcal,
      target,
    );
    final languageCode = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        NutritionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tr(context, 'todayPlan'),
                          style: TextStyle(
                            color: nutritionText,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          current.coversLessThanGoal
                              ? trArgs(
                                  context,
                                  'planCoversLessThanGoal',
                                  <String>[
                                    nutritionNumber(
                                      current.plannedCaloriesKcal,
                                    ),
                                    nutritionNumber(target),
                                  ],
                                )
                              : trArgs(
                                  context,
                                  'builtOnYourGoal',
                                  <String>[
                                    nutritionAmount(context, target, 'kcal'),
                                  ],
                                ),
                          style: TextStyle(
                            color: nutritionMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: busy ? null : onGenerate,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    label: Text(tr(context, 'regenerate')),
                    style: TextButton.styleFrom(
                      foregroundColor: nutritionBlue,
                      minimumSize: const Size(0, 48),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Container(
                  height: 10,
                  color: appPalette.track,
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: progress,
                    child: Container(color: nutritionBlue),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      trArgs(
                        context,
                        'eatenOfTarget',
                        <String>[
                          nutritionAmount(
                            context,
                            current.consumedCaloriesKcal,
                            'kcal',
                          ),
                          nutritionAmount(context, target, 'kcal'),
                        ],
                      ),
                      style: TextStyle(
                        color: nutritionText,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      color: nutritionBlue,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...current.meals.map(
          (meal) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PlanMealCard(
              meal: meal,
              languageCode: languageCode,
              onToggleItem: onToggleItem,
              onMarkMeal: onMarkMeal,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanMealCard extends StatelessWidget {
  const _PlanMealCard({
    required this.meal,
    required this.languageCode,
    this.onToggleItem,
    this.onMarkMeal,
  });

  final NutritionPlanMeal meal;
  final String languageCode;
  final ValueChanged<NutritionPlanItem>? onToggleItem;
  final ValueChanged<String>? onMarkMeal;

  @override
  Widget build(BuildContext context) {
    if (meal.items.isEmpty) return const SizedBox.shrink();
    return NutritionCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: nutritionPaleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  nutritionMealIcon(meal.mealId),
                  color: nutritionBlue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      nutritionFormatMeal(meal.mealId, context),
                      style: TextStyle(
                        color: nutritionText,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${nutritionAmount(context, meal.totalCalories, 'kcal')} · ${nutritionCountText(context, meal.items.length, nutritionItemsNoun)}',
                      style: TextStyle(color: nutritionMuted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (meal.isEaten)
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 10, 6),
                  decoration: BoxDecoration(
                    color: appPalette.tint(appPalette.green),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: appPalette.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr(context, 'eaten'),
                        style: TextStyle(
                          color: appPalette.green,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                )
              else
                OutlinedButton(
                  onPressed: onMarkMeal == null
                      ? null
                      : () => onMarkMeal!(meal.mealId),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: nutritionBlue,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 0),
                    side: BorderSide(color: nutritionBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(tr(context, 'markEaten')),
                ),
            ],
          ),
          const Divider(height: 14),
          ...meal.items.map(
            (item) => _PlanItemRow(
              item: item,
              name: item.nameFor(languageCode),
              onTap: onToggleItem == null ? null : () => onToggleItem!(item),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanItemRow extends StatelessWidget {
  const _PlanItemRow({required this.item, required this.name, this.onTap});

  final NutritionPlanItem item;
  final String name;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Icon(
              item.isEaten
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: item.isEaten ? appPalette.green : nutritionBorder,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: nutritionText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${item.quantityInGrams.round()} ${nutritionUnit(context, 'g')}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: nutritionMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              nutritionAmount(context, item.caloriesKcal, 'kcal'),
              style: TextStyle(
                color: nutritionText,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
