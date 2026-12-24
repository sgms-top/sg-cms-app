import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  factory ApiException.fromDioException(DioException error) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    if (data is Map<String, dynamic>) {
      final msg = data['message']?.toString();
      final errs = data['errors'] is Map<String, dynamic>
          ? data['errors'] as Map<String, dynamic>
          : null;

      String finalMsg = msg ?? _fallbackForStatus(statusCode);
      if (errs != null && errs.isNotEmpty) {
        final firstVal = errs.values.first;
        if (firstVal is List && firstVal.isNotEmpty) {
          finalMsg = firstVal.first.toString();
        } else if (firstVal is String && firstVal.isNotEmpty) {
          finalMsg = firstVal;
        }
      }

      return ApiException(
        message: finalMsg,
        statusCode: statusCode,
        errors: errs,
      );
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Connection timed out. Please try again.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          message: 'No internet connection or server unreachable.',
          statusCode: statusCode,
        );
      case DioExceptionType.cancel:
        return ApiException(
          message: 'Request was cancelled.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          message: error.message ?? _fallbackForStatus(statusCode),
          statusCode: statusCode,
        );
    }
  }

  static String _fallbackForStatus(int? statusCode) {
    switch (statusCode) {
      case 401:
        return 'Session expired. Please sign in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'Requested resource was not found.';
      case 422:
        return 'Validation failed. Please check your input.';
      case 500:
      case 502:
      case 503:
        return 'Server error. Please try again later.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() => message;
}
