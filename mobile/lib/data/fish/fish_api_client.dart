import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config.dart';
import 'fish_api_error.dart';
import 'fish_api_parser.dart';
import 'fish_puzzle.dart';

/// Loads a rescue puzzle from our API. The university host is not called here.
class FishApiClient {
  FishApiClient({
    http.Client? httpClient,
    this.timeout = defaultTimeout,
    String? baseUrl,
  }) : _http = httpClient ?? http.Client(),
       baseUrl = baseUrl ?? backendBaseUrl;

  static const defaultTimeout = Duration(seconds: 10);

  final http.Client _http;
  final Duration timeout;
  final String baseUrl;

  Future<FishPuzzle> fetchPuzzle() async {
    final http.Response response;
    try {
      response = await _http
          .get(Uri.parse('$baseUrl/rescue/puzzle'))
          .timeout(timeout);
    } on TimeoutException {
      throw const FishApiError(
        FishApiErrorCode.timeout,
        'Rescue puzzle request timed out',
      );
    } on SocketException catch (error) {
      throw FishApiError(FishApiErrorCode.network, error.message);
    } on http.ClientException catch (error) {
      throw FishApiError(FishApiErrorCode.network, error.message);
    }

    if (response.statusCode != 200) {
      throw FishApiError(
        FishApiErrorCode.httpStatus,
        'Rescue puzzle returned ${response.statusCode}',
      );
    }
    return parseFishApiBody(response.body);
  }
}
