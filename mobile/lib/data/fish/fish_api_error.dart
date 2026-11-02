enum FishApiErrorCode {
  httpStatus,
  timeout,
  network,
  invalidJson,
  missingFields,
  invalidCounts,
  invalidImage,
}

class FishApiError implements Exception {
  const FishApiError(this.code, this.message);

  final FishApiErrorCode code;
  final String message;

  @override
  String toString() => 'FishApiError($code): $message';
}
