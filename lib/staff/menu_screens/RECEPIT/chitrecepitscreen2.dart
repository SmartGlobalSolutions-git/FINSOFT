import 'dart:convert';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/chitrecepitscreen3.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ReceiptScreen2 extends StatefulWidget {
  final String searchType;
  final String searchValue;

  const ReceiptScreen2({
    super.key,
    required this.searchType,
    required this.searchValue,
  });

  @override
  State<ReceiptScreen2> createState() => _ReceiptScreen2State();
}

class _ReceiptScreen2State extends State<ReceiptScreen2> {
  List<dynamic> _customerData = [];
  bool _isLoading = true;
  String? _errorMessage;
  final Map<String, TextEditingController> _amountControllers = {};
  final Map<String, FocusNode> _focusNodes = {};

  String _cid = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _token = '';

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences().then((_) {
      _fetchCustomerDetails();
    });
  }

  Future<void> _loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      setState(() {
        final cidValue = prefs.get('cid');
        _cid = (cidValue is int)
            ? cidValue.toString()
            : (cidValue is String)
            ? cidValue
            : '21472147';

        final ltValue = prefs.get('lt');
        _lt = (ltValue is double)
            ? ltValue.toString()
            : (ltValue is String)
            ? ltValue
            : '122';

        final lnValue = prefs.get('ln');
        _ln = (lnValue is double)
            ? lnValue.toString()
            : (lnValue is String)
            ? lnValue
            : '123';

        final deviceIdValue = prefs.get('device_id');
        _deviceId = (deviceIdValue is String) ? deviceIdValue : '1234';

        final tokenValue = prefs.get('token');
        _token = (tokenValue is String) ? tokenValue : '145';
      });

      print('Loaded from SharedPreferences for Receipt Screen 2:');
      print('cid: $_cid, lt: $_lt, ln: $_ln, device_id: $_deviceId, token: $_token');
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        _cid = '21472147';
        _lt = '122';
        _ln = '123';
        _deviceId = '1234';
        _token = '145';
      });
    }
  }

  @override
  void dispose() {
    _amountControllers.forEach((key, controller) => controller.dispose());
    _focusNodes.forEach((key, focusNode) => focusNode.dispose());
    super.dispose();
  }

  Future<void> _fetchCustomerDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final Map<String, dynamic> body = {
      'type': '31',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
    };
    debugPrint('Request body: $body');

    if (widget.searchType == 'family_name') {
      body['sub_type'] = '2';
      body['family_name'] = widget.searchValue;
    } else {
      body['sub_type'] = '1';
      if (widget.searchType == 'chit_id') {
        body['chit_id'] = widget.searchValue;
      } else if (widget.searchType == 'name') {
        body['name'] = widget.searchValue;
      }
    }

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('$data');
        if (data['status'] == 'success' && data['data'] != null) {
          setState(() {
            _customerData = data['data'];
            _amountControllers.clear();
            _focusNodes.clear();

            for (var customer in _customerData) {
              final chitId = customer['chit_id'].toString();
              _amountControllers[chitId] = TextEditingController();
              _focusNodes[chitId] = FocusNode();
            }
          });
        } else {
          setState(() {
            _errorMessage = data['message'] ?? 'NO DATA';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'NO DATA';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
      print('Error fetching customer data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(
          "Chit Receipt",
          style: GoogleFonts.nunito(
            fontSize: width * 0.05,
            fontWeight: FontWeight.w600,
            color: const Color(0xff1A237E),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.015,
        ),
        child: Column(
          children: [
            if (_isLoading)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorMessage != null)
              Expanded(
                child: Center(
                  child: Text(_errorMessage!,
                      style: GoogleFonts.nunito(fontSize: 16)),
                ),
              )
            else if (_customerData.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      "NO DATA",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(fontSize: 16),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: _customerData.length,
                    itemBuilder: (context, index) {
                      final customer = _customerData[index];
                      final chitId = customer['chit_id'].toString();

                      _amountControllers.putIfAbsent(chitId, () => TextEditingController());
                      _focusNodes.putIfAbsent(chitId, () => FocusNode());

                      return _buildChitCard(
                        customer,
                        context,
                        _amountControllers[chitId]!,
                        _focusNodes[chitId]!,
                        index,
                      );
                    },
                  ),
                ),


            if (!_isLoading && _errorMessage == null && _customerData.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: height * 0.03, bottom: height * 0.02),
                child: Center(
                  child: SizedBox(
                    width: 130,
                    height: 40,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xff1A237E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      onPressed: () {
                        List<Map<String, dynamic>> selectedCustomers = [];

                        for (var customer in _customerData) {
                          final chitId = customer['chit_id'].toString();
                          final amountController = _amountControllers[chitId];
                          final enteredAmount = amountController?.text ?? '';

                          if (enteredAmount.isNotEmpty && enteredAmount != "0") {
                            selectedCustomers.add({
                              'customer': customer,
                              'amount': enteredAmount,
                            });
                            debugPrint("Selected customer: $customer");
                          }
                        }

                        if (selectedCustomers.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => chitrecipt3(
                                selectedCustomers: selectedCustomers,
                              ),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  "Please enter amount for at least one chit (amount should not be 0)."),
                            ),
                          );
                        }
                      },
                      child: Text(
                        "Next",
                        style: GoogleFonts.nunito(
                            color: Colors.white, fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChitCard(
      Map<String, dynamic> customer,
      BuildContext context,
      TextEditingController amountController,
      FocusNode focusNode,
      int index,
      ) {
    final width = MediaQuery.of(context).size.width;

    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !focusNode.hasFocus) {
          focusNode.requestFocus();
        }
      });
    }

    return Card(
      color: const Color(0xff1A237E),
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 5,
      child: Padding(
        padding: EdgeInsets.all(width * 0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "ID ${customer['chit_id'] ?? 'N/A'}",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.035,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xff1A237E),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "GR.N-${customer['group_name']?.toString() ?? 'N/A'}",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.035,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xff1A237E),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: width * 0.05),

            _buildLabelValueRow("Name", customer['subscriber_name'] ?? 'N/A'),

            SizedBox(height: width * 0.03),

            _buildLabelValueRow("Balance", customer['running_balance']?.toString() ?? 'N/A'),

            SizedBox(height: width * 0.04),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  "Amount",
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
                SizedBox(width: 12),
                Container(
                  width: 120,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: amountController,
                    focusNode: focusNode,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.045,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xff1A237E),
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      hintStyle: GoogleFonts.nunito(
                        color: Colors.grey.shade400,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildLabelValueRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white70,
            ),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

}