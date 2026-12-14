import 'package:flutter/foundation.dart';

import 'auth.dart';

// ✨✨✨
class RequestState extends ChangeNotifier {
  bool busy = false;
  String? message;
  bool success = false;
  bool _disposed = false;

  Future<bool> run(Future<void> Function() action, {String? feedback}) async {
    if (busy || _disposed) return false;
    busy = true;
    message = null;
    success = false;
    notifyListeners();
    try {
      await action();
      success = true;
      message = feedback;
      return true;
    } catch (error) {
      message = authError(error);
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
