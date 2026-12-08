part of 'analytics_screen.dart';

/// Where the Analytics page asks its caller to go when a link is tapped.
///
/// The page returns this instead of navigating itself, so the tab switch and the
/// Water page happen where the tabs actually live.
class ProgressDestination {
  const ProgressDestination.tab(int index)
    : tabIndex = index,
      openWater = false,
      openWeight = false;

  const ProgressDestination.water()
    : tabIndex = null,
      openWater = true,
      openWeight = false;

  const ProgressDestination.weight()
    : tabIndex = null,
      openWater = false,
      openWeight = true;

  final int? tabIndex;
  final bool openWater;
  final bool openWeight;
}

enum _Period { week, month, threeMonths, custom }

/// The Analytics page: workouts, nutrition, water and sleep stacked on one
/// scrollable page, all read from the same records the four modules save.
///
/// Nothing is estimated. A section without records shows an explicit empty
/// state with the action that fills it, and every change is compared with the
/// period right before the selected one.
