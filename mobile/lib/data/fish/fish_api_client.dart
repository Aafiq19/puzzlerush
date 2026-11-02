import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'fish_api_error.dart';
import 'fish_api_parser.dart';
import 'fish_puzzle.dart';

const fishApiUrl =
    'https://marcconrad.com/uob/fish/api.php?out=json&base64=yes';

class FishApiClient {
  FishApiClient({http.Client? httpClient, this.timeout = defaultTimeout})
    : _http = httpClient ?? http.Client();

  static const defaultTimeout = Duration(seconds: 10);

  final http.Client _http;
  final Duration timeout;

  Future<FishPuzzle> fetchPuzzle() async {
    final http.Response response;
    try {
      response = await _http.get(Uri.parse(fishApiUrl)).timeout(timeout);
    } on TimeoutException {
      throw const FishApiError(
        FishApiErrorCode.timeout,
        'Fish API request timed out',
      );
    } on SocketException catch (error) {
      throw FishApiError(FishApiErrorCode.network, error.message);
    } on http.ClientException catch (error) {
      throw FishApiError(FishApiErrorCode.network, error.message);
    }

    if (response.statusCode != 200) {
      throw FishApiError(
        FishApiErrorCode.httpStatus,
        'Fish API returned ${response.statusCode}',
      );
    }
    return parseFishApiBody(response.body);
  }
}
