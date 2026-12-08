part of 'home_screen.dart';

class ActivityDetailsScreen extends StatelessWidget {
  const ActivityDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: appPalette.background,
      appBar: AppPageHeader(title: _homeText(context, 'activityDetails')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _StepsProgressCard(
                snapshot: StepsSnapshot(state: StepsCardState.noData),
                onTap: null,
                showAction: false,
              ),
              const SizedBox(height: 18),
              Text(
                _homeText(context, 'activityBreakdown'),
                style: TextStyle(
                  color: appPalette.text,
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
                      color: appPalette.waterBlue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActivityStatCard(
                      icon: Icons.timer_outlined,
                      label: _homeText(context, 'activeTime'),
                      value: _homeText(context, 'activeTimeValue'),
                      color: appPalette.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _ActivityStatCard(
                icon: Icons.local_fire_department_rounded,
                label: _homeText(context, 'activeCalories'),
                value: _homeText(context, 'activeCaloriesValue'),
                color: appPalette.orange,
                horizontal: true,
              ),
              const SizedBox(height: 14),
              Text(
                _homeText(context, 'sampleDataNotice'),
                style: TextStyle(
                  color: appPalette.muted,
                  fontSize: 13,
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
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: appPalette.border),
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
        color: color.withAlpha(31),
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
          style: TextStyle(
            color: appPalette.muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: appPalette.text,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

String _homeText(BuildContext context, String key) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final pair = _homeStrings[key];
  if (pair == null) return key;
  return pair[isArabic ? 1 : 0];
}

const Map<String, List<String>> _homeStrings = {
  'greetingSubtitle': ["Let's make today healthier.", 'لنجعل اليوم أكثر صحة.'],
  'notifications': ['Notifications', 'الإشعارات'],
  'healthSummary': ["Today's Health Summary", 'ملخص صحتك اليوم'],
  'stepsProgress': ['Steps Progress', 'تقدم الخطوات'],
  'viewActivity': ['View Activity', 'عرض النشاط'],
  'stepGoal': ['of 10,000 steps', 'من 10,000 خطوة'],
  'stepsNoValue': ['—', '—'],
  'stepsToday': ['Today so far', 'اليوم حتى الآن'],
  'stepsNoData': [
    'No step data yet. Walk a little, then open the app again.',
    'لا توجد بيانات خطوات بعد. امشِ قليلًا ثم افتح التطبيق مرة أخرى.',
  ],
  'stepsDenied': [
    'Steps need permission from the phone health app.',
    'الخطوات تحتاج صلاحية صحة الجهاز.',
  ],
  'stepsOpenSettings': ['Open Settings', 'افتح الإعدادات'],
  'stepsUnsupported': [
    'Step counting is not supported on this device.',
    'هذا الجهاز لا يدعم قراءة الخطوات.',
  ],
  'nutrition': ['Nutrition', 'التغذية'],
  'sleep': ['Sleep', 'النوم'],
  'water': ['Water', 'المياه'],
  'aiTitle': ['AI Exercise Assistant', 'المساعد الذكي للتمارين'],
  'aiDescription': [
    'Analyze your exercise and get personalized feedback.',
    'حلل تمارينك واحصل على ملاحظات مخصصة.',
  ],
  'startAnalysis': ['Start Analysis', 'ابدأ التحليل'],
  'aiLater': [
    'The exercise assistant needs the account server. It will work here once the server is connected.',
    'المساعد الذكي للتمارين يحتاج إلى الخادم. سيعمل هنا عند اتصال الخادم.',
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
    'بيانات الخطوات والنشاط غير متصلة حتى الآن. ستُملأ هذه الأرقام عند اتصال مصدر للخطوات.',
  ],
};
