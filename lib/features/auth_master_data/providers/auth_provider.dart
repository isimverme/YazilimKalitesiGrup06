import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/user_model.dart';
import '../data/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;
  UserModel? user;
  bool busy = false;
  String? error;

  Future<void> signIn(String username, String password) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      user = await _repository.signIn(username, password);
    } on AppException catch (exception) {
      error = exception.message;
    } catch (exception, stack) {
      debugPrint('Yerel giriş hatası (${exception.runtimeType})\n$stack');
      error = 'Giriş yapılamadı. Tekrar deneyin.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void signOut() {
    user = null;
    error = null;
    notifyListeners();
  }
}
