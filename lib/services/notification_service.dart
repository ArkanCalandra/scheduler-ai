// Notifikasi lokal hanya tersedia di Android/iOS/desktop.
// Di web dipakai stub supaya build Flutter Web tetap bisa jalan.
export 'notification_service_web.dart' if (dart.library.io) 'notification_service_io.dart';
