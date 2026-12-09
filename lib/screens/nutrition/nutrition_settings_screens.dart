part of 'nutrition_support_screens.dart';

class NutritionSettingsScreen extends StatelessWidget {
  const NutritionSettingsScreen({
    super.key,
    required this.repository,
    required this.date,
  });
  final NutritionRepository repository;
  final DateTime date;

  Future<void> _export(BuildContext context) async {
    try {
      final data = await repository.exportNutritionData();
      await Clipboard.setData(ClipboardData(text: data));
      if (context.mounted) {
        _nutritionMessage(
          context,
          tr(context, 'nutritionDataJsonCopiedToClipboard'),
        );
      }
    } catch (error) {
      AppLog.warn(
        'lib/screens/nutrition/nutrition_support_screens.dart',
        error,
      );
      if (context.mounted) {
        _nutritionMessage(
          context,
          tr(context, 'couldNotExportNutritionDataTryAgain'),
        );
      }
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'deleteAllNutritionData')),
        content: Text(
          tr(
            context,
            'thisPermanentlyClearsNutritionRecordsStoredLocallyForThisPrototypeItDoesNotDeleteBackendData',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: appPalette.red),
            child: Text(tr(context, 'deleteAll')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await repository.deleteAllNutritionData();
    if (context.mounted) {
      _nutritionMessage(context, tr(context, 'localNutritionDataDeleted'));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(title: tr(context, 'nutritionSettings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          NutritionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: Icon(Icons.flag_outlined, color: nutritionBlue),
                  title: Text(tr(context, 'calorieMacroGoals')),
                  subtitle: Text(tr(context, 'manageTargetsAndTargetHistory')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionGoalsScreen(
                        repository: repository,
                        date: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.bookmark_outline_rounded,
                    color: nutritionBlue,
                  ),
                  title: Text(tr(context, 'savedMealsRecipes')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionSavedMealsScreen(
                        repository: repository,
                        date: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.calendar_view_week_rounded,
                    color: nutritionBlue,
                  ),
                  title: Text(tr(context, 'weeklySummary')),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => NutritionWeeklySummaryScreen(
                        repository: repository,
                        endDate: date,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.file_download_outlined,
                    color: nutritionBlue,
                  ),
                  title: Text(tr(context, 'exportNutritionData')),
                  subtitle: Text(tr(context, 'copyAJsonExportToTheClipboard')),
                  onTap: () => _export(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NutritionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr(context, 'dataSourceStatus'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    'thisBuildUsesLocalStorageForLogsAndCustomFoodsTheFoodDatabaseApiIsNotConnectedYetNoSampleFoodsAreInserted',
                  ),
                  style: TextStyle(color: nutritionMuted, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _deleteAll(context),
            icon: Icon(Icons.delete_forever_outlined, color: appPalette.red),
            label: Text(
              tr(context, 'deleteAllLocalNutritionData'),
              style: TextStyle(color: appPalette.red),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The photo taken from "صوّر أكلك", shown above the manual entry fields. It is
/// stored with the entry as a reference; the calories are typed by the user.
/// The photo taken from "صوّر أكلك", shown above the manual entry fields. It is
/// stored with the entry as a reference; the calories are typed by the user.
class _NutritionPhotoReference extends StatelessWidget {
  const _NutritionPhotoReference({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => NutritionCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Image.file(
            File(path),
            height: 170,
            cacheWidth:
                (MediaQuery.sizeOf(context).width *
                        MediaQuery.devicePixelRatioOf(context))
                    .round(),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              height: 170,
              color: nutritionPaleBlue,
              child: Icon(Icons.image_rounded, color: nutritionBlue, size: 34),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, color: nutritionMuted, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr(
                    context,
                    'thePhotoIsSavedWithThisEntryAsAReferenceTypeTheNameAndTheCaloriesYourself',
                  ),
                  style: TextStyle(
                    color: nutritionMuted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
