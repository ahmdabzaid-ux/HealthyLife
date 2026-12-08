part of 'home_screen.dart';

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.isArabic});

  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appPalette.tintBlue,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: AppLocale.toggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Text(
            isArabic ? 'ع | EN' : 'EN | ع',
            style: TextStyle(
              color: appPalette.accent,
              fontSize: 13,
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
    required this.snapshot,
    this.onTap,
    this.onOpenSettings,
    this.showAction = true,
  });

  final StepsSnapshot snapshot;
  final VoidCallback? onTap;
  final VoidCallback? onOpenSettings;
  final bool showAction;

  String _number(BuildContext context, int value) {
    final String digits = value.toString();
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  String _goalLine(BuildContext context, int goal) {
    final String number = _number(context, goal);
    return Localizations.localeOf(context).languageCode == 'ar'
        ? 'من $number خطوة'
        : 'of $number steps';
  }

  String _statusText(BuildContext context) {
    switch (snapshot.state) {
      case StepsCardState.data:
        return _homeText(context, 'stepsToday');
      case StepsCardState.denied:
        return _homeText(context, 'stepsDenied');
      case StepsCardState.unsupported:
        return _homeText(context, 'stepsUnsupported');
      case StepsCardState.noData:
      case StepsCardState.loading:
        return _homeText(context, 'stepsNoData');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool denied = snapshot.state == StepsCardState.denied;
    final String value = snapshot.state == StepsCardState.data
        ? _number(context, snapshot.steps)
        : _homeText(context, 'stepsNoValue');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [appPalette.waterBlue, appPalette.primary],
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
                  Icon(
                    Icons.directions_walk_rounded,
                    color: appPalette.onPrimary,
                    size: 27,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _homeText(context, 'stepsProgress'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: appPalette.onPrimary,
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
                              style: TextStyle(
                                color: appPalette.onPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 17,
                              color: appPalette.onPrimary,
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
                            value: snapshot.progress,
                            strokeWidth: 9,
                            backgroundColor: const Color(0x667DB6FF),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              appPalette.surface,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.directions_walk_rounded,
                              size: 28,
                              color: appPalette.onPrimary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              value,
                              style: TextStyle(
                                color: appPalette.onPrimary,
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
                            value,
                            style: TextStyle(
                              color: appPalette.onPrimary,
                              fontSize: 31,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _goalLine(context, snapshot.goal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: appPalette.onPrimary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Container(height: 1, color: const Color(0x55FFFFFF)),
                        const SizedBox(height: 8),
                        Text(
                          _statusText(context),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: appPalette.onPrimary,
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                        if (denied && onOpenSettings != null) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: onOpenSettings,
                              style: TextButton.styleFrom(
                                foregroundColor: appPalette.onPrimary,
                                backgroundColor: const Color(0x2EFFFFFF),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                minimumSize: const Size(0, 40),
                              ),
                              child: Text(
                                _homeText(context, 'stepsOpenSettings'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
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
    required this.loading,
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
  final bool loading;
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
    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: appPalette.border),
            boxShadow: [
              BoxShadow(
                color: appPalette.shadow,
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
                      style: TextStyle(
                        color: appPalette.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: appPalette.chevron,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: data.loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        data.value,
                        style: TextStyle(
                          color: appPalette.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                data.loading ? '' : data.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: appPalette.muted,
                  fontSize: 13,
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
                          backgroundColor: appPalette.track,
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
