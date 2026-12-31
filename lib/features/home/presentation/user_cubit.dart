import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../data/user_repository.dart';

class UserCubit extends Cubit<LoadState<User>> {
  UserCubit(this._repository) : super(const LoadState());

  final UserRepository _repository;

  Future<void> load() async {
    emit(state.startLoading());
    try {
      final user = await _repository.me();
      if (!isClosed) emit(state.succeed(user));
    } on SyzygyError catch (error) {
      if (!isClosed) emit(state.fail(error));
    }
  }
}
