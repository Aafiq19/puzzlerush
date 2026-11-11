enum BackendApiErrorCode {
  unauthorized,
  conflict,
  rejected,
  network,
  httpStatus,
  invalidJson,
}

class BackendApiError implements Exception {
  const BackendApiError(this.code, this.message, {this.statusCode});

  final BackendApiErrorCode code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'BackendApiError($code): $message';
}
