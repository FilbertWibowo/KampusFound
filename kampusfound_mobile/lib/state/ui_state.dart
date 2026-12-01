sealed class UiState<T> {
  const UiState();
}

class UiIdle<T> extends UiState<T> {
  const UiIdle();
}

class UiLoading<T> extends UiState<T> {
  final String? message;
  final T? previous;
  const UiLoading([this.message, this.previous]);
}

class UiSuccess<T> extends UiState<T> {
  final T data;
  final bool fromCache;
  final DateTime? savedAt;
  final String? notice;

  const UiSuccess(
    this.data, {
    bool isFromCache = false,
    bool? fromCache,
    this.savedAt,
    this.notice,
  }) : fromCache = fromCache ?? isFromCache;

  bool get isFromCache => fromCache;
}

class UiFailure<T> extends UiState<T> {
  final String message;
  final String? code;
  final T? previous;
  const UiFailure(this.message, {this.code, this.previous});
}
