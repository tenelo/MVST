import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:mvst/config/config.dart';
import 'package:mvst/services/token_storage.dart';

/// Client HTTP qui ajoute le token dans l'en-tête Authorization.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// Timeout par défaut si aucun n'est fourni.
  static const Duration _timeoutParDefaut = Duration(seconds: 15);

  /// Instance partagée.
  static final ApiClient instance = ApiClient();

  final http.Client _client;

  Uri _uri(String path) {
    final chemin = path.startsWith('/') ? path.substring(1) : path;
    return Uri.parse('$kBaseUrl/$chemin');
  }

  Future<Map<String, String>> _headers() async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = await TokenStorage.getToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Lève une TimeoutException en cas de dépassement.
  Future<http.Response> get(String path, {Duration? timeout}) async {
    return _client
        .get(_uri(path), headers: await _headers())
        .timeout(timeout ?? _timeoutParDefaut);
  }

  Future<http.Response> post(
    String path, {
    Object? body,
    Duration? timeout,
  }) async {
    return _client
        .post(
          _uri(path),
          headers: await _headers(),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(timeout ?? _timeoutParDefaut);
  }

  void close() => _client.close();
}
