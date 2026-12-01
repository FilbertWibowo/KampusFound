sealed class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends ApiException {
  const NetworkException([
    super.message = 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
  ]);
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Sesi tidak valid, silakan login kembali.',
  ]);
}

class ForbiddenException extends ApiException {
  const ForbiddenException([
    super.message = 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
  ]);
}

class NotFoundException extends ApiException {
  const NotFoundException([
    super.message = 'Data yang diminta tidak ditemukan.',
  ]);
}

class ValidationException extends ApiException {
  final Map<String, List<String>> errors;
  const ValidationException(super.message, [this.errors = const {}]);
}

class ConflictException extends ValidationException {
  const ConflictException([
    super.message = 'Terjadi konflik data.',
    super.errors = const {},
  ]);
}

class RateLimitException extends ApiException {
  final int retryAfterSeconds;
  const RateLimitException(super.message, {this.retryAfterSeconds = 60});
}

class ServerException extends ApiException {
  const ServerException([
    super.message = 'Terjadi gangguan internal pada server. Silakan coba lagi nanti.',
  ]);
}
