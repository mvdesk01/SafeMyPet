
import 'package:dio/dio.dart';

class ApiErrorHandler {
  static String getMessage(DioException e){
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return "Connection timeout";
      case DioExceptionType.receiveTimeout:
        return "Server response timeout";
      case DioExceptionType.connectionError:
        return "No Internet Connection";
      case DioExceptionType.badResponse:
        return "Server error: ${e.response?.statusCode}";
      default:
        return "Unexpected error occurred";
    }
  }
}