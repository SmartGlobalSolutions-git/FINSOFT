import 'dart:convert';
import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/chitrecepitscreen1.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../loginscreen.dart';

class chitrecipt3 extends StatefulWidget {
  final List<Map<String, dynamic>> selectedCustomers;

  const chitrecipt3({super.key, required this.selectedCustomers});

  @override
  State<chitrecipt3> createState() => _chitrecipt3State();
}

class _chitrecipt3State extends State<chitrecipt3> {
  final TextEditingController remarksController = TextEditingController();

  String payType = "CASH";
  String payTypeId = "2";
  bool _isLoading = false;
  bool _isFetchingPayTypes = true;
  bool _isSaved = false;

  List<Map<String, dynamic>> _payTypes = [];
  final List<Map<String, dynamic>> _savedReceipts = [];

  String _uid = '', _cid = '', _lt = '', _ln = '', _deviceId = '', _token = '';
  String _agentName = '', _defAcc = '', _bid = '';

  @override
  void initState() {
    super.initState();
    _loadLoginData();
  }

  @override
  void dispose() {
    remarksController.dispose();
    super.dispose();
  }

  Future<void> _loadLoginData() async {
    try {
      final uidValue = await AuthService.getUid();
      _uid = uidValue?.toString() ?? '';
      _cid = await AuthService.getCid() ?? '';
      _lt = await AuthService.getLt() ?? '';
      _ln = await AuthService.getLn() ?? '';
      _deviceId = await AuthService.getDeviceId() ?? '';
      _token = await AuthService.getToken() ?? '';

      final userData = await AuthService.getUserData();
      _agentName = userData?['name']?.toString() ?? '';
      _defAcc = userData?['def_acc']?.toString() ?? '';
      _bid = userData?['bid']?.toString() ?? '';

      if (mounted) await _fetchPayTypes();
    } catch (e) {
      debugPrint("Error loading login data: $e");
    }
  }

