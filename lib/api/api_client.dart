/// akshay
import 'package:dio/dio.dart';

import 'app_logger.dart';

class ApiClient {
  ApiClient._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        "Content-Type": "application/json",
      },
    ));


    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          logger.i("➡️ REQUEST\n"
              "URL: ${options.uri}\n"
              "Method: ${options.method}\n"
              "Headers: ${options.headers}\n"
              "Body: ${options.data}");
          return handler.next(options);
        },
        onResponse: (response, handler) {
          logger.i("✅ RESPONSE\n"
              "Status: ${response.statusCode}\n"
              "Data: ${response.data}");
          return handler.next(response);
        },
        onError: (e, handler) {
          logger.e("❌ ERROR\n"
              "Message: ${e.message}\n"
              "Response: ${e.response?.data}");
          return handler.next(e);
        },
      ),
    );
  }

  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  final String _baseUrl = "https://m-techinnovations.co.in/AnimalTagAPI/API";
  late final Dio _dio;

  Dio get dio => _dio;
}
