import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:syzygy_foundation_flutter/syzygy_foundation_flutter.dart';

import '../data/activity_repository.dart';

typedef ActivityState = LoadState<SyzygyPage<ActivityItem>>;

class ActivityCubit extends Cubit<ActivityState> {
  ActivityCubit(this._repository) : super(const LoadState());

  final ActivityRepository _repository;

  /// The page asked for last, so that [retry] repeats it.
  int _wanted = 1;

  /// Counts the loads: only the newest one may change the state.
  int _load = 0;

  /// A refresh failed and the items from before it are still shown.
  bool get refreshFailed =>
      _wanted == 1 && state.error != null && state.value != null;

  /// Loads the first page again. The old items stay until it arrives.
  Future<void> refresh() => _loadPage(1);

  Future<void> loadNext() async {
    if (state.isLoading) return;
    await _loadPage((state.value?.pageNumber ?? 0) + 1);
  }

  Future<void> retry() => _loadPage(_wanted);

  Future<void> _loadPage(int number) async {
    final load = ++_load;
    _wanted = number;
    emit(state.startLoading());
    try {
      final page = await _repository.page(number);
      if (!isClosed && load == _load) emit(appendPage(state, page));
    } on SyzygyError catch (error) {
      if (!isClosed && load == _load) emit(state.fail(error));
    }
  }
}
