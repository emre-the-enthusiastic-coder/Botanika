import 'package:dio/dio.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

import 'app_logger.dart';

/// Centralized HTTP client with comprehensive Talker request/response logging.
class ApiClient {
  ApiClient._();

  static late final Dio _dio;

  /// Unified Dio setup with Talker for all network & app-level logging.
  static void init() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 15),
      ),
    );

    // Add Talker network logging interceptor with comprehensive settings
    _dio.interceptors.add(
      TalkerDioLogger(
        talker: AppLogger.talker,
        settings: const TalkerDioLoggerSettings(
          printRequestHeaders: true,
          printRequestData: true,
          printResponseHeaders: true,
          printResponseData: true,
          printResponseMessage: true,
          printErrorData: true,
          printErrorHeaders: true,
          printErrorMessage: true,
          printResponseTime: true,
        ),
      ),
    );

    AppLogger.debug('ApiClient initialized with comprehensive Talker logging');
  }

  static Dio get instance => _dio;
}