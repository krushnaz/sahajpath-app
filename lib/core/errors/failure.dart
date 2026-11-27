import 'package:equatable/equatable.dart';

/// Error surfaced to the presentation layer. Maps the backend's
/// `{ code, message, details }` error shape plus client-side network failures.
class Failure extends Equatable implements Exception {
  const Failure({required this.code, required this.message, this.statusCode});

  const Failure.network()
    : code = networkCode,
      message = 'Cannot reach the server.',
      statusCode = null;

  const Failure.unknown([String detail = 'Unexpected error.'])
    : code = unknownCode,
      message = detail,
      statusCode = null;

  static const networkCode = 'NETWORK';
  static const unknownCode = 'UNKNOWN';

  final String code;
  final String message;
  final int? statusCode;

  bool get isNetwork => code == networkCode;
  bool get isUnauthorized => statusCode == 401;

  @override
  List<Object?> get props => [code, message, statusCode];

  @override
  String toString() => 'Failure($code, $message)';
}
