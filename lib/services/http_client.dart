import 'package:http/http.dart' as http;
import 'dart:async';
import 'logging_service.dart';

/// HTTP Client wrapper with automatic retry logic
class RetryableHttpClient extends http.BaseClient {
  final http.Client _inner;
  final int maxRetries;
  final Duration initialDelay;

  RetryableHttpClient({
    http.Client? innerClient,
    this.maxRetries = 3,
    this.initialDelay = const Duration(milliseconds: 500),
  }) : _inner = innerClient ?? http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    int attempt = 0;
    Duration delay = initialDelay;

    while (attempt <= maxRetries) {
      try {
        LoggingService.d(
          '🌐 HTTP request [${request.method}] ${request.url} (attempt ${attempt + 1}/$maxRetries)',
        );

        final response = await _inner.send(request);

        // Success or non-retryable error
        if (response.statusCode < 500) {
          return response;
        }

        // Server error - retry
        if (attempt < maxRetries) {
          LoggingService.w(
            '⚠️  Server error ${response.statusCode}, retrying in ${delay.inMilliseconds}ms',
          );
          await Future.delayed(delay);
          delay *= 2; // Exponential backoff
          attempt++;
          continue;
        }

        return response;
      } on TimeoutException catch (e) {
        LoggingService.w(
          '⏱️  Request timeout (attempt ${attempt + 1}/$maxRetries): $e',
        );

        if (attempt < maxRetries) {
          await Future.delayed(delay);
          delay *= 2;
          attempt++;
          continue;
        }

        rethrow;
      } catch (e) {
        LoggingService.e('❌ Request failed', e);

        if (attempt < maxRetries &&
            (e.toString().contains('Connection refused') ||
                e.toString().contains('Connection reset') ||
                e.toString().contains('No route to host'))) {
          await Future.delayed(delay);
          delay *= 2;
          attempt++;
          continue;
        }

        rethrow;
      }
    }

    throw 'Failed after $maxRetries retries';
  }
}

/// Get extension helpers for common HTTP operations
extension RetryableHttpGet on http.Client {
  /// Make a GET request with retry logic
  Future<http.Response> getWithRetry(
    Uri url, {
    Map<String, String>? headers,
    int maxRetries = 3,
  }) async {
    int attempt = 0;
    Duration delay = const Duration(milliseconds: 500);

    while (attempt <= maxRetries) {
      try {
        final response = await get(
          url,
          headers: headers,
        ).timeout(const Duration(seconds: 15));

        if (response.statusCode < 500) {
          return response;
        }

        if (attempt < maxRetries) {
          LoggingService.w(
            '⚠️  Retry ${attempt + 1}/$maxRetries for ${url.host}',
          );
          await Future.delayed(delay);
          delay *= 2;
          attempt++;
          continue;
        }

        return response;
      } catch (e) {
        if (attempt < maxRetries) {
          await Future.delayed(delay);
          delay *= 2;
          attempt++;
          continue;
        }
        rethrow;
      }
    }

    throw 'Failed after $maxRetries retries';
  }
}
