import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:microfinsoft_flutter/models/printer_service.dart';

/// -------------------- MODELS --------------------
class LoanCollection {
  bool error;
  List<Summary> summary;
  List<Receipt> receipts;

  LoanCollection({
    required this.error,
    required this.summary,
    required this.receipts,
  });

  factory LoanCollection.fromJson(Map<String, dynamic> json) {
    return LoanCollection(
      error: json['error'] ?? false,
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
}

class Summary {
  int? uid;
  int loanId;
  String name;
  int totalAmount;
  int totalCashAmt;
  int totalChequeAmt;
  String payDate;
  String payTime;
  String cashCount;
  String chequeCount;

  Summary({
    this.uid,
    required this.loanId,
    required this.name,
    required this.totalAmount,
    required this.totalCashAmt,
    required this.totalChequeAmt,
    required this.payDate,
    required this.payTime,
    required this.cashCount,
    required this.chequeCount,
  });

  factory Summary.fromJson(Map<String, dynamic> json) {
    return Summary(
      uid: json['uid'] != null ? int.tryParse(json['uid'].toString()) : null,
      loanId: json['loan_id'] != null
          ? int.tryParse(json['loan_id'].toString()) ?? 0
          : 0,
      name: json['name'] ?? '',
      totalAmount: json['total_amount'] != null
          ? int.tryParse(json['total_amount'].toString()) ?? 0
          : 0,
      totalCashAmt: json['total_cash_amt'] != null
          ? int.tryParse(json['total_cash_amt'].toString()) ?? 0
          : 0,
      totalChequeAmt: json['total_cheque_amt'] != null
          ? int.tryParse(json['total_cheque_amt'].toString()) ?? 0
          : 0,
      payDate: json['pay_date'] ?? '',
      payTime: json['pay_time'] ?? '',
      cashCount: json['cash_count']?.toString() ?? '0',
      chequeCount: json['cheque_count']?.toString() ?? '0',
    );
  }
}

class Receipt {
  int uid;
  int loanId;
  int receiptNo;
  String payDate;
  String payTime;
  int payType; // 1 = cheque, 0 = cash
  int amount;
  String name;

  Receipt({
    required this.uid,
    required this.loanId,
    required this.receiptNo,
    required this.payDate,
    required this.payTime,
    required this.payType,
    required this.amount,
    required this.name,
  });

  factory Receipt.fromJson(Map<String, dynamic> json) {
    return Receipt(
      uid: json['uid'] != null ? int.tryParse(json['uid'].toString()) ?? 0 : 0,
      loanId: json['loan_id'] != null
          ? int.tryParse(json['loan_id'].toString()) ?? 0
          : 0,
      receiptNo: json['receipt_no'] != null
          ? int.tryParse(json['receipt_no'].toString()) ?? 0
          : 0,
      payDate: json['pay_date'] ?? '',
      payTime: json['pay_time'] ?? '',
      payType: json['pay_type'] != null
          ? int.tryParse(json['pay_type'].toString()) ?? 0
          : 0,
      amount: json['amount'] != null
          ? int.tryParse(json['amount'].toString()) ?? 0
          : 0,
      name: json['name'] ?? '',
    );
  }
}

/// -------------------- WIDGET --------------------
class LoanCollectionReport extends StatefulWidget {
  const LoanCollectionReport({super.key});

  @override
  State<LoanCollectionReport> createState() => _LoanCollectionReportState();
}

class _LoanCollectionReportState extends State<LoanCollectionReport> {
  final Color primaryColor = const Color(0xFF1A237E);
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isPrinting = false;

  // API params from SharedPreferences
  String _uid = "";
  String _cid = "";
  String _lt = "";
  String _ln = "";
  String _deviceId = "";
  String _agentName = "";

  LoanCollection? _loanCollectionData;
  bool _noRecordFound = false;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('uid') || !prefs.containsKey('cid')) {
      debugPrint("❌ SharedPreferences empty! Please login first.");
      return;
    }

    setState(() {
      _uid = prefs.getInt('uid')?.toString() ?? '';
      _cid = prefs.getString('cid') ?? '';
      _lt = prefs.getString('lt') ?? '';
      _ln = prefs.getString('ln') ?? '';
      _deviceId = prefs.getString('deviceId') ?? '';

      // Get agent name from user_data JSON
      final userData = prefs.getString('user_data');
      if (userData != null) {
        try {
          final Map<String, dynamic> parsed = json.decode(userData);
          _agentName = parsed['name'] ?? 'Agent';
        } catch (_) {
          _agentName = 'Agent';
        }
      } else {
        _agentName = 'Agent';
      }
    });

    debugPrint(
      "✅ Loaded login params: uid=$_uid, cid=$_cid, lt=$_lt, ln=$_ln, deviceId=$_deviceId, agent=$_agentName",
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> fetchLoanData() async {
    setState(() {
      _isLoading = true;
      _noRecordFound = false;
    });

    final Uri url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
    final Map<String, String> body = {
      "cid": _cid,
      "lt": _lt,
      "ln": _ln,
      "device_id": _deviceId,
      "type": "128", // Loan Collection
      "uid": _uid,
      "date": DateFormat('yyyy-MM-dd').format(_selectedDate),
    };

    try {
      final response = await http.post(url, body: body);
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final LoanCollection fetchedLoanData = LoanCollection.fromJson(data);

        if (!fetchedLoanData.error &&
            (fetchedLoanData.receipts.isNotEmpty ||
                fetchedLoanData.summary.isNotEmpty)) {
          setState(() {
            _loanCollectionData = fetchedLoanData;
            _noRecordFound = false;
          });
        } else {
          setState(() {
            _loanCollectionData = null;
            _noRecordFound = true;
          });
        }
      } else {
        setState(() {
          _loanCollectionData = null;
          _noRecordFound = true;
        });
      }
    } catch (e) {
      debugPrint("❌ Error fetching loan data: $e");
      setState(() {
        _loanCollectionData = null;
        _noRecordFound = true;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // ------------------ Printing logic ------------------
  Future<void> _printAllCards() async {
    if (_loanCollectionData == null || _loanCollectionData!.receipts.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('No data to print')));
      return;
    }

    setState(() {
      _isPrinting = true;
    });

    try {
      bool isConnected = await PrinterService.instance.checkPrinterConnection();
      if (!isConnected) {
        final prefs = await SharedPreferences.getInstance();
        final String? savedMac = prefs.getString("printer_mac");
        if (savedMac != null) {
          isConnected = await PrinterService.instance.connect(savedMac);
        }
        if (!isConnected) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Printer not connected.')));
          return;
        }
      }

      final List<Map<String, String>> collectionData = [];
      int totalAmount = 0;
      int chequeCount = 0;
      int cashCount = 0;
      int totalChequeAmt = 0;
      int totalCashAmt = 0;

      for (final receipt in _loanCollectionData!.receipts) {
        final matchingSummary = (_loanCollectionData?.summary ?? []).firstWhere(
          (s) => s.loanId == receipt.loanId,
          orElse: () => Summary(
            name: '',
            loanId: 0,
            totalAmount: 0,
            totalCashAmt: 0,
            totalChequeAmt: 0,
            payDate: '',
            payTime: '',
            uid: null,
            cashCount: '0',
            chequeCount: '0',
          ),
        );

        collectionData.add({
          "id": "${receipt.loanId}-${receipt.name.isNotEmpty ? receipt.name : matchingSummary.name}",
          "receipt": receipt.receiptNo.toString(),
          "type": receipt.payType == 1 ? "CHQ" : "CASH",
          "amount": receipt.amount.toString(),
        });

        totalAmount += receipt.amount;
        if (receipt.payType == 1) {
          chequeCount++;
          totalChequeAmt += receipt.amount;
        } else {
          cashCount++;
          totalCashAmt += receipt.amount;
        }
      }

      await PrinterService.instance.printCombinedCollectionReport(
        reportType: "Loan Collection",
        date: DateFormat('dd/MM/yyyy').format(_selectedDate),
        totalAmount: totalAmount.toString(),
        totalReceipts: _loanCollectionData!.receipts.length.toString(),
        payTypeSummary: "Mixed",
        chequeCount: chequeCount.toString(),
        cashCount: cashCount.toString(),
        chequeAmount: totalChequeAmt.toString(),
        cashAmount: totalCashAmt.toString(),
        collectionData: collectionData,
        agentName: _agentName, // ✅ pass agent name here
      );
    } catch (e) {
      debugPrint("❌ Print error: $e");
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Printing failed: $e')));
    } finally {
      await PrinterService.instance.disconnect();
      setState(() {
        _isPrinting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    double fontSize(double value) => value * (screenWidth / 400);

    final List<Receipt> receipts = _loanCollectionData?.receipts ?? [];
    final int calculatedTotalAmount =
        receipts.fold(0, (sum, item) => sum + item.amount);

    int chequeCount = 0;
    int cashCount = 0;
    int totalChequeAmt = 0;
    int totalCashAmt = 0;
    if (_loanCollectionData != null) {
      chequeCount = receipts.where((r) => r.payType == 1).length;
      cashCount = receipts.where((r) => r.payType != 1).length;
      totalChequeAmt =
          receipts.where((r) => r.payType == 1).fold(0, (sum, r) => sum + r.amount);
      totalCashAmt =
          receipts.where((r) => r.payType != 1).fold(0, (sum, r) => sum + r.amount);
    }

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back, color: primaryColor),
          ),
          title: Text(
            "Loan Collection Report",
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w600,
              fontSize: fontSize(18),
              color: primaryColor,
            ),
          ),
        ),
        body: Padding(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date selector + total
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _selectDate(context),
                    child: Container(
                      width: screenWidth * 0.35,
                      height: 45,
                      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.03),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black54),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        DateFormat('dd-MM-yyyy').format(_selectedDate),
                        style: GoogleFonts.nunito(
                          fontSize: fontSize(14),
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.05),
                  Text(
                    "TOTAL : $calculatedTotalAmount",
                    style: GoogleFonts.nunito(
                      fontSize: fontSize(15),
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              // Report List
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                    : _noRecordFound
                        ? Center(
                            child: Text(
                              "No record found.",
                              style: GoogleFonts.nunito(fontSize: fontSize(14), color: Colors.black54),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.builder(
                            itemCount: receipts.length,
                            itemBuilder: (context, index) {
                              final item = receipts[index];
                              final matchingSummary =
                                  (_loanCollectionData?.summary ?? []).firstWhere(
                                (s) => s.loanId == item.loanId,
                                orElse: () => Summary(
                                  name: '',
                                  loanId: 0,
                                  totalAmount: 0,
                                  totalCashAmt: 0,
                                  totalChequeAmt: 0,
                                  payDate: '',
                                  payTime: '',
                                  uid: null,
                                  cashCount: '0',
                                  chequeCount: '0',
                                ),
                              );

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: EdgeInsets.all(screenWidth * 0.04),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.black26),
                                  borderRadius: BorderRadius.circular(10),
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 3,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: screenWidth * 0.04,
                                            vertical: screenWidth * 0.015,
                                          ),
                                          decoration: BoxDecoration(
                                            color: primaryColor,
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            "${item.loanId}-${item.name.isNotEmpty ? item.name : matchingSummary.name}",
                                            style: GoogleFonts.nunito(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: fontSize(13),
                                            ),
                                          ),
                                        ),
                                        Text(
                                          matchingSummary.payTime,
                                          style: GoogleFonts.nunito(
                                            fontSize: fontSize(12),
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _detailColumn(
                                          "Date",
                                          DateFormat('dd-MM-yyyy').format(DateTime.parse(item.payDate)),
                                          fontSize,
                                        ),
                                        _detailColumn("Receipt", item.receiptNo.toString(), fontSize),
                                        _detailColumn("Pay Type", item.payType == 1 ? "Cheque" : "Cash", fontSize),
                                        _detailColumn("Amount", item.amount.toString(), fontSize),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
              const SizedBox(height: 10),
              // Summary
              if (_loanCollectionData != null) ...[
                Text(
                  "CHEQUE : $chequeCount      CHEQUE AMT : $totalChequeAmt",
                  style: GoogleFonts.nunito(fontSize: fontSize(14)),
                ),
                Text(
                  "CASH : $cashCount      CASH AMT : $totalCashAmt",
                  style: GoogleFonts.nunito(fontSize: fontSize(14)),
                ),
              ],
              const SizedBox(height: 20),
              // Buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: EdgeInsets.symmetric(vertical: screenWidth * 0.035),
                      ),
                      onPressed: _isLoading ? null : fetchLoanData,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              "GET REPORT",
                              style: GoogleFonts.nunito(
                                fontSize: fontSize(14),
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.04),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: EdgeInsets.symmetric(vertical: screenWidth * 0.035),
                      ),
                      onPressed: (_isPrinting || _loanCollectionData == null || _loanCollectionData!.receipts.isEmpty)
                          ? null
                          : _printAllCards,
                      child: _isPrinting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              "GET PRINT",
                              style: GoogleFonts.nunito(
                                fontSize: fontSize(14),
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailColumn(String label, String value, double Function(double) fontSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            color: const Color(0xFF1A237E),
            fontWeight: FontWeight.w600,
            fontSize: fontSize(13),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            color: Colors.black87,
            fontSize: fontSize(12),
          ),
        ),
      ],
    );
  }
}
