class StudentAccount {
  const StudentAccount({
    required this.email,
    required this.status,
    required this.totalFinanced,
    required this.repaymentsReceived,
    required this.commitmentFeesPaid,
    required this.isaContractSignedDate,
    required this.maxAmount,
    required this.installmentsPaid,
    required this.maxInstallments,
    required this.currency,
  });

  final String email;
  final String status;
  final double totalFinanced;
  // Not yet returned by the Metabase question — null means "unavailable",
  // distinct from a real 0. The UI renders unavailable fields as "—".
  final double? repaymentsReceived;
  // Same convention as repaymentsReceived: null means "unavailable" (the
  // Metabase column isn't populated yet), distinct from a real 0.
  final double? commitmentFeesPaid;
  // Nullable YYYY-MM-DD string (a date, not a datetime, so timezone
  // conversion can't shift the calendar day). Null/invalid hides the row.
  final String? isaContractSignedDate;
  final double maxAmount;
  final int? installmentsPaid;
  final int maxInstallments;
  final String currency;

  factory StudentAccount.fromJson(Map<String, dynamic> json) {
    return StudentAccount(
      email: (json['email'] as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      totalFinanced: _toDouble(json['total_financed']),
      repaymentsReceived: _toDoubleOrNull(json['repayments_received']),
      commitmentFeesPaid: _toDoubleOrNull(json['commitment_fees_paid']),
      isaContractSignedDate: (json['isa_contract_signed_date'] as String?),
      maxAmount: _toDouble(json['max_amount']),
      installmentsPaid: _toIntOrNull(json['installments_paid']),
      maxInstallments: _toInt(json['max_installments']),
      currency: (json['currency'] as String?) ?? 'KES',
    );
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  static double? _toDoubleOrNull(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    return int.tryParse(v.toString()) ?? 0;
  }

  static int? _toIntOrNull(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }
}
