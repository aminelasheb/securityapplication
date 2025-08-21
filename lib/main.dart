import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:otp/otp.dart';
import 'services/api_service.dart';

import 'state/accounts_store.dart';
import 'models/totp_account.dart';
import 'utils/otpauth_parser.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) =>
      AccountsStore()
        ..load(),
      child: const AuthenticatorApp(),
    ),
  );
}

class AuthenticatorApp extends StatelessWidget {
  const AuthenticatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Authy-ish',
      theme: ThemeData(useMaterial3: true),
      home: const AccountsPage(),
    );
  }
}

class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  late Timer _timer;
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _tick++); // triggers rebuild to update codes & progress
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AccountsStore>();
    return Scaffold(
      appBar: AppBar(title: const Text('My Authenticator')),
      body: ListView.builder(
        itemCount: store.accounts.length,
        itemBuilder: (context, i) => AccountTile(account: store.accounts[i]),
      ),
      floatingActionButton: PopupMenuButton<String>(
        onSelected: (v) async {
          final store = context.read<AccountsStore>();
          if (v == 'scan') {
            final res = await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ScanPage()),
            );
            if (res is TOTPAccount) await store.add(res);
          } else if (v == 'manual') {
            final res = await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManualPage()),
            );
            if (res is TOTPAccount) await store.add(res);
          } else if (v == 'server') {
            // Ask user for issuer/account and fetch from API
            final issuerCtrl = TextEditingController();
            final accountCtrl = TextEditingController();
            await showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Provision from Server'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: issuerCtrl, decoration: const InputDecoration(labelText: 'Issuer')),
                    TextField(controller: accountCtrl, decoration: const InputDecoration(labelText: 'Account')),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  TextButton(
                    onPressed: () async {
                      try {
                        final api = ApiService('http://localhost:8000');
                        final acc = await api.provision(
                          issuerCtrl.text.trim(),
                          accountCtrl.text.trim(),
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          await store.add(acc);
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    },
                    child: const Text('Provision'),
                  ),
                ],
              ),
            );
          }
        },
        itemBuilder: (c) => const [
          PopupMenuItem(value: 'scan', child: Text('Scan QR')),
          PopupMenuItem(value: 'manual', child: Text('Enter key manually')),
          PopupMenuItem(value: 'server', child: Text('Provision from server')),
        ],
        child: const FloatingActionButton(
          onPressed: null, // PopupMenu handles taps
          child: Icon(Icons.add),
        ),
      ),

    );
  }
}

class AccountTile extends StatelessWidget {
  final TOTPAccount account;

  const AccountTile({super.key, required this.account});

  Algorithm _algo(String s) {
    switch (s.toUpperCase()) {
      case 'SHA256':
        return Algorithm.SHA256;
      case 'SHA512':
        return Algorithm.SHA512;
      default:
        return Algorithm.SHA1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime
        .now()
        .millisecondsSinceEpoch;
    final seconds = (now / 1000).floor();
    final code = OTP.generateTOTPCodeString(
      account.secret,
      seconds * 1000,
      interval: account.period,
      length: account.digits,
      algorithm: _algo(account.algorithm),
      isGoogle: true, // base32 upper-case normalization
    );
    final remaining = account.period - (seconds % account.period);

    return ListTile(
      title: Text('${account.issuer}'),
      subtitle: Text(account.label),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SelectableText(
            code.padLeft(account.digits, '0'),
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()],
                fontSize: 22,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 80,
            child: LinearProgressIndicator(value: remaining / account.period),
          ),
        ],
      ),
      onLongPress: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Copied ${account.issuer} code: $code')),
        );
      },
    );
  }
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR')),
      body: MobileScanner(onDetect: (capture) {
        if (_done) return;
        final codes = capture.barcodes;
        if (codes.isNotEmpty && codes.first.rawValue != null) {
          try {
            final acc = parseOtpAuth(codes.first.rawValue!);
            _done = true;
            Navigator.of(context).pop(acc);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invalid otpauth: $e')));
          }
        }
      }),
    );
  }
}

class ManualPage extends StatefulWidget {
  const ManualPage({super.key});

  @override
  State<ManualPage> createState() => _ManualPageState();
}

class _ManualPageState extends State<ManualPage> {
  final _f = GlobalKey<FormState>();
  final _issuer = TextEditingController();
  final _label = TextEditingController();
  final _secret = TextEditingController();
  int _digits = 6;
  int _period = 30;
  String _algo = 'SHA1';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manual Entry')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _f,
          child: ListView(
            children: [
              TextFormField(
                controller: _issuer,
                decoration: const InputDecoration(
                  labelText: 'Issuer (e.g. GitHub)',
                ),
              ),
              TextFormField(
                controller: _label,
                decoration: const InputDecoration(
                  labelText: 'Account label (e.g. user@example.com)',
                ),
              ),
              TextFormField(
                controller: _secret,
                decoration: const InputDecoration(
                  labelText: 'Secret (Base32, no spaces)',
                ),
                validator: (v) =>
                (v == null || v
                    .trim()
                    .isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: _digits,
                items: const [
                  DropdownMenuItem(value: 6, child: Text('6 digits')),
                  DropdownMenuItem(value: 8, child: Text('8 digits')),
                ],
                onChanged: (v) => setState(() => _digits = v ?? 6),
                decoration: const InputDecoration(labelText: 'Digits'),
              ),
              DropdownButtonFormField<int>(
                value: _period,
                items: const [30, 45, 60]
                    .map((e) => DropdownMenuItem(value: e, child: Text('$e s')))
                    .toList(),
                onChanged: (v) => setState(() => _period = v ?? 30),
                decoration: const InputDecoration(labelText: 'Period'),
              ),
              DropdownButtonFormField<String>(
                value: _algo,
                items: const ['SHA1', 'SHA256', 'SHA512']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) => setState(() => _algo = v ?? 'SHA1'),
                decoration: const InputDecoration(labelText: 'Algorithm'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (_f.currentState!.validate()) {
                    Navigator.of(context).pop(TOTPAccount(
                      label: _label.text
                          .trim()
                          .isEmpty
                          ? 'Account'
                          : _label.text.trim(),
                      issuer: _issuer.text
                          .trim()
                          .isEmpty
                          ? 'Unknown'
                          : _issuer.text.trim(),
                      secret: _secret.text.trim().toUpperCase(),
                      digits: _digits,
                      period: _period,
                      algorithm: _algo,
                    ));
                  }
                },
                child: const Text('Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
