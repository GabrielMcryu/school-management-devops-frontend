import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/student.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class StudentService {
  StudentService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String get _baseUrl {
    final url = dotenv.maybeGet('API_BASE_URL');
    if (url == null || url.isEmpty) {
      throw ApiException(
        'API_BASE_URL is not set. Add it to your .env file.',
      );
    }
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  static const _jsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  Future<List<Student>> list() async {
    final uri = _uri('/students/');
    _log('GET', uri);
    final res = await _client.get(uri, headers: _jsonHeaders);
    _log('GET', uri, res);
    _ensureOk(res);
    final body = jsonDecode(res.body);
    final items = body is List ? body : (body['results'] as List? ?? const []);
    return items
        .cast<Map<String, dynamic>>()
        .map(Student.fromJson)
        .toList(growable: false);
  }

  Future<Student> get(int id) async {
    final uri = _uri('/students/$id/');
    _log('GET', uri);
    final res = await _client.get(uri, headers: _jsonHeaders);
    _log('GET', uri, res);
    _ensureOk(res);
    return Student.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Student> create(Student student) async {
    final uri = _uri('/students/');
    final body = jsonEncode(student.toJson());
    _log('POST', uri, null, body);
    final res = await _client.post(uri, headers: _jsonHeaders, body: body);
    _log('POST', uri, res);
    _ensureOk(res);
    return Student.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Student> update(int id, Student student) async {
    final uri = _uri('/students/$id/');
    final body = jsonEncode(student.toJson());
    _log('PUT', uri, null, body);
    final res = await _client.put(uri, headers: _jsonHeaders, body: body);
    _log('PUT', uri, res);
    _ensureOk(res);
    return Student.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> delete(int id) async {
    final uri = _uri('/students/$id/');
    _log('DELETE', uri);
    final res = await _client.delete(uri, headers: _jsonHeaders);
    _log('DELETE', uri, res);
    _ensureOk(res);
  }

  void _log(String method, Uri uri, [http.Response? res, String? body]) {
    if (res == null) {
      developer.log('→ $method $uri${body == null ? '' : '  body=$body'}',
          name: 'StudentService');
    } else {
      developer.log('← $method $uri  ${res.statusCode}  ${res.body}',
          name: 'StudentService');
    }
  }

  void _ensureOk(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    String message = 'Request failed (${res.statusCode})';
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        message = decoded.entries
            .map((e) => '${e.key}: ${e.value is List ? (e.value as List).join(', ') : e.value}')
            .join('\n');
      } else {
        message = res.body;
      }
    } catch (_) {
      if (res.body.isNotEmpty) message = res.body;
    }
    throw ApiException(message, statusCode: res.statusCode);
  }
}
