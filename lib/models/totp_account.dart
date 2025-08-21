class TOTPAccount {
  final String label; // e.g. user@example.com
  final String issuer; // e.g. GitHub
  final String secret; // Base32
  final int digits; // 6 or 8
  final int period; // 30 default
  final String algorithm; // SHA1|SHA256|SHA512


  TOTPAccount({
    required this.label,
    required this.issuer,
    required this.secret,
    this.digits = 6,
    this.period = 30,
    this.algorithm = 'SHA1',
  });


  Map<String, dynamic> toJson() =>
      {
        'label': label,
        'issuer': issuer,
        'secret': secret,
        'digits': digits,
        'period': period,
        'algorithm': algorithm,
      };


  factory TOTPAccount.fromJson(Map<String, dynamic> m) =>
      TOTPAccount(
        label: m['label'],
        issuer: m['issuer'],
        secret: m['secret'],
        digits: m['digits'] ?? 6,
        period: m['period'] ?? 30,
        algorithm: (m['algorithm'] ?? 'SHA1').toUpperCase(),
      );
}