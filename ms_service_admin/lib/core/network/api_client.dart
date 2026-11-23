import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'api_endpoints.dart';

final dbHealthProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return await ApiClient.instance.checkConnection();
});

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

  /// Verifies connection to Django Backend and MySQL Database.
  /// Automatically probes candidate URLs (ADB reverse, Wi-Fi LAN IP, Emulator)
  /// and dynamically locks onto the working host.
  Future<Map<String, dynamic>> checkConnection() async {
    // 1. Try currently active baseUrl first
    final currentResult = await _probeUrl(ApiEndpoints.baseUrl);
    if (currentResult['connected'] == true) {
      return currentResult;
    }

    // 2. If current failed, probe candidate URLs in priority order
    for (final candidate in ApiEndpoints.candidateUrls) {
      if (candidate == ApiEndpoints.baseUrl) continue;
      debugPrint('[ApiClient] Probing candidate URL: $candidate');
      final result = await _probeUrl(candidate);
      if (result['connected'] == true) {
        ApiEndpoints.setBaseUrl(candidate);
        debugPrint('[ApiClient] Connected to backend! Set active baseUrl: $candidate');
        return result;
      }
    }

    return currentResult;
  }

  Future<Map<String, dynamic>> _probeUrl(String baseUrl) async {
    try {
      final base = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
      final uri = Uri.parse('$base${ApiEndpoints.health}');
      final res = await http.get(uri).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      }
      return {
        'connected': false,
        'database': 'Error (${res.statusCode})',
        'message': res.body,
      };
    } catch (e) {
      debugPrint('[ApiClient] Probe $baseUrl failed: $e');
      return {
        'connected': false,
        'database': 'Disconnected',
        'error': e.toString(),
      };
    }
  }


  /// GET request
  Future<dynamic> get(String endpoint, {Map<String, String>? queryParams}) async {
    try {
      final uri = _uri(endpoint, queryParams);
      debugPrint('[ApiClient] GET $uri');
      final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          return decoded['results'];
        }
        return decoded;
      } else {
        debugPrint('[ApiClient] GET $uri returned ${res.statusCode}: ${res.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[ApiClient] GET $endpoint error: $e');
      return null;
    }
  }

  /// POST request
  Future<dynamic> post(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = _uri(endpoint);
      final jsonBody = jsonEncode(body);
      debugPrint('[ApiClient] POST $uri payload: $jsonBody');
      final res = await http.post(uri, headers: _headers, body: jsonBody).timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      } else {
        debugPrint('[ApiClient] POST $uri returned ${res.statusCode}: ${res.body}');
        try {
          final decoded = jsonDecode(utf8.decode(res.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        } catch (_) {}
        return null;
      }
    } catch (e) {
      debugPrint('[ApiClient] POST $endpoint error: $e');
      return null;
    }
  }

  /// PUT request
  Future<dynamic> put(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = _uri(endpoint);
      final jsonBody = jsonEncode(body);
      debugPrint('[ApiClient] PUT $uri payload: $jsonBody');
      final res = await http.put(uri, headers: _headers, body: jsonBody).timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      } else {
        debugPrint('[ApiClient] PUT $uri returned ${res.statusCode}: ${res.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[ApiClient] PUT $endpoint error: $e');
      return null;
    }
  }

  /// PATCH request
  Future<dynamic> patch(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = _uri(endpoint);
      final jsonBody = jsonEncode(body);
      debugPrint('[ApiClient] PATCH $uri payload: $jsonBody');
      final res = await http.patch(uri, headers: _headers, body: jsonBody).timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(utf8.decode(res.bodyBytes));
      } else {
        debugPrint('[ApiClient] PATCH $uri returned ${res.statusCode}: ${res.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[ApiClient] PATCH $endpoint error: $e');
      return null;
    }
  }

  /// DELETE request
  Future<bool> delete(String endpoint) async {
    try {
      final uri = _uri(endpoint);
      debugPrint('[ApiClient] DELETE $uri');
      final res = await http.delete(uri, headers: _headers).timeout(const Duration(seconds: 8));
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (e) {
      debugPrint('[ApiClient] DELETE $endpoint error: $e');
      return false;
    }
  }
}
