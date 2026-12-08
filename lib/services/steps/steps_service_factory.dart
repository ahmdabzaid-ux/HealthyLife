// Picks the steps service for the platform the app is built for.
//
// HealthKit and Health Connect only exist on a phone, and the plugin behind
// them cannot compile for the web, so the web build gets a service that
// reports the device as unsupported.
export 'steps_service_stub.dart'
    if (dart.library.io) 'steps_service_health.dart';
