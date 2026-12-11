import 'api/server_cardio_repository.dart';
import 'api/server_nutrition_repository.dart';
import 'api/server_sleep_repository.dart';
import 'api/server_weight_repository.dart';
import 'api/server_water_repository.dart';
import 'cardio_session_repository.dart';
import 'local_cardio_session_repository.dart';
import 'local_sleep_repository.dart';
import 'local_weight_repository.dart';
import 'local_water_repository.dart';
import 'nutrition_repository.dart';
import 'sleep_repository.dart';
import 'water_repository.dart';
import 'weight_repository.dart';

/// The repository each screen builds when none is passed in.
///
/// One place decides which implementation runs, so the screens keep their
/// constructor default and no screen has to know whether the backend is
/// wired. A screen that wants the local store only (a test, for example) still
/// passes its own instance.
WaterRepository createWaterRepository() =>
    ServerWaterRepository(local: LocalWaterRepository());

SleepRepository createSleepRepository() =>
    ServerSleepRepository(local: LocalSleepRepository());

CardioSessionRepository createCardioRepository() =>
    ServerCardioRepository(local: LocalCardioSessionRepository());

WeightRepository createWeightRepository() =>
    ServerWeightRepository(local: LocalWeightRepository());

/// Nutrition: the device for everything, the backend catalogue for the food
/// search.
NutritionRepository createNutritionRepository() =>
    ServerNutritionRepository();
