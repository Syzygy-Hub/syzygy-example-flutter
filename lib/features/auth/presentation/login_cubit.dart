import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._repository)
    : super(
        _repository.isConfigured
            ? const LoginIdle()
            : LoginFailure(
                const AuthFailure(AuthFailureReason.notConfigured).message,
              ),
      );

  final AuthRepository _repository;

  Future<void> login({required String email, required String password}) async {
    if (state is LoginLoading) return;
    emit(const LoginLoading());
    LoginState result = const LoginIdle();
    try {
      await _repository.login(email: email.trim(), password: password);
    } on AuthFailure catch (e) {
      result = LoginFailure(e.message);
    }
    // The screen may already be gone after a successful login.
    if (!isClosed) emit(result);
  }
}