  Future<void> _fetchPayTypes() async {
    if (_cid.isEmpty) return;

    if (mounted) setState(() => _isFetchingPayTypes = true);

    try {
      const apiUrl = 'https://chitsoft.in/wapp/api/chit_api/';
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': '80',
          'cid': _cid,
          'lt': _lt,
          'ln': _ln,
          'device_id': _deviceId,
          'token': _token,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true && data['data'] != null) {
          if (mounted) {
            setState(() {
              _payTypes = List<Map<String, dynamic>>.from(data['data']);
              if (_payTypes.isNotEmpty) {
                payType = _payTypes.first['name']?.toString() ?? 'CASH';
                payTypeId = _payTypes.first['id']?.toString() ?? '2';
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching pay types: $e");
    } finally {
      if (mounted) setState(() => _isFetchingPayTypes = false);
    }
  }

  Future<void> _saveReceiptData() async {
    if (_uid.isEmpty || !mounted) return;

    setState(() {
      _isLoading = true;
      _isSaved = false;
    });

    const apiUrl = 'https://chitsoft.in/wapp/api/chit_api/';
    _savedReceipts.clear();

    try {
      for (var item in widget.selectedCustomers) {
        final amount = (item['amount'] ?? 0).toString();

        final customer = item['customer'] as Map<String, dynamic>?;
        final customerName = customer?['subscriber_name']?.toString() ?? '';
        final chitId = customer?['chit_id']?.toString() ?? '';

        final response = await http.post(
          Uri.parse(apiUrl),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'type': '32',
            'lt': _lt,
            'ln': _ln,
            'device_id': _deviceId,
            'token': _token,
            'cid': _cid,
            'bid': _bid,
            'amount': amount,
            'pay_type': payTypeId,
            'uid': _uid,
            'chit_id': chitId,
            'customer_name': customerName,
            'pay_acc': _defAcc,
            'remarks': remarksController.text,
          },
        );

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);
          if (responseData['status'] == 'success' &&
              responseData['receipt_data'] != null) {
            _savedReceipts
                .add(Map<String, dynamic>.from(responseData['receipt_data']));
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
    } catch (e) {
      debugPrint('Error saving receipts: $e');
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
      final customer =
      widget.selectedCustomers[i]['customer'] as Map<String, dynamic>?;

      if (customer == null) continue;

      await printerService.printChitReceipt(
        customerName: customer['subscriber_name']?.toString() ?? '',
        receiptNo: receipt['receipt_id']?.toString() ?? 'N/A',
        chitId: receipt['chit_id']?.toString() ?? 'N/A',
        groupName: customer['group_name']?.toString() ?? '',
        ticketExt: receipt['ticket_ext']?.toString() ?? '',
        ticketNo: receipt['ticket_no']?.toString() ?? '',
        ticketQty: receipt['ticket_qty']?.toString() ?? '',
        payType: payType,
        total: receipt['amount']?.toString() ?? '0',
        balanceAmount: receipt['bal_amt']?.toString() ?? '0',
        remarks: remarksController.text,
        chitData: [],
        agentName: _agentName,
        isReprint: false,
        pbalamt: receipt['p_bal_amt']?.toString() ?? '0',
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
    if (_savedReceipts.isNotEmpty) await _printReceipts();
    if (mounted) _navigateToChitReceiptScreen1();
  }

  void _navigateToChitReceiptScreen1() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => recipt1()),
          (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final todayDate = DateFormat("dd-MM-yyyy").format(DateTime.now());

    final chitRows = widget.selectedCustomers.map((item) {
      final customer = item['customer'] as Map<String, dynamic>?;
      return {
        "chit": customer?['chit_id']?.toString() ?? '',
        "group": customer?['group_name']?.toString() ?? '',
        "name": customer?['subscriber_name']?.toString() ?? '',
        "amt": item['amount']?.toString() ?? '0',
      };
    }).toList();

    double total = chitRows.fold(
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
        title: Text("Chit Receipt",
            style: GoogleFonts.nunito(
                color: const Color(0xff1A237E), fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                    horizontal: width * 0.04, vertical: height * 0.015),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(width * 0.05),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 6,
                              spreadRadius: 2),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(todayDate,
                              style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.bold,
                                  fontSize: width * 0.045,
                                  color: const Color(0xff1A237E))),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: const [
                              Expanded(child: Center(child: Text("Chit ID"))),
                              Expanded(child: Center(child: Text("Group"))),
                              Expanded(child: Center(child: Text("Name"))),
                              Expanded(child: Center(child: Text("Amount"))),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: chitRows.length,
                            itemBuilder: (context, index) {
                              final row = chitRows[index];
                              return Padding(
                                padding:
                                EdgeInsets.symmetric(vertical: width * 0.015),
                                child: Row(
                                  children: [
                                    Expanded(
                                        child: Center(
                                            child: Text(row["chit"]!,
                                                overflow:
                                                TextOverflow.ellipsis))),
                                    Expanded(
                                        child: Center(
                                            child: Text(row["group"]!,
                                                overflow:
                                                TextOverflow.ellipsis))),
                                    Expanded(
                                        child: Center(
                                            child: Text(row["name"]!,
                                                overflow:
                                                TextOverflow.ellipsis))),
                                    Expanded(
                                        child: Center(
                                            child: Text(row["amt"]!,
                                                overflow:
                                                TextOverflow.ellipsis))),
                                  ],
                                ),
                              );
                            },
                          ),
                          Divider(thickness: 1, height: height * 0.03),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              "Total Amt  ${total.toStringAsFixed(0)}",
                              style: GoogleFonts.nunito(
                                  fontSize: width * 0.045,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xff1A237E)),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Text("Pay Type:",
                                  style: GoogleFonts.nunito(
                                      fontSize: width * 0.04,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 10),
                              _isFetchingPayTypes
                                  ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2))
                                  : DropdownButton<String>(
                                value: payType,
                                items: _payTypes
                                    .map((e) => DropdownMenuItem<String>(
                                  value: e['name']?.toString() ?? '',
                                  child: Text(
                                    e['name']?.toString() ?? '',
                                    style: GoogleFonts.nunito(),
                                  ),
                                ))
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      payType = val;
                                      payTypeId = _payTypes
                                          .firstWhere((p) =>
                                      p['name'].toString() == val)['id']
                                          .toString();
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Remarks:",
                                  style: GoogleFonts.nunito(
                                      fontSize: width * 0.04,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: remarksController,
                                  maxLines: 2,
                                  enabled: true, // ✅ Always editable
                                  textCapitalization:
                                  TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                    hintText: "Enter remarks here...",
                                    border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8)),
                                    contentPadding:
                                    EdgeInsets.all(width * 0.03),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(color: Colors.orange),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(
                    _isSaved ? "Saved" : "Save",
                    Colors.white,
                    Colors.orange,
                    width,
                    height,
                    onTap: _isLoading ? null : _saveReceiptData,
                  ),
                  _actionButton("Save & Print", Colors.orange, Colors.white,
                      width, height,
                      onTap: _isLoading ? null : _saveAndPrint),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(String text, Color bgColor, Color txtColor, double width,
      double height,
      {required VoidCallback? onTap}) {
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
                fontSize: width * 0.035),
          ),
        ),
      ),
    );
  }
}