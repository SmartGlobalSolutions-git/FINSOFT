import 'dart:convert';

LoanCollection loanCollectionFromJson(String str) =>
    LoanCollection.fromJson(json.decode(str));

String loanCollectionToJson(LoanCollection data) =>
    json.encode(data.toJson());

class LoanCollection {
  bool error;
  String message;
  List<Summary> summary;
  List<Receipt> receipts;

  /// ✅ Added field for paytype_total
  Map<String, dynamic> paytypeTotal;

  LoanCollection({
    required this.error,
    required this.message,
    required this.summary,
    required this.receipts,
    required this.paytypeTotal,
  });

  factory LoanCollection.fromJson(Map<String, dynamic> json) => LoanCollection(
        error: json["error"] ?? true,
        message: json["message"]?.toString() ?? "",
        summary: json["summary"] == null
            ? []
            : List<Summary>.from(
                json["summary"].map((x) => Summary.fromJson(x))),
        receipts: json["receipts"] == null
            ? []
            : List<Receipt>.from(
                json["receipts"].map((x) => Receipt.fromJson(x))),
        paytypeTotal: json["paytype_total"] ?? {}, // ✅ handle safely
      );

  Map<String, dynamic> toJson() => {
        "error": error,
        "message": message,
        "summary": List<dynamic>.from(summary.map((x) => x.toJson())),
        "receipts": List<dynamic>.from(receipts.map((x) => x.toJson())),
        "paytype_total": paytypeTotal,
      };
}

class Receipt {
  int? uid;
  int loanId;
  int receiptNo;
  String payDate;
  String? payTime;
  String? payType;
  int amount;
  final String name;

  Receipt({
    this.uid,
    required this.loanId,
    required this.receiptNo,
    required this.payDate,
    this.payTime,
    this.payType,
    required this.amount,
    required this.name,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) => Receipt(
        uid: json["uid"] is int
            ? json["uid"]
            : int.tryParse(json["uid"]?.toString() ?? ''),
        loanId: json["loan_id"] is int
            ? json["loan_id"]
            : int.tryParse(json["loan_id"]?.toString() ?? '0') ?? 0,
        receiptNo: json["receipt_no"] is int
            ? json["receipt_no"]
            : int.tryParse(json["receipt_no"]?.toString() ?? '0') ?? 0,
        payDate: json["pay_date"]?.toString() ?? "",
        payTime: json["pay_time"]?.toString() ?? "",
        payType: json["pay_type"]?.toString(),
        amount: json["amount"] is int
            ? json["amount"]
            : int.tryParse(json["amount"]?.toString() ?? '0') ?? 0,
        name: json['name'] ?? '',
      );

  Map<String, dynamic> toJson() => {
        "uid": uid,
        "loan_id": loanId,
        "receipt_no": receiptNo,
        "pay_date": payDate,
        "pay_time": payTime,
        "pay_type": payType,
        "amount": amount,
        "name": name,
      };
}

class Summary {
  dynamic uid;
  int loanId;
  String name;
  String payDate;
  String payTime;
  int totalAmount;
  String cashCount;
  int totalCashAmt;
  String chequeCount;
  int totalChequeAmt;

  Summary({
    required this.uid,
    required this.loanId,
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
        uid: json["uid"],
        loanId: json["loan_id"] is int
            ? json["loan_id"]
            : int.tryParse(json["loan_id"].toString()) ?? 0,
        name: json["name"]?.toString() ?? "",
        payDate: json["pay_date"]?.toString() ?? "",
        payTime: json["pay_time"]?.toString() ?? "",
        totalAmount: json["total_amount"] is int
            ? json["total_amount"]
            : int.tryParse(json["total_amount"].toString()) ?? 0,
        cashCount: json["cash_count"]?.toString() ?? "0",
        totalCashAmt: json["total_cash_amt"] is int
            ? json["total_cash_amt"]
            : int.tryParse(json["total_cash_amt"].toString()) ?? 0,
        chequeCount: json["cheque_count"]?.toString() ?? "0",
        totalChequeAmt: json["total_cheque_amt"] is int
            ? json["total_cheque_amt"]
            : int.tryParse(json["total_cheque_amt"].toString()) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        "uid": uid,
        "loan_id": loanId,
        "name": name,
        "pay_date": payDate,
        "pay_time": payTime,
        "total_amount": totalAmount,
        "cash_count": cashCount,
        "total_cash_amt": totalCashAmt,
        "cheque_count": chequeCount,
        "total_cheque_amt": totalChequeAmt,
      };
}
