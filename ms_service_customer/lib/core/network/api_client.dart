import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_endpoints.dart';

class ApiClient {
  static final ApiClient instance = ApiClient._();
  ApiClient._();

  final Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  void setAuthToken(String token) {
    _headers['Authorization'] = 'Bearer $token';
  }

  void clearAuthToken() {
    _headers.remove('Authorization');
  }

  Uri _uri(String endpoint, [Map<String, String>? queryParams]) {
    final base = ApiEndpoints.baseUrl.endsWith('/')
        ? ApiEndpoints.baseUrl.substring(0, ApiEndpoints.baseUrl.length - 1)
        : ApiEndpoints.baseUrl;
    final cleanEndpoint = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    var url = '$base$cleanEndpoint';
    if (!url.endsWith('/') && !url.contains('?')) {
      url = '$url/';
    }
    final uri = Uri.parse(url);
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? queryParams}) async {
    try {
      final res = await http.get(_uri(endpoint, queryParams), headers: _headers).timeout(const Duration(seconds: 8));
      return _handleResponse(res);
    } catch (e) {
      debugPrint('[ApiClient] GET $endpoint failed: $e');
      return null;
    }
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> body) async {
    try {
      final res = await http.post(
        _uri(endpoint),
        headers: _headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 10));
      return _handleResponse(res);
    } catch (e) {
      debugPrint('[ApiClient] POST $endpoint failed: $e');
      return null;
    }
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return true;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return {'error': 'Server returned code ${response.statusCode}'};
    }
  }
}
