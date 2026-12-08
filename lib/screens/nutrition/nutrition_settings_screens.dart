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
          nutritionTextFor(
            context,
            'Nutrition data JSON copied to clipboard.',
            'تم نسخ بيانات التغذية بصيغة JSON.',
          ),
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
          nutritionTextFor(
            context,
            'Could not export Nutrition data. Try again.',
            'تعذر تصدير بيانات التغذية. حاول مرة أخرى.',
          ),
        );
      }
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          nutritionTextFor(
            context,
            'Delete all Nutrition data?',
            'حذف كل بيانات التغذية؟',
          ),
        ),
        content: Text(
          nutritionTextFor(
            context,
            'This permanently clears Nutrition records stored locally for this prototype. It does not delete backend data.',
            'سيحذف هذا سجلات التغذية المحفوظة محليًا في النموذج التجريبي. لن يحذف بيانات الخادم.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(nutritionTextFor(context, 'Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: appPalette.red),
            child: Text(nutritionTextFor(context, 'Delete all', 'حذف الكل')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await repository.deleteAllNutritionData();
    if (context.mounted) {
      _nutritionMessage(
        context,
        nutritionTextFor(
          context,
          'Local Nutrition data deleted.',
          'تم حذف بيانات التغذية المحلية.',
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(
        title: nutritionTextFor(
          context,
          'Nutrition Settings',
          'إعدادات التغذية',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          NutritionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: Icon(Icons.flag_outlined, color: nutritionBlue),
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Calorie & Macro Goals',
                      'أهداف السعرات والماكروز',
                    ),
                  ),
                  subtitle: Text(
                    nutritionTextFor(
                      context,
                      'Manage targets and target history',
                      'إدارة الأهداف وتاريخها',
                    ),
                  ),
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
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Saved Meals & Recipes',
                      'الوجبات والوصفات المحفوظة',
                    ),
                  ),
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
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Weekly Summary',
                      'الملخص الأسبوعي',
                    ),
                  ),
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
                  title: Text(
                    nutritionTextFor(
                      context,
                      'Export Nutrition Data',
                      'تصدير بيانات التغذية',
                    ),
                  ),
                  subtitle: Text(
                    nutritionTextFor(
                      context,
                      'Copy a JSON export to the clipboard',
                      'نسخ ملف JSON إلى الحافظة',
                    ),
                  ),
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
                  nutritionTextFor(
                    context,
                    'Data Source Status',
                    'حالة مصدر البيانات',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  nutritionTextFor(
                    context,
                    'This build uses local storage for logs and custom foods. The food database/API is not connected yet; no sample foods are inserted.',
                    'هذا الإصدار يحفظ السجلات والأطعمة المخصصة محليًا. قاعدة بيانات الأطعمة وواجهة API غير متصلتين بعد، ولا تتم إضافة أطعمة تجريبية.',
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
              nutritionTextFor(
                context,
                'Delete All Local Nutrition Data',
                'حذف كل بيانات التغذية المحلية',
              ),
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
                  nutritionTextFor(
                    context,
                    'The photo is saved with this entry as a reference. Type the name and the calories yourself.',
                    'تُحفظ الصورة مع الوجبة كمرجع. اكتب اسم الطعام والسعرات بنفسك.',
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
