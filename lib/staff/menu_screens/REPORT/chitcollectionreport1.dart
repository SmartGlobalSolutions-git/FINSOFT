import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:microfinsoft_flutter/models/printer_service.dart';

// --------------------- MODELS ---------------------
class Chit {
  final bool error;
  final List<Summary> summary;
  final List<Receipt> receipts;
  final PayTypeTotal paytypeTotal;

  Chit({
    required this.error,
    required this.summary,
    required this.receipts,
    required this.paytypeTotal,
  });

  factory Chit.fromJson(Map<String, dynamic> json) {
    return Chit(
      error: json['error'] ?? true,
      summary: (json['summary'] as List<dynamic>?)
          ?.map((e) => Summary.fromJson(e))
          .toList() ??
          [],
      receipts: (json['receipts'] as List<dynamic>?)
          ?.map((e) => Receipt.fromJson(e))
          .toList() ??
          [],
      paytypeTotal: PayTypeTotal.fromJson(json['paytype_total'] ?? {}),
    );
  }
}

class Summary {
  final int cid;
  final int uid;
  final int chitId;
  final String payDate;
  final String payTime;
  final String name;
  final int totalAmount;
  final String cashCount;
  final int totalCashAmt;
  final String chequeCount;
  final int totalChequeAmt;

  Summary({
    required this.cid,
    required this.uid,
    required this.chitId,
    required this.payDate,
    required this.payTime,
    required this.name,
    required this.totalAmount,
    required this.cashCount,
    required this.totalCashAmt,
    required this.chequeCount,
    required this.totalChequeAmt,
  });

  factory Summary.fromJson(Map<String, dynamic> json) {
    return Summary(
      cid: json['cid'] ?? 0,
      uid: json['uid'] ?? 0,
      chitId: json['chit_id'] ?? 0,
      payDate: json['pay_date'] ?? 'N/A',
      payTime: json['pay_time'] ?? 'N/A',
      name: json['name'] ?? 'N/A',
      totalAmount: json['total_amount'] ?? 0,
      cashCount: json['cash_count']?.toString() ?? '0',
      totalCashAmt: json['total_cash_amt'] ?? 0,
      chequeCount: json['cheque_count']?.toString() ?? '0',
      totalChequeAmt: json['total_cheque_amt'] ?? 0,
    );
  }
}

class Receipt {
  final int uid;
  final String name;
  final int receiptNo;
  final int chitId;
  final DateTime payDate;
  final String payTime;
  final int pType;
  final int amount;

  Receipt({
    required this.uid,
    required this.name,
    required this.receiptNo,
    required this.chitId,
    required this.payDate,
    required this.payTime,
    required this.pType,
    required this.amount,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      uid: json['uid'] ?? 0,
      name: json['name'] ?? 'N/A',
      receiptNo: json['receipt_no'] ?? 0,
      chitId: json['chit_id'] ?? 0,
      payDate: DateTime.tryParse(json['pay_date'] ?? '') ?? DateTime.now(),
      payTime: json['pay_time'] ?? 'N/A',
      pType: json['p_type'] ?? 0,
      amount: json['amount'] ?? 0,
    );
  }
}

class PayTypeTotal {
  final PayTypeDetail cash;
  final PayTypeDetail cheque;
  final PayTypeDetail upi;
  final PayTypeDetail other;

  PayTypeTotal({
    required this.cash,
    required this.cheque,
    required this.upi,
    required this.other,
  });

  factory PayTypeTotal.fromJson(Map<String, dynamic> json) {
    return PayTypeTotal(
      cash: PayTypeDetail.fromJson(json['cash'] ?? {}),
      cheque: PayTypeDetail.fromJson(json['cheque'] ?? {}),
      upi: PayTypeDetail.fromJson(json['upi'] ?? {}),
      other: PayTypeDetail.fromJson(json['other'] ?? {}),
    );
  }
}

class PayTypeDetail {
  final int count;
  final int amount;
  PayTypeDetail({required this.count, required this.amount});
  factory PayTypeDetail.fromJson(Map<String, dynamic> json) {
    return PayTypeDetail(
      count: json['count'] ?? 0,
      amount: json['amount'] ?? 0,
    );
  }
}

// --------------------- PAY TYPE MODEL ---------------------
class PayType {
  final int id;
  final String name;
  PayType({required this.id, required this.name});

  factory PayType.fromJson(Map<String, dynamic> json) {
    return PayType(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
    );
  }
}

// --------------------- WIDGET ---------------------
class ChitcollectionReport extends StatefulWidget {
  const ChitcollectionReport({super.key});

  @override
  State<ChitcollectionReport> createState() => _ChitcollectionReportState();
}

class _ChitcollectionReportState extends State<ChitcollectionReport> {
  final Color primaryColor = const Color(0xFF1A237E);
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isPrinting = false;

