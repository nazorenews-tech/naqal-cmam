import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class AuraApiException implements Exception {
  final int? statusCode;
  final String message;
  AuraApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class AuraApiClient {
  final String baseUrl;
  final http.Client _client;

  AuraApiClient({
    String? baseUrl,
    http.Client? client,
  })  : baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(RegExp(r'/$'), ''),
        _client = client ?? http.Client();

  Map<String, String> get _headers {
    final headers = <String, String>{};
    if (AppConfig.clientApiKey.isNotEmpty) {
      headers['X-Aura-Key'] = AppConfig.clientApiKey;
    }
    return headers;
  }

  Future<Map<String, dynamic>> checkHealth() async {
    try {
      final resp = await _client
          .get(Uri.parse('$baseUrl/api/v1/health'), headers: _headers)
          .timeout(const Duration(seconds: 8));
      return _decodeResponse(resp);
    } on SocketException {
      throw AuraApiException('لا يوجد اتصال بالخادم. تحقق من الإنترنت أو رابط الـ Backend.');
    }
  }

  Future<Map<String, dynamic>> smartEnhance(File imageFile) async {
    return _postMultipart('/api/v1/enhance', imageFile, const {});
  }

  Future<Map<String, dynamic>> conversationalEdit({
    required File imageFile,
    required String instruction,
    required List<String> history,
  }) async {
    return _postMultipart(
      '/api/v1/editor/chat',
      imageFile,
      {
        'instruction': instruction,
        'history_json': jsonEncode(history),
      },
    );
  }

  Future<Map<String, dynamic>> runAiTool({
    required String endpoint,
    required File imageFile,
    required Map<String, String> fields,
  }) async {
    return _postMultipart('/api/v1/tools/$endpoint', imageFile, fields);
  }

  Future<Map<String, dynamic>> askAssistant({
    required File imageFile,
    required String question,
    required Map<String, dynamic> deviceCapabilities,
    required String language,
  }) async {
    return _postMultipart(
      '/api/v1/assistant/advice',
      imageFile,
      {
        'question': question,
        'device_capabilities_json': jsonEncode(deviceCapabilities),
        'language': language,
      },
    );
  }

  Future<Map<String, dynamic>> _postMultipart(
    String path,
    File imageFile,
    Map<String, String> fields,
  ) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
      request.headers.addAll(_headers);
      request.fields.addAll(fields);
      request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      final streamed = await _client.send(request).timeout(const Duration(seconds: 90));
      final resp = await http.Response.fromStream(streamed);
      return _decodeResponse(resp);
    } on SocketException {
      throw AuraApiException('انقطع الاتصال بالإنترنت. يمكنك متابعة التصوير وحفظ الصور محلياً.');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response resp) {
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode >= 400) {
      throw AuraApiException(
        decoded['detail']?.toString() ?? 'Request failed (${resp.statusCode})',
        statusCode: resp.statusCode,
      );
    }
    return decoded;
  }
}
