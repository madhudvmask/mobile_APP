import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  ApiException(this.message, [this.statusCode, this.code]);

  @override
  String toString() => message;
}

class ApiService {
  /// Set to true in widget tests to skip live HTTP requests cleanly.
  static bool disableNetwork = false;

  /// Override with: flutter run --dart-define=API_URL=http://192.168.1.10:4000/api
  static const String _envUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_envUrl.isNotEmpty) return _envUrl;
    if (kIsWeb) {
      final base = Uri.base;
      if (base.hasAuthority && base.scheme.startsWith('http')) {
        final isLocalDevPort =
            (base.host == 'localhost' || base.host == '127.0.0.1') &&
            base.port != 4100;
        if (!isLocalDevPort) {
          return '${base.origin}/api';
        }
      }
      return 'http://localhost:4100/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4100/api';
    }
    return 'http://localhost:4100/api';
  }

  static String get serverOrigin {
    final url = baseUrl;
    return url.endsWith('/api') ? url.substring(0, url.length - 4) : url;
  }

  /// Resolves relative backend paths like `/uploads/abc.jpg` to a full URL.
  static String resolveImageUrl(String photoUrl) {
    final trimmed = photoUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '$serverOrigin$trimmed';
    }
    return '$serverOrigin/$trimmed';
  }

  static const Duration _timeout = Duration(seconds: 6);

  Future<Map<String, dynamic>> getJson(String path, {String? token}) async {
    if (disableNetwork) throw Exception('Network disabled');
    final res = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers(token))
        .timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    if (disableNetwork) throw Exception('Network disabled');
    final res = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    if (disableNetwork) throw Exception('Network disabled');
    final res = await http
        .patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers(token),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    if (disableNetwork) throw Exception('Network disabled');
    final res = await http
        .delete(
          Uri.parse('$baseUrl$path'),
          headers: _headers(token),
          body: body != null ? jsonEncode(body) : null,
        )
        .timeout(_timeout);
    return _decode(res);
  }

  Future<String> uploadImage({
    required Uint8List bytes,
    required String filename,
    required String prefix,
    required String token,
  }) async {
    final ext = filename.split('.').last.toLowerCase();
    final mime = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
    final res = await postJson(
      '/upload',
      {'dataUrl': dataUrl, 'prefix': prefix},
      token: token,
    );
    return (res['url'] ?? '').toString();
  }

  Map<String, String> _headers(String? token) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Map<String, dynamic> _decode(http.Response res) {
    final Map<String, dynamic> data = res.body.isNotEmpty
        ? (jsonDecode(res.body) as Map<String, dynamic>)
        : <String, dynamic>{};
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    throw ApiException(
      (data['error'] as String?) ?? 'Request failed (${res.statusCode})',
      res.statusCode,
      data['code'] as String?,
    );
  }
}
