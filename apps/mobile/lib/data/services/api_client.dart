import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
  })  : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? _resolveDefaultBaseUrl();

  final http.Client _client;
  final String baseUrl;
  String? authToken;

  static String _resolveDefaultBaseUrl() {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) return defined;
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3001';
    }
    return 'http://127.0.0.1:3001';
  }

  Map<String, String> _headers() => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (authToken != null && authToken!.isNotEmpty)
          HttpHeaders.authorizationHeader: 'Bearer $authToken',
      };

  Future<Map<String, dynamic>> getJson(String path, {Duration timeout = const Duration(seconds: 6)}) async {
    final res = await _client
        .get(Uri.parse('$baseUrl$path'), headers: _headers())
        .timeout(timeout);
    return _decodeResponse(res);
  }

  Future<dynamic> getExternalJson(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 7),
  }) async {
    final res = await _client
        .get(
          url,
          headers: {
            'Accept': 'application/json',
            'User-Agent': 'NitikaraTravelCompanion/1.0',
            ...?headers,
          },
        )
        .timeout(timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, 'External request failed (${res.statusCode})');
    }
    return res.body.isEmpty ? null : jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) async {
    final res = await _client
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    return _decodeResponse(res);
  }

  Future<Map<String, dynamic>> patchJson(String path, Map<String, dynamic> body) async {
    final res = await _client
        .patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeResponse(res);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await _client
        .delete(
          Uri.parse('$baseUrl$path'),
          headers: _headers(),
        )
        .timeout(const Duration(seconds: 10));
    return _decodeResponse(res);
  }

  Map<String, dynamic> _decodeResponse(http.Response res) {
    final body = res.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }
    throw ApiException(
      res.statusCode,
      body['error'] as String? ?? 'Request failed (${res.statusCode})',
    );
  }
}
