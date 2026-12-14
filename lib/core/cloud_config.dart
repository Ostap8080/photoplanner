import '../firebase_options.dart';

abstract final class CloudConfig {
  static final projectId = DefaultFirebaseOptions.currentPlatform.projectId;
  static final bucket = DefaultFirebaseOptions.currentPlatform.storageBucket!;

  static bool isAvatarUrl(Uri? uri) =>
      uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}
