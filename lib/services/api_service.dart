import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/totp_account.dart';
import '../utils/otpauth_parser.dart';

class ApiService {
  final String baseUrl;
  ApiService(this.baseUrl);

  Future<TOTPAccount> provision(String issuer, String account) async {
    final r = await http.post(
      Uri.parse('$baseUrl/provision'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'issuer': issuer, 'account': account}),
    );
    if (r.statusCode != 200) {
      throw Exception('Provision failed: ${r.body}');
    }
    final data = jsonDecode(r.body);
    return parseOtpAuth(data['otpauth_uri']);
  }
}
