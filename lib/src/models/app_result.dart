import 'video_failure.dart';

export 'video_failure.dart';

class AppResult<T> {
  final T? value;
  final AppFailure? failure;

  const AppResult._({this.value, this.failure});

  const AppResult.success([T? value]) : this._(value: value);

  const AppResult.failure(AppFailure failure) : this._(failure: failure);

  bool get isSuccess => failure == null;

  bool get isFailure => failure != null;

  AppFailure get requireFailure {
    final currentFailure = failure;
    if (currentFailure == null) {
      throw StateError('Result has no failure.');
    }
    return currentFailure;
  }

  T get requireValue {
    final currentValue = value;
    if (currentValue == null) {
      throw StateError(failure?.message ?? 'Result has no value.');
    }
    return currentValue;
  }
}
