// Background service hanya untuk Android/iOS.
// Di web dipakai stub supaya build Flutter Web tetap bisa jalan.
export 'background_service_web.dart' if (dart.library.io) 'background_service_io.dart';