  String? _uid;
  String? _cid;
  String? _lt;
  String? _ln;
  String? _deviceId;
  String _agentName = '';
  bool _prefsLoaded = false;

  Chit? _chitData;
  String? _rawResponse;
  bool _noRecordFound = false;

  // 🔹 NEW: Dynamic Pay Type List
  List<PayType> _payTypes = [];

  @override
  void initState() {
    super.initState();
    _initPrefs();
  }

  Future<void> _initPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    String agentName = '';
    if (userData != null) {
      try {
        final Map<String, dynamic> parsed = json.decode(userData);
        agentName = parsed['name'] ?? '';
      } catch (_) {}
    }

    setState(() {
      _uid = prefs.get('uid')?.toString() ?? '';
      _cid = prefs.get('cid')?.toString() ?? '';
      _lt = prefs.get('lt')?.toString() ?? '';
      _ln = prefs.get('ln')?.toString() ?? '';
      _deviceId = prefs.get('device_id')?.toString() ?? '';
      _agentName = agentName;
      _prefsLoaded = true;
    });

    await fetchPayTypes(); // 🔹 Fetch Pay Types once prefs loaded
  }

  // 🔹 FETCH PAY TYPES DYNAMICALLY
  Future<void> fetchPayTypes() async {
    if (!_prefsLoaded) return;
    try {
      final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final body = {
        "cid": _cid ?? "21472147",
        "lt": _lt ?? "889",
        "ln": _ln ?? "21",
        "device_id": _deviceId ?? "5356",
        "type": "80",
        "uid": _uid ?? "128",
      };

      final response = await http.post(url, body: body);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true && data['data'] != null) {
          setState(() {
            _payTypes = (data['data'] as List)
                .map((e) => PayType.fromJson(e))
                .toList();
          });
          debugPrint("✅ Pay types fetched: ${_payTypes.map((e) => e.name).toList()}");
        }
      }
    } catch (e) {
      debugPrint("❌ Failed to fetch pay types: $e");
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> fetchChitData() async {
    if (!_prefsLoaded) return;

    setState(() {
      _isLoading = true;
      _noRecordFound = false;
      _rawResponse = null;
    });

    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
    final body = {
      "cid": _cid ?? "",
      "lt": _lt ?? "",
      "ln": _ln ?? "",
      "device_id": _deviceId ?? "",
      "type": "81",
      "date": DateFormat('yyyy-MM-dd').format(_selectedDate),
      "uid": _uid ?? "",
    };

    try {
      final response = await http.post(url, body: body);
      _rawResponse = response.body;

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final Chit fetchedChit = Chit.fromJson(data);

        if (!fetchedChit.error && fetchedChit.receipts.isNotEmpty) {
          setState(() {
            _chitData = fetchedChit;
          });
        } else {
          setState(() {
            _noRecordFound = true;
            _chitData = null;
          });
        }
      } else {
        setState(() {
          _noRecordFound = true;
          _chitData = null;
        });
      }
    } catch (e) {
      setState(() {
        _noRecordFound = true;
        _chitData = null;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ----------------- PRINT FUNCTION -----------------
  Future<void> _printAllCards() async {
    if (_chitData == null || _chitData!.receipts.isEmpty) return;

    setState(() => _isPrinting = true);
    try {
      bool isConnected = await PrinterService.instance.checkPrinterConnection();
      if (!isConnected) {
        final prefs = await SharedPreferences.getInstance();
        final mac = prefs.getString("printer_mac");
        if (mac != null) isConnected = await PrinterService.instance.connect(mac);
        if (!isConnected) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Printer not connected")));
          return;
        }
      }

      List<Map<String, String>> collectionData = _chitData!.receipts.map((r) {
        String payTypeName =
            _payTypes.firstWhere((p) => p.id == r.pType, orElse: () => PayType(id: 0, name: "Unknown")).name;
        return {
          "id": "${r.chitId}-${r.name.isNotEmpty ? r.name : 'N/A'}",
          "receipt": r.receiptNo.toString(),
          "type": payTypeName,
          "amount": r.amount.toString(),
        };
      }).toList();

      int totalAmount = _chitData!.receipts.fold(0, (sum, r) => sum + r.amount);

      await PrinterService.instance.printCombinedCollectionReport(
        reportType: "Chit Collection",
        date: DateFormat('dd/MM/yyyy').format(_selectedDate),
        totalAmount: totalAmount.toString(),
        totalReceipts: _chitData!.receipts.length.toString(),
        payTypeSummary: "Mixed",
        chequeCount: _chitData!.paytypeTotal.cheque.count.toString(),
        cashCount: _chitData!.paytypeTotal.cash.count.toString(),
        chequeAmount: _chitData!.paytypeTotal.cheque.amount.toString(),
        cashAmount: _chitData!.paytypeTotal.cash.amount.toString(),
        collectionData: collectionData,
        agentName: _agentName.isNotEmpty ? _agentName : "Agent",
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Printing failed: $e")));
    } finally {
      await PrinterService.instance.disconnect();
      setState(() => _isPrinting = false);
    }
  }

  // ----------------- WIDGETS -----------------
  String _receiptDisplay(Receipt r) =>
      "${r.chitId}-${r.name.isNotEmpty ? r.name : 'N/A'}";

  Widget _detailColumn(String label, String value, double fontSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.nunito(
                color: primaryColor, fontWeight: FontWeight.w600, fontSize: fontSize)),
        const SizedBox(height: 4),
        Text(value.isNotEmpty ? value : 'N/A',
            style: GoogleFonts.nunito(color: Colors.black87, fontSize: fontSize)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    double fs(double v) => v * (size.width / 400);

    final receipts = _chitData?.receipts ?? [];
    final paytype = _chitData?.paytypeTotal;
    int totalAmount = receipts.fold(0, (sum, r) => sum + r.amount);

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.arrow_back, color: primaryColor)),
          title: Text("Chit Collection Report",
              style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w600, fontSize: fs(18), color: primaryColor)),
        ),
        body: !_prefsLoaded
            ? const Center(child: CircularProgressIndicator())
            : Padding(
          padding: EdgeInsets.all(size.width * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: Container(
                      width: size.width * 0.35,
                      height: 45,
                      padding: EdgeInsets.symmetric(horizontal: size.width * 0.03),
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.black54),
                          borderRadius: BorderRadius.circular(8)),
                      alignment: Alignment.centerLeft,
                      child: Text(DateFormat('dd-MM-yyyy').format(_selectedDate),
                          style: GoogleFonts.nunito(fontSize: fs(14), color: Colors.black87)),
                    ),
                  ),
                  SizedBox(width: size.width * 0.05),
                  Text("TOTAL : $totalAmount",
                      style: GoogleFonts.nunito(
                          fontSize: fs(15), fontWeight: FontWeight.w700, color: primaryColor)),
                ],
              ),
              const SizedBox(height: 15),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                    : _noRecordFound
                    ? Center(
                    child: Text("No record found.",
                        style: GoogleFonts.nunito(fontSize: fs(14)),
                        textAlign: TextAlign.center))
                    : ListView.builder(
                  itemCount: receipts.length,
                  itemBuilder: (context, index) {
                    final r = receipts[index];
                    String payTypeName = _payTypes.firstWhere(
                          (p) => p.id == r.pType,
                      orElse: () => PayType(id: 0, name: r.pType == 1 ? "Cheque" : "Cash"),
                    ).name;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.all(size.width * 0.04),
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 3,
                                offset: const Offset(0, 2))
                          ]),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: size.width * 0.04,
                                      vertical: size.width * 0.015),
                                  decoration: BoxDecoration(
                                      color: primaryColor,
                                      borderRadius: BorderRadius.circular(20)),
                                  child: Text(_receiptDisplay(r),
                                      style: GoogleFonts.nunito(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: fs(13))),
                                ),
                                Text(r.payTime.isNotEmpty ? r.payTime : 'N/A',
                                    style: GoogleFonts.nunito(
                                        fontSize: fs(12), color: Colors.black87)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _detailColumn("Date",
                                    DateFormat('dd-MM-yyyy').format(r.payDate), fs(12)),
                                _detailColumn("Receipt", r.receiptNo.toString(), fs(12)),
                                _detailColumn("Pay Type", payTypeName, fs(12)),
                                _detailColumn("Amount", r.amount.toString(), fs(12)),
                              ],
                            )
                          ]),
                    );
                  },
                ),
              ),
              if (paytype != null) ...[
                Text("CASH : ${paytype.cash.count}   AMT : ${paytype.cash.amount}",
                    style: GoogleFonts.nunito(fontSize: fs(14))),
                Text("CHEQUE : ${paytype.cheque.count}   AMT : ${paytype.cheque.amount}",
                    style: GoogleFonts.nunito(fontSize: fs(14))),
                Text("UPI : ${paytype.upi.count}   AMT : ${paytype.upi.amount}",
                    style: GoogleFonts.nunito(fontSize: fs(14))),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: EdgeInsets.symmetric(vertical: size.width * 0.035)),
                        onPressed: (_isLoading || !_prefsLoaded) ? null : fetchChitData,
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text("GET REPORT",
                            style: GoogleFonts.nunito(
                                fontSize: fs(14), fontWeight: FontWeight.w600, color: Colors.white))),
                  ),
                  SizedBox(width: size.width * 0.04),
                  Expanded(
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: EdgeInsets.symmetric(vertical: size.width * 0.035)),
                        onPressed: (_isPrinting || _chitData == null) ? null : _printAllCards,
                        child: _isPrinting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text("GET PRINT",
                            style: GoogleFonts.nunito(
                                fontSize: fs(14), fontWeight: FontWeight.w600, color: Colors.white))),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}