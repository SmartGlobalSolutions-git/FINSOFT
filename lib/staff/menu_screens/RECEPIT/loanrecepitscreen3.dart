import 'dart:convert';
import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/loanrecepitscreen1.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Loanrecepitscreen3 extends StatefulWidget {
  final List<Map<String, dynamic>> selectedLoans;

  const Loanrecepitscreen3({super.key, required this.selectedLoans});

  @override
  State<Loanrecepitscreen3> createState() => _Loanrecepitscreen3State();
}

class _Loanrecepitscreen3State extends State<Loanrecepitscreen3> {
  final TextEditingController remarksController = TextEditingController();
  int payTypeId = 2;
  String payTypeName = "CASH";
  bool _isLoading = false;
  bool _isFetchingPayTypes = true;
  bool _isSaved = false;
  List<Map<String, dynamic>> _payTypes = [];
  final List<Map<String, dynamic>> _savedReceipts = [];
  int? _uid;
  String _cid = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _token = '';
  String _defAcc = '';
  String _bid = '';

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences().then((_) => _fetchPayTypes());
  }

  @override
  void dispose() {
    remarksController.dispose();
    super.dispose();
  }

  Future<void> _loadSharedPreferences() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      setState(() {
        _cid = prefs.getString('cid') ?? '';
        _lt = prefs.getString('lt') ?? '';
        _ln = prefs.getString('ln') ?? '';
        _deviceId = prefs.getString('device_id') ?? '';
        _token = prefs.getString('token') ?? '';
        _uid = prefs.getInt('uid');
        final userDataString = prefs.getString('user_data');
        if (userDataString != null && userDataString.isNotEmpty) {
          final userData = json.decode(userDataString);
          _defAcc = userData['def_acc']?.toString() ?? '';
          _bid = userData['bid']?.toString() ?? '';
        }
      });
    } catch (e) {
      debugPrint('Error loading SharedPreferences: $e');
    }
  }

  Future<void> _fetchPayTypes() async {
  try {
    const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
    final response = await http.post(
      Uri.parse(apiUrl),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'type': '116',
        'lt': _lt,
        'ln': _ln,
        'device_id': _deviceId,
        'token': _token,
        'cid': _cid,
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print("paytype:$data");


      // ✅ Correct success check
      if (data['error'] == false && data['subscriber'] != null) {
        final list = data['subscriber']['data'];

        if (!mounted) return;
        setState(() {
          _payTypes = List<Map<String, dynamic>>.from(list);

          payTypeId = _payTypes.first['id'];
          payTypeName = _payTypes.first['name'];

          _isFetchingPayTypes = false;
        });
      } else {
        throw Exception("API returned error: ${data['error_msg']}");
      }
    }
  } catch (e) {
    if (!mounted) return;
    setState(() {
      _payTypes = [
        {"id": 1, "name": "CASH"},
        {"id": 2, "name": "CHEQUE"},
        {"id": 3, "name": "UPI"},
      ];
      payTypeId = 1;
      payTypeName = "CASH";
      _isFetchingPayTypes = false;
    });
  }
}
 Future<void> _saveReceiptData() async {
  if (_uid == null) return;
  if (!mounted) return;

  setState(() => _isLoading = true);
  _savedReceipts.clear();
  const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';

  try {
    for (var item in widget.selectedLoans) {
      final loan = item['loan'] as Map<String, dynamic>;
      final amount = item['amount'] as String;
      final balanceAmount = item['balance_amount']?.toString() ?? amount;

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '110',
          'lt': _lt,
          'ln': _ln,
          'device_id': _deviceId,
          'token': _token,
          'cid': _cid,
          'bid': _bid,
          'amount': amount,
          'bal_amt': balanceAmount,
          'pay_type': payTypeId.toString(),
          'uid': _uid.toString(),
          'pay_acc': _defAcc,
          'loan_id': loan['loan_id'].toString(),
          'remark': remarksController.text.isNotEmpty
              ? remarksController.text
              : 'Payment Received',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("save:$data");
        if (data['status'] == 'success') {
          _savedReceipts.add(data['receipt_data']);
        }
      }
    }

    if (!mounted) return;

    setState(() => _isSaved = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_savedReceipts.length} receipt(s) saved successfully'),
        backgroundColor: Colors.green,
      ),
    );

    // NEW: After SAVE → Go directly to Loanrecepitscreen1
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Loanrecepitscreen1()),
      (route) => false,
    );

  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}
  Future<void> _printReceipts() async {
    final printerService = PrinterService.instance;

    for (var i = 0; i < _savedReceipts.length; i++) {
      final receipt = _savedReceipts[i];
      final loan = widget.selectedLoans[i]['loan'] as Map<String, dynamic>;
      final amount = widget.selectedLoans[i]['amount'] as String;

      final receiptNo = receipt['receipt_id']?.toString() ?? 'N/A';
      final loanId =
          receipt['loan_id']?.toString() ??
          loan['loan_id']?.toString() ??
          'N/A';
      final customerName =
          receipt['customer_name']?.toString() ??
          loan['customer_name'] ??
          'N/A';
      final groupName =
          receipt['group_name']?.toString() ?? loan['group_name'] ?? 'N/A';
      final receiptAmount = receipt['amount']?.toString() ?? amount;
      final balanceAmount = receipt['bal_amt']?.toString() ?? '0';

      final Map<String, String> loanRow = {
        "loan": loanId.toString(),
        "group": groupName.toString(),
        "name": customerName.toString(),
        "amt": receiptAmount.toString(),
      };

      await printerService.printLoanReceipt(
        customerName: customerName,
        receiptNo: receiptNo,
        loanId: loanId,
        groupName: groupName,
        payType: payTypeName,
        total: receiptAmount,
        balanceAmount: balanceAmount,
        remarks: remarksController.text.isNotEmpty
            ? remarksController.text
            : '',
        loanData: [loanRow],
        ticketExt: '',
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Printing ${_savedReceipts.length} receipt(s)'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

 Future<void> _saveAndPrint() async {
  if (!_isSaved) await _saveReceiptData();
  if (_isSaved && _savedReceipts.isNotEmpty) await _printReceipts();

  // NEW: After Save & Print → Go to Loanrecepitscreen1
  if (mounted) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Loanrecepitscreen1()),
      (route) => false,
    );
  }
}
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final todayDate = DateFormat("dd-MM-yyyy").format(DateTime.now());

    final List<Map<String, String>> loanRows = widget.selectedLoans.map((item) {
      final loan = item['loan'] as Map<String, dynamic>;
      final amount = item['amount'] as String;
      return {
        "loan": loan['loan_id'].toString(),
        "group": loan['group_name']?.toString() ?? 'N/A',
        "name": loan['customer_name']?.toString() ?? 'N/A',
        "amt": amount,
      };
    }).toList();

    double total = loanRows.fold(
      0,
      (sum, item) => sum + (double.tryParse(item["amt"] ?? "0") ?? 0),
    );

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
          "Loan Receipt",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.015,
        ),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(width * 0.05),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 6,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            todayDate,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.bold,
                              fontSize: width * 0.045,
                              color: const Color(0xff1A237E),
                            ),
                          ),
                          SizedBox(height: height * 0.015),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _headerText("Loan ID", width),
                              _headerText("Group Name", width),
                              _headerText("Name", width),
                              _headerText("Amount", width),
                            ],
                          ),
                          SizedBox(height: height * 0.01),
                          for (var row in loanRows)
                            _buildRow(
                              row["loan"]!,
                              row["group"]!,
                              row["name"]!,
                              row["amt"]!,
                              width,
                            ),
                          Divider(thickness: 1, height: height * 0.03),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                "Total Amt  ",
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.045,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                total.toStringAsFixed(0),
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.045,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xff1A237E),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.025),
                          Row(
                            children: [
                              Text(
                                "Pay Type:",
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.04,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: width * 0.02),
                              _isFetchingPayTypes
                                  ? SizedBox(
                                      width: width * 0.03,
                                      height: width * 0.03,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : DropdownButton<int>(
                                      value: payTypeId,
                                      items: _payTypes
                                          .map(
                                            (e) => DropdownMenuItem<int>(
                                              value: e['id'] as int,
                                              child: Text(
                                                e['name']?.toString() ?? '',
                                                style: GoogleFonts.nunito(),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          payTypeId = val!;
                                          payTypeName = _payTypes.firstWhere(
                                            (e) => e['id'] == val,
                                          )['name'];
                                        });
                                      },
                                    ),
                            ],
                          ),
                          SizedBox(height: height * 0.025),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Remarks:",
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.04,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: width * 0.03),
                              Expanded(
                                child: TextField(
                                  controller: remarksController,
                                  maxLines: 2,
                                  autofocus: false,
                                  enabled: !_isSaved,
                                  keyboardType: TextInputType.multiline,
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.all(
                                      width * 0.03,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _actionButton(
                  _isSaved ? "Saved" : "Save",
                  Colors.white,
                  const Color(0xff704398),
                  width,
                  height,
                  onTap: _isLoading || _isSaved ? null : _saveReceiptData,
                ),
                _actionButton(
                  "Save & Print",
                  const Color(0xff704398),
                  Colors.white,
                  width,
                  height,
                  onTap: _isLoading ? null : _saveAndPrint,
                ),
              ],
            ),
            if (_isLoading)
              Padding(
                padding: EdgeInsets.only(top: height * 0.02),
                child: const CircularProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerText(String text, double width) => Expanded(
    child: Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: width * 0.04,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _buildRow(
    String loan,
    String group,
    String name,
    String amt,
    double width,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: width * 0.015),
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: Text(
                loan,
                style: GoogleFonts.nunito(fontSize: width * 0.035),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                group,
                style: GoogleFonts.nunito(fontSize: width * 0.035),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                name,
                style: GoogleFonts.nunito(fontSize: width * 0.035),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                amt,
                style: GoogleFonts.nunito(fontSize: width * 0.035),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    String text,
    Color bgColor,
    Color txtColor,
    double width,
    double height, {
    required VoidCallback? onTap,
  }) {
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
          child: Text(
            text,
            style: GoogleFonts.nunito(
              color: onTap == null ? Colors.white : txtColor,
              fontWeight: FontWeight.bold,
              fontSize: width * 0.035,
            ),
          ),
        ),
      ),
    );
  }
}
