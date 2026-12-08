part of 'goals_reports_screen.dart';

/// The weekly workout target the user picks.
class _WeeklyTargetSheet extends StatefulWidget {
  const _WeeklyTargetSheet({required this.initial, required this.isArabic});

  final int initial;
  final bool isArabic;

  @override
  State<_WeeklyTargetSheet> createState() => _WeeklyTargetSheetState();
}

class _WeeklyTargetSheetState extends State<_WeeklyTargetSheet> {
  late int _value = widget.initial;

  String _text(String en, String ar) => widget.isArabic ? ar : en;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 20),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _text('Weekly workout target', 'هدف التمارين الأسبوعي'),
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _text(
                'How many sessions you want to finish each week.',
                'كم جلسة تريد إكمالها كل أسبوع.',
              ),
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                _stepButton(Icons.remove_rounded, () {
                  if (_value > WorkoutGoalRepository.minWeeklyTarget) {
                    setState(() => _value -= 1);
                  }
                }),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Text(
                        '$_value',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        progressSessionsLabel(
                          _value,
                          isArabic: widget.isArabic,
                        ),
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _stepButton(Icons.add_rounded, () {
                  if (_value < WorkoutGoalRepository.maxWeeklyTarget) {
                    setState(() => _value += 1);
                  }
                }),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_value),
                child: Text(_text('Save target', 'احفظ الهدف')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: _softFill,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Icon(icon, size: 22, color: AppColors.text),
        ),
      ),
    );
  }
}
