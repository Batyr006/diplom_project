import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../config/app_secrets.dart';
import '../auth/auth_session_store.dart';

// Сервис для связи с бэкендом. Отправляет HTTP-запросы (GET, POST, DELETE).
// Главный класс для общения с бэкендом (FastAPI). Выполняет HTTP-запросы и обрабатывает ошибки.
class BackendApiService {
  const BackendApiService();

  static const Duration _defaultRequestTimeout = Duration(seconds: 20);
  static const String _androidDeviceHint =
      'For a real Android phone, make sure the phone and PC are on the same '
      'Wi-Fi network, verify http://<PC_IP>:8000/health opens in the phone '
      'browser, or use adb reverse tcp:8000 tcp:8000 and '
      '--dart-define=BACKEND_BASE_URL=http://127.0.0.1:8000.';

  // Генерирует полный URL-адрес для запроса к бэкенду
  Uri buildUri(String path) {
    return Uri.parse(
      '${AppSecrets.backendBaseUrl}${AppSecrets.backendApiPrefix}$path',
    );
  }

  // Отправляет POST-запрос с JSON данными (используется для создания или отправки данных)
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> payload, {
    bool includeAuth = true,
    bool allowEmptyResponse = false,
    Duration? requestTimeout,
  }) async {
    final response = await _runRequest(
      () async => http.post(
        buildUri(path),
        headers: await _buildHeaders(
          includeAuth: includeAuth,
          contentType: 'application/json',
        ),
        body: jsonEncode(payload),
      ),
      requestTimeout: requestTimeout,
    );

    final responseBody = _decodeUtf8(response);

    if (response.statusCode >= 400) {
      throw Exception(_extractBackendError(responseBody, response.statusCode));
    }

    if (allowEmptyResponse && responseBody.trim().isEmpty) {
      return const <String, dynamic>{};
    }

    final decoded = _decodeJson(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Backend returned an invalid JSON payload.');
    }

    return decoded;
  }

  // Отправляет PATCH-запрос для частичного обновления существующих данных
  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final response = await _runRequest(
      () async => http.patch(
        buildUri(path),
        headers: await _buildHeaders(contentType: 'application/json'),
        body: jsonEncode(payload),
      ),
    );

    final responseBody = _decodeUtf8(response);

    if (response.statusCode >= 400) {
      throw Exception(_extractBackendError(responseBody, response.statusCode));
    }

    final decoded = _decodeJson(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Backend returned an invalid JSON payload.');
    }

    return decoded;
  }

  // Отправляет GET-запрос и ожидает получить список объектов (массив JSON)
  Future<List<dynamic>> getJsonList(String path) async {
    final response = await _runRequest(
      () async => http.get(buildUri(path), headers: await _buildHeaders()),
    );

    final responseBody = _decodeUtf8(response);

    if (response.statusCode >= 400) {
      throw Exception(_extractBackendError(responseBody, response.statusCode));
    }

    final decoded = _decodeJson(responseBody);
    if (decoded is! List<dynamic>) {
      throw Exception('Backend returned an invalid JSON list payload.');
    }

    return decoded;
  }

  // Отправляет GET-запрос и ожидает получить один конкретный JSON-объект
  // Универсальный метод для выполнения GET-запросов. Используется для получения данных.
  Future<Map<String, dynamic>> getJson(String path) async {
    final response = await _runRequest(
      () async => http.get(buildUri(path), headers: await _buildHeaders()),
    );

    final responseBody = _decodeUtf8(response);

    if (response.statusCode >= 400) {
      throw Exception(_extractBackendError(responseBody, response.statusCode));
    }

    final decoded = _decodeJson(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Backend returned an invalid JSON payload.');
    }

    return decoded;
  }

  // Отправляет DELETE-запрос для удаления данных на сервере
  Future<Map<String, dynamic>> deleteJson(String path) async {
    final response = await _runRequest(
      () async => http.delete(buildUri(path), headers: await _buildHeaders()),
    );

    final responseBody = _decodeUtf8(response);

    if (response.statusCode >= 400) {
      throw Exception(_extractBackendError(responseBody, response.statusCode));
    }

    if (responseBody.trim().isEmpty) {
      return const <String, dynamic>{};
    }

    final decoded = _decodeJson(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Backend returned an invalid JSON payload.');
    }

    return decoded;
  }

  Future<http.Response> _runRequest(
    Future<http.Response> Function() requestFactory, {
    Duration? requestTimeout,
  }) async {
    final effectiveTimeout = requestTimeout ?? _defaultRequestTimeout;
    try {
      return await requestFactory().timeout(effectiveTimeout);
    } on TimeoutException {
      throw Exception(
        'Backend request timed out after ${effectiveTimeout.inSeconds}s. '
        'Current backend URL: ${AppSecrets.backendBaseUrl}. '
        'Make sure the backend is running and reachable. $_androidDeviceHint',
      );
    } on SocketException catch (error) {
      throw Exception(
        'Could not reach backend at ${AppSecrets.backendBaseUrl}. ${error.message}. '
        'Make sure the backend is running and reachable. $_androidDeviceHint',
      );
    } on http.ClientException catch (error) {
      throw Exception(
        'Backend connection failed: ${error.message}. '
        'Current backend URL: ${AppSecrets.backendBaseUrl}',
      );
    }
  }

  String _extractBackendError(String body, int statusCode) {
    String? detail;
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final rawDetail = decoded['detail'];
      if (rawDetail is String) {
        detail = rawDetail.trim();
      } else if (rawDetail is List) {
        detail = rawDetail.map((e) => e.toString()).join(', ');
      } else if (rawDetail is Map) {
        detail = rawDetail.toString();
      }
    } catch (_) {
      // Fall through
    }

    // If backend gave us a specific detail message, always prefer it
    if (detail != null && detail.isNotEmpty) {
      return detail;
    }

    if (statusCode == 500) {
      return 'Сервер временно недоступен. Мы уже работаем над исправлением.';
    }
    if (statusCode == 404) {
      return 'Запрашиваемый ресурс не найден.';
    }

    final message = body.trim();
    if (message.isNotEmpty) return message;

    return 'Ошибка сервера ($statusCode)';
  }

  // Функция формирования заголовков (Headers). Добавляет токен авторизации (JWT) к каждому запросу.
  Future<Map<String, String>> _buildHeaders({
    bool includeAuth = true,
    String? contentType,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (contentType != null) {
      headers['Content-Type'] = contentType;
    }

    if (includeAuth) {
      final accessToken = AuthSessionStore.instance.accessToken;
      if (accessToken != null && accessToken.trim().isNotEmpty) {
        headers['Authorization'] = 'Bearer ${accessToken.trim()}';
      }
    }

    return headers;
  }

  Object? _decodeJson(String body) => jsonDecode(body);

  String _decodeUtf8(http.Response response) {
    try {
      return utf8.decode(response.bodyBytes);
    } catch (_) {
      return response.body;
    }
  }
}
