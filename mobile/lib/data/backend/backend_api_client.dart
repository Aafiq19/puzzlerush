import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config.dart';
import '../../domain/game_mode.dart';
import '../../domain/game_result.dart';
import '../../domain/leaderboard_entry.dart';
import '../stats_repository.dart';
import 'auth_session.dart';
import 'backend_api_error.dart';

class BackendApiClient {
  BackendApiClient({
    http.Client? httpClient,
    this.baseUrl = backendBaseUrl,
    this.timeout = const Duration(seconds: 10),
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final String baseUrl;
  final Duration timeout;

  Future<AuthSession> register(String username, String password) {
    return _auth('/auth/register', username, password, created: true);
  }

  Future<AuthSession> login(String username, String password) {
    return _auth('/auth/login', username, password, created: false);
  }

  Future<AuthSession> me({required String token}) async {
    final response = await _send(
      () => _http.get(_uri('/me'), headers: {'Authorization': 'Bearer $token'}),
    );
    _throwIfFailed(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Profile response is not a JSON object',
      );
    }
    final name = decoded['username'] as String?;
    if (name == null || name.isEmpty) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Profile response missing username',
      );
    }
    return AuthSession(token: token, username: name);
  }

  Future<void> submitResult(GameResult result, {required String token}) async {
    final response = await _send(
      () => _http.post(
        _uri('/results'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'client_run_id': result.id,
          'mode': modeToApi(result.mode),
          'score': result.score,
          'correct': result.correct,
          'attempted': result.attempted,
          'best_combo': result.bestCombo,
          'rescue_used': result.rescueUsed,
        }),
      ),
    );
    _throwIfFailed(response);
  }

  Future<List<LeaderboardEntry>> leaderboard(GameModeId mode) async {
    final response = await _send(
      () => _http.get(_uri('/leaderboard', {'mode': modeToApi(mode)})),
    );
    _throwIfFailed(response);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Leaderboard is not a JSON object',
      );
    }
    final entries = decoded['entries'];
    if (entries is! List) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Leaderboard entries missing',
      );
    }
    return [
      for (final item in entries)
        if (item is Map<String, dynamic>)
          LeaderboardEntry(
            rank: item['rank'] as int,
            username: item['username'] as String,
            score: item['score'] as int,
            correct: item['correct'] as int,
            rescueUsed: item['rescue_used'] as bool? ?? false,
          ),
    ];
  }

  Future<AuthSession> _auth(
    String path,
    String username,
    String password, {
    required bool created,
  }) async {
    final response = await _send(
      () => _http.post(
        _uri(path),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ),
    );
    _throwIfFailed(response, created: created);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Auth response is not a JSON object',
      );
    }
    final token = decoded['access_token'] as String?;
    final name = decoded['username'] as String? ?? username;
    if (token == null || token.isEmpty) {
      throw const BackendApiError(
        BackendApiErrorCode.invalidJson,
        'Auth response missing access_token',
      );
    }
    return AuthSession(token: token, username: name);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const BackendApiError(
        BackendApiErrorCode.network,
        'Request timed out',
      );
    } on SocketException catch (error) {
      throw BackendApiError(BackendApiErrorCode.network, error.message);
    } on http.ClientException catch (error) {
      throw BackendApiError(BackendApiErrorCode.network, error.message);
    }
  }

  void _throwIfFailed(http.Response response, {bool created = false}) {
    if (response.statusCode == 200 || (created && response.statusCode == 201)) {
      return;
    }
    final code = switch (response.statusCode) {
      401 => BackendApiErrorCode.unauthorized,
      409 => BackendApiErrorCode.conflict,
      422 => BackendApiErrorCode.rejected,
      _ => BackendApiErrorCode.httpStatus,
    };
    throw BackendApiError(
      code,
      'Backend returned ${response.statusCode}',
      statusCode: response.statusCode,
    );
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }
}
