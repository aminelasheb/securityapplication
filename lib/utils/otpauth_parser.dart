import 'dart:convert';
import '../models/totp_account.dart';


TOTPAccount parseOtpAuth(String uri) {
  final u = Uri.parse(uri);
  if (u.scheme != 'otpauth' || u.host.toLowerCase() != 'totp') {
    throw FormatException('Unsupported URI: $uri');
  }
// Label may be like "Issuer:Account" or just "Account"
  final rawLabel = Uri.decodeComponent(u.pathSegments.join('/'));
  String label = rawLabel.startsWith('/') ? rawLabel.substring(1) : rawLabel;
  String issuer = u.queryParameters['issuer'] ?? '';
  if (issuer.isEmpty && label.contains(':')) {
    issuer = label
        .split(':')
        .first;
    label = label.split(':').sublist(1).join(':');
  }


  final secret = u.queryParameters['secret'];
  if (secret == null || secret.isEmpty) {
    throw FormatException('Missing secret');
  }


  final algorithm = (u.queryParameters['algorithm'] ?? 'SHA1').toUpperCase();
  final digits = int.tryParse(u.queryParameters['digits'] ?? '6') ?? 6;
  final period = int.tryParse(u.queryParameters['period'] ?? '30') ?? 30;


  return TOTPAccount(
    label: label,
    issuer: issuer,
    secret: secret.replaceAll(' ', ''),
    digits: digits,
    period: period,
    algorithm: algorithm,
  );
}