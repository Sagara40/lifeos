import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiEnvironments {
  static const String production = 'https://lifeos-api-777809092912.asia-south1.run.app/api/v1';
  static const String localWeb = 'http://localhost:8080/api/v1';
  static const String androidEmulator = 'http://10.0.2.2:8080/api/v1';
}

const String _defaultBaseUrl = String.fromEnvironment(
  'LIFEOS_API_URL',
  defaultValue: ApiEnvironments.production,
);

const String kAccessTokenKey = 'lifeos_jwt';
const String kRefreshTokenKey = 'lifeos_refresh_token';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

final sessionExpiredSignalProvider = StateProvider<int>((ref) => 0);

final apiBaseUrlProvider = StateNotifierProvider<ApiBaseUrlNotifier, String>((ref) {
  return ApiBaseUrlNotifier();
});

class ApiBaseUrlNotifier extends StateNotifier<String> {
  ApiBaseUrlNotifier() : super(_defaultBaseUrl) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('lifeos_api_base_url');
    if (saved != null && saved.isNotEmpty) {
      state = saved;
    }
  }

  Future<void> setUrl(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/+$'), '');
    state = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lifeos_api_base_url', clean);
  }
}

String extractApiError(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final fieldErrors = data['fieldErrors'];
      if (fieldErrors is Map && fieldErrors.isNotEmpty) {
        return fieldErrors.entries.map((kv) => '${kv.key}: ${kv.value}').join('\n');
      }
      if (data['message'] != null) {
        return data['message'].toString();
      }
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError) {
      return 'Server took too long to respond (waking up). Please tap again.';
    }
    return error.message ?? 'Unexpected network error';
  }
  return error.toString();
}

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final storage = ref.watch(secureStorageProvider);

  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    headers: {'Content-Type': 'application/json'},
  ));

  final refreshDio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 45),
    receiveTimeout: const Duration(seconds: 45),
    headers: {'Content-Type': 'application/json'},
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await storage.read(key: kAccessTokenKey);
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    },
    onError: (err, handler) async {
      final path = err.requestOptions.path;
      final isAuthPath = path.contains('/auth/login') ||
          path.contains('/auth/register') ||
          path.contains('/auth/refresh');

      if (err.response?.statusCode == 401 &&
          !isAuthPath &&
          err.requestOptions.extra['_retried'] != true) {
        try {
          final refreshToken = await storage.read(key: kRefreshTokenKey);
          if (refreshToken != null && refreshToken.isNotEmpty) {
            final res = await refreshDio.post('/auth/refresh', data: {
              'refreshToken': refreshToken,
            });
            final newAccess = res.data['accessToken']?.toString();
            final newRefresh = res.data['refreshToken']?.toString();
            if (newAccess != null && newAccess.isNotEmpty) {
              await storage.write(key: kAccessTokenKey, value: newAccess);
              if (newRefresh != null && newRefresh.isNotEmpty) {
                await storage.write(key: kRefreshTokenKey, value: newRefresh);
              }
              final retryOpts = err.requestOptions;
              retryOpts.extra['_retried'] = true;
              retryOpts.headers['Authorization'] = 'Bearer $newAccess';
              final retried = await dio.fetch(retryOpts);
              return handler.resolve(retried);
            }
          }
        } catch (_) {
          await storage.delete(key: kAccessTokenKey);
          await storage.delete(key: kRefreshTokenKey);
          ref.read(sessionExpiredSignalProvider.notifier).state++;
        }
      }
      handler.next(err);
    },
  ));

  return dio;
});
