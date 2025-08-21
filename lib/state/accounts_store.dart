import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/totp_account.dart';


class AccountsStore extends ChangeNotifier {
  static const _k = FlutterSecureStorage();
  static const _key = 'accounts_v1';
  final List<TOTPAccount> _accounts = [];


  List<TOTPAccount> get accounts => List.unmodifiable(_accounts);


  Future<void> load() async {
    final data = await _k.read(key: _key);
    if (data != null) {
      final list = (jsonDecode(data) as List).cast<Map<String, dynamic>>();
      _accounts
        ..clear()
        ..addAll(list.map(TOTPAccount.fromJson));
      notifyListeners();
    }
  }


  Future<void> save() async {
    final data = jsonEncode(_accounts.map((e) => e.toJson()).toList());
    await _k.write(key: _key, value: data);
  }


  Future<void> add(TOTPAccount a) async {
    _accounts.add(a);
    await save();
    notifyListeners();
  }


  Future<void> removeAt(int i) async {
    _accounts.removeAt(i);
    await save();
    notifyListeners();
  }
}