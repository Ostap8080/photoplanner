import 'package:file_selector/file_selector.dart';

import '../../core/request_state.dart';
import 'avatar_repository.dart';

class AvatarState extends RequestState {
  AvatarState(this.repository);
  final AvatarRepository repository;

  Future<String?> selectAndUpload(String uid) async {//✨✨✨
    String? url;
    await run(() async {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'Зображення',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
          ),
        ],
      );
      if (file != null) url = await repository.upload(file, uid);
    });
    return url;
  }
}
