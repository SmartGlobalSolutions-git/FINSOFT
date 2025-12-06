class Chit {
  bool error;
  String message;
  List<Summary> summary;
  List<Receipt> receipts;
  Chit({
    required this.error,
    required this.message,
    required this.summary,
    required this.receipts,
  });
  factory Chit.fromJson(Map<String, dynamic> json) {
    return Chit(
      error: json['error'] as bool? ?? true,
      message: json['message']?.toString() ?? 'No message',
      summary: (json['summary'] as List<dynamic>?)
          ?.map((e) => Summary.fromJson(e))
          .toList() ??
          [],
      receipts: (json['receipts'] as List<dynamic>?)
          ?.map((e) => Receipt.fromJson(e))
          .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
    'error': error,
    'message': message,
    'summary': summary.map((e) => e.toJson()).toList(),
    'receipts': receipts.map((e) => e.toJson()).toList(),
  };
}


class Receipt {
  int uid;
  int receiptNo;
  DateTime payDate;
  int pType;
  int amount;

  Receipt({
    required this.uid,
    required this.receiptNo,
    required this.payDate,
    required this.pType,
    required this.amount,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) => Receipt(
    uid: json['uid'] ?? 0,
    receiptNo: json['receipt_no'] ?? 0,
    payDate: DateTime.tryParse(json['pay_date']?.toString() ?? '') ??
        DateTime.now(),
    pType: json['p_type'] ?? 0,
    amount: json['amount'] ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'receipt_no': receiptNo,
    'pay_date': payDate.toIso8601String(),
    'p_type': pType,
    'amount': amount,
  };
}

class Summary {
  int uid;
  int chitId;
  String name;
  DateTime payDate;
  String payTime;
  int totalAmount;
  String cashCount;
  int totalCashAmt;
  String chequeCount;
  int totalChequeAmt;

  Summary({
    required this.uid,
    required this.chitId,
    required this.name,
    required this.payDate,
    required this.payTime,
    required this.totalAmount,
    required this.cashCount,
    required this.totalCashAmt,
    required this.chequeCount,
    required this.totalChequeAmt,
  });

  factory Summary.fromJson(Map<String, dynamic> json) => Summary(
    uid: json['uid'] ?? 0,
    chitId: json['chit_id'] ?? 0,
    name: json['name']?.toString() ?? '',
    payDate: DateTime.tryParse(json['pay_date']?.toString() ?? '') ??
        DateTime.now(),
    payTime: json['pay_time']?.toString() ?? '',
    totalAmount: json['total_amount'] ?? 0,
    cashCount: json['cash_count']?.toString() ?? '0',
    totalCashAmt: json['total_cash_amt'] ?? 0,
    chequeCount: json['cheque_count']?.toString() ?? '0',
    totalChequeAmt: json['total_cheque_amt'] ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'chit_id': chitId,
    'name': name,
    'pay_date': payDate.toIso8601String(),
    'pay_time': payTime,
    'total_amount': totalAmount,
    'cash_count': cashCount,
    'total_cash_amt': totalCashAmt,
    'cheque_count': chequeCount,
    'total_cheque_amt': totalChequeAmt,
  };
}