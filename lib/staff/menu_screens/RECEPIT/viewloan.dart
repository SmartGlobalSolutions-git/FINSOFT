import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import 'package:microfinsoft_flutter/staff/loginscreen.dart'; // AuthService for saved login values
import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:shared_preferences/shared_preferences.dart'; // For printer MAC

// ---------------------- MODEL ----------------------
class LoanReceipt {
  final int receiptId;
  final String date;
  final String name;
  final String mobile;
  final String address;
  final double amount;
  final int loanId;
  final int payType;
  final String remarks;
  final String balance; // <-- New field
  final String? groupName; // <-- New optional field

  LoanReceipt({
    required this.receiptId,
    required this.date,
    required this.name,
    required this.mobile,
    required this.address,
    required this.amount,
    required this.loanId,
    required this.payType,
    required this.remarks,
    required this.balance, // <-- include here
    this.groupName, // <-- include here
  });

  factory LoanReceipt.fromJson(Map<String, dynamic> json) {
    return LoanReceipt(
      receiptId: json['receipt_id'] ?? 0,
      date: json['date'] ?? '',
      name: (json['name'] ?? '').trim().isEmpty ? 'N/A' : json['name'],
      mobile: (json['mobile'] ?? '').trim().isEmpty ? 'N/A' : json['mobile'],
      address: (json['address'] ?? '').trim().isEmpty ? 'N/A' : json['address'],
      amount: (json['amount'] ?? 0).toDouble(),
      loanId: json['loan_id'] ?? 0,
      payType: json['pay_type'] ?? 0,
      remarks: json['remarks'] ?? '',
      balance: json['balance'] == null || json['balance'].toString().trim().isEmpty
          ? ''
          : json['balance'].toString(), // <-- handle null as blank
    );
  }
}

// ---------------------- MAIN SCREEN ----------------------
class ViewLoanScreen extends StatefulWidget {
  const ViewLoanScreen({super.key});

  @override
  State<ViewLoanScreen> createState() => _ViewLoanScreenState();
}

class _ViewLoanScreenState extends State<ViewLoanScreen> {
  List<LoanReceipt> _allReceipts = [];
  List<LoanReceipt> _filteredReceipts = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  Map<int, String> _payTypeMap = {}; // Map for pay types

  // API Config
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  static const String typeLoan = '112'; // Loan receipt type
  static const String typePay = '116'; // Pay type dropdown

  @override
  void initState() {
    super.initState();
    _fetchPayTypes();
    _searchController.addListener(_filterReceipts);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

 Future<void> _fetchPayTypes() async {
  try {
    final cid = await AuthService.getCid() ?? '';
    final lt = await AuthService.getLt() ?? '';
    final ln = await AuthService.getLn() ?? '';
    final deviceId = await AuthService.getDeviceId() ?? '';
    final uid = (await AuthService.getUid())?.toString() ?? '';

    final Map<String, String> body = {
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'uid': uid,
      'type': typePay, 
    };

    final response = await http.post(Uri.parse(apiUrl), body: body);

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);

      // NEW RESPONSE FORMAT CHECK
      if (jsonResponse['error'] == false) {
        List<dynamic> data = jsonResponse['subscriber']['data'];

        setState(() {
          _payTypeMap = { for (var item in data) item['id']: item['name'] };
        });

        _fetchLoanReceipts();
      } else {
        _showErrorSnackbar('PayType Error: ${jsonResponse['error_msg']}');
      }
    } else {
      _showErrorSnackbar('Server Error: ${response.statusCode}');
    }
  } catch (e) {
    _showErrorSnackbar('Failed to fetch pay types. Error: $e');
  }
}


  Future<void> _fetchLoanReceipts() async {
    setState(() {
      _isLoading = true;
      _allReceipts = [];
      _filteredReceipts = [];
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());

      final Map<String, String> body = {
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'uid': uid,
        'type': typeLoan,
        'date': todayDate,
      };

      final response = await http.post(Uri.parse(apiUrl), body: body);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
       print( "view: $jsonResponse");
        if (jsonResponse['status'] == true) {
          List<dynamic> data = jsonResponse['data'];
          setState(() {
            _allReceipts = data.map((item) => LoanReceipt.fromJson(item)).toList();
            _filteredReceipts = _allReceipts;
          });
        } else {
          _showErrorSnackbar('Error: ${jsonResponse['message']}');
        }
      } else {
        _showErrorSnackbar('Server Error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackbar('Failed to fetch data. Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterReceipts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredReceipts = _allReceipts.where((item) {
        final isMatchByLoanId = item.loanId.toString().contains(query);
        final isMatchByName = item.name.toLowerCase().contains(query);
        return isMatchByLoanId || isMatchByName;
      }).toList();
    });
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  String getPayTypeName(int payTypeId) {
    return _payTypeMap[payTypeId] ?? payTypeId.toString();
  }

  // ---------------------- UI ----------------------
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Loan Receipt Report",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by Loan ID or Name",
                hintStyle: GoogleFonts.nunito(),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xff1A237E)),
              ),
            ),
            SizedBox(height: height * 0.02),

            // List
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xff1A237E)))
                  : _filteredReceipts.isEmpty
                      ? Center(
                          child: Text(
                            "No loan receipts found",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(fontSize: width * 0.045, color: Colors.grey[600]),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredReceipts.length,
                          itemBuilder: (context, index) {
                            var item = _filteredReceipts[index];
                            return Card(
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side: const BorderSide(color: Colors.black, width: 1),
                              ),
                              margin: EdgeInsets.only(bottom: height * 0.015),
                              child: Padding(
                                padding: EdgeInsets.all(width * 0.04),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.receipt_long, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Receipt ID: ${item.receiptId}", style: GoogleFonts.nunito(fontSize: width * 0.04, color: Colors.black)),
                                      ],
                                    ),
                                    SizedBox(height: height * 0.005),
                                    Row(
                                      children: [
                                        Icon(Icons.person, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Name : ${item.name}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_month, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Date : ${item.date}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.phone_android, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Mobile : ${item.mobile}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Address : ${item.address}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.attach_money, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Amount : ₹${item.amount}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.account_balance, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Balance : ${item.balance}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.payment, color: const Color(0xff1A237E), size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Pay Type : ${getPayTypeName(item.payType)}", style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                      ],
                                    ),
                                    SizedBox(height: height * 0.01),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => LoanReceiptDetailScreen(receipt: item, payTypeMap: _payTypeMap),
                                            ),
                                          );
                                        },
                                        child: Text("View Full Detail »", style: GoogleFonts.nunito(color: const Color(0xff1A237E), decoration: TextDecoration.underline)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------- DETAIL SCREEN ----------------------
class LoanReceiptDetailScreen extends StatefulWidget {
  final LoanReceipt receipt;
  final Map<int, String> payTypeMap;
  const LoanReceiptDetailScreen({super.key, required this.receipt, required this.payTypeMap});

  @override
  State<LoanReceiptDetailScreen> createState() => _LoanReceiptDetailScreenState();
}

class _LoanReceiptDetailScreenState extends State<LoanReceiptDetailScreen> {
  bool _isPrinting = false;

  Future<void> _printReceipt() async {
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
            const SnackBar(content: Text('Printer not connected. Please check connection.')),
          );
          return;
        }
      }

      final loanRow = {
        "loan": widget.receipt.loanId.toString(),
        "name": widget.receipt.name,
        "amt": widget.receipt.amount.toString(),
      };

      bool printSuccess = await PrinterService.instance.printLoanReceipt(
        customerName: widget.receipt.name,
        receiptNo: widget.receipt.receiptId.toString(),
        loanId: widget.receipt.loanId.toString(),
        groupName: widget.receipt.groupName ?? 'N/A',
        payType: widget.payTypeMap[widget.receipt.payType] ?? widget.receipt.payType.toString(),
        total: widget.receipt.amount.toString(),
        balanceAmount: widget.receipt.balance, // <-- pass actual balance
        remarks: widget.receipt.remarks,
        loanData: [loanRow],
        ticketExt: '',
      );

      if (printSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt printed successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to print receipt')),
        );
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Printing failed: $e')),
      );
    } finally {
      await PrinterService.instance.disconnect();
      setState(() {
        _isPrinting = false;
      });
    }
  }

  Widget buildDetailRow(IconData icon, String title, String value, double width, double height) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.007),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xff1A237E), size: width * 0.05),
          SizedBox(width: width * 0.02),
          SizedBox(
            width: width * 0.25,
            child: Text(title, style: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: width * 0.038, color: const Color(0xff1A237E))),
          ),
          Expanded(
            child: Text(value, style: GoogleFonts.nunito(fontSize: width * 0.038, color: Colors.black87)),
          ),
        ],
      ),
    );
  }

  String getPayTypeName(int payTypeId) {
    return widget.payTypeMap[payTypeId] ?? payTypeId.toString();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
            onPressed: () => Navigator.pop(context)),
        title: Text("Loan Receipt Detail", style: GoogleFonts.nunito(color: const Color(0xff1A237E), fontSize: width * 0.050)),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Card(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: Colors.black54, width: 1)),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildDetailRow(Icons.receipt_long, "Receipt ID", widget.receipt.receiptId.toString(), width, height),
                buildDetailRow(Icons.person, "Name", widget.receipt.name, width, height),
                buildDetailRow(Icons.phone_android, "Mobile", widget.receipt.mobile, width, height),
                buildDetailRow(Icons.location_on, "Address", widget.receipt.address, width, height),
                buildDetailRow(Icons.calendar_month, "Date", widget.receipt.date, width, height),
                buildDetailRow(Icons.attach_money, "Amount", '₹${widget.receipt.amount}', width, height),
                buildDetailRow(Icons.account_balance, "Balance", widget.receipt.balance, width, height), // <-- balance
                buildDetailRow(Icons.account_balance_wallet, "Loan ID", widget.receipt.loanId.toString(), width, height),
                buildDetailRow(Icons.payment, "Pay Type", getPayTypeName(widget.receipt.payType), width, height),
                buildDetailRow(Icons.note, "Remarks", widget.receipt.remarks, width, height),
                SizedBox(height:50),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _actionButton(
                      _isPrinting ? "Printing..." : "Print", 
                      Colors.orange, 
                      Colors.white, 
                      width, 
                      height, 
                      onTap: _isPrinting ? null : _printReceipt
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _actionButton(String text, Color bgColor, Color txtColor, double width, double height, {required VoidCallback? onTap}) {
  return InkWell(
    onTap: onTap,
    child: Container(
      width: width * 0.43,
      height: height * 0.06,
      decoration: BoxDecoration(
        color: onTap == null ? Colors.grey : bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xff1A237E)),
      ),
      child: Center(
          child: Text(text,
              style: GoogleFonts.nunito(
                  color: onTap == null ? Colors.white : txtColor,
                  fontWeight: FontWeight.bold,
                  fontSize: width * 0.035))),
    ),
  );
}
