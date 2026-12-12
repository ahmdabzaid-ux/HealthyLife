import 'api/server_water_repository.dart';
import 'local_water_repository.dart';
import 'water_repository.dart';

/// The repository each screen builds when none is passed in.
///
/// One place decides which implementation runs, so the screens keep their
/// constructor default and no screen has to know whether the backend is
/// wired. A screen that wants the local store only (a test, for example) still
/// passes its own instance.
WaterRepository createWaterRepository() =>
    ServerWaterRepository(local: LocalWaterRepository());
