import 'package:dio/dio.dart';

class RetryInterceptor extends Interceptor {
  final Dio dio;
  RetryInterceptor(this.dio);

  @override
  Future onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.type == DioExceptionType.connectionError) {
      await Future.delayed(const Duration(seconds: 2));
      return handler.resolve(await dio.fetch(err.requestOptions));
    }
    return handler.next(err);
  }
}