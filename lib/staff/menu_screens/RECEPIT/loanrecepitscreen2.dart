import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/loanrecepitscreen3.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Loanrecepitscreen2 extends StatefulWidget {
  final Map<String, dynamic> customerData;
  final String searchType;

  const Loanrecepitscreen2({
    super.key,
    required this.customerData,
    required this.searchType,
  });

  @override
  State<Loanrecepitscreen2> createState() => _Loanrecepitscreen2State();
}

class _Loanrecepitscreen2State extends State<Loanrecepitscreen2> {
  List<dynamic> _loanData = [];
  bool _isLoading = true;
  String? _errorMessage;
  final Map<String, TextEditingController> _amountControllers = {};
  final Map<String, FocusNode> _focusNodes = {}; // NEW: FocusNode map

  String _cid = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _token = '';

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences().then((_) {
      _fetchData();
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
            : '012';

        final lnValue = prefs.get('ln');
        _ln = (lnValue is double)
            ? lnValue.toString()
            : (lnValue is String)
            ? lnValue
            : '123';

        final deviceIdValue = prefs.get('device_id');
        _deviceId = (deviceIdValue is String) ? deviceIdValue : '7342';

        final tokenValue = prefs.get('token');
        _token = (tokenValue is String) ? tokenValue : 'srvaco47sr6qrisv';
      });

      print(
        'Loaded SharedPreferences: cid=$_cid, lt=$_lt, ln=$_ln, device_id=$_deviceId, token=$_token',
      );
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        _cid = '21472147';
        _lt = '012';
        _ln = '123';
        _deviceId = '7342';
        _token = 'srvaco47sr6qrisv';
      });
    }
  }


  @override
  void dispose() {
    _amountControllers.forEach((key, controller) => controller.dispose());
    _focusNodes.forEach(
      (key, focusNode) => focusNode.dispose(),
    ); // Dispose focus nodes
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final Map<String, dynamic> body = {
      'type': '111', // Changed from '33' to '111'
      'cid': _cid,
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
    };

    // Add search parameters based on search type
    if (widget.searchType == 'loan_id') {
      body['loan_id'] = widget.customerData['loan_id'].toString();
    } else if (widget.searchType == 'name') {
      // Changed from 'customer_name' to 'name' to match loanrecepitscreen1
      String customerName = '';
      if (widget.customerData.containsKey('customer_name')) {
        customerName = widget.customerData['customer_name'].toString();
      } else if (widget.customerData.containsKey('name')) {
        customerName = widget.customerData['name'].toString();
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage =
              "Missing customer name in data. Keys: ${widget.customerData.keys.join(', ')}";
        });
        return;
      }

      
      if (customerName.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Customer name is empty";
        });
        return;
      }
      body['customer_name'] = customerName;
    } else if (widget.searchType == 'family_name') {
      // Add handling for family/group name search
      String groupName = '';
      if (widget.customerData.containsKey('family_name')) {
        groupName = widget.customerData['family_name'].toString();
      } else if (widget.customerData.containsKey('group_name')) {
        groupName = widget.customerData['group_name'].toString();
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage =
              "Missing group name in data. Keys: ${widget.customerData.keys.join(', ')}";
        });
        return;
      }

      if (groupName.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = "Group name is empty";
        });
        return;
      }
      body['group_name'] = groupName;
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Search type not supported: ${widget.searchType}';
      });
      return;
    }

    print('API Request Body: $body');

    try {
      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'), // Changed URL
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('API Response: $data');

        if (data['status'] == true && data['data'] != null) {
          setState(() {
            _loanData = data['data'];
            _amountControllers.clear();
            _focusNodes.clear();

            for (int i = 0; i < _loanData.length; i++) {
              final loan = _loanData[i];
              final key = '${loan['loan_id']}_$i';
              _amountControllers[key] = TextEditingController();
              _focusNodes[key] = FocusNode(); // Initialize FocusNode
            }
          });
        } else {
          setState(() {
            _errorMessage = data['message'] ?? 'NO DATA';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Failed to load data: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error fetching data: $e';
      });
      print('Error fetching data: $e');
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
          "Loan Receipt",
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
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_errorMessage != null)
              Expanded(child: Center(child: Text(_errorMessage!)))
            else if (_loanData.isEmpty)
              const Expanded(child: Center(child: Text("No customers found.")))
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _loanData.length,
                  itemBuilder: (context, index) {
                    final loan = _loanData[index];
                    final key = '${loan['loan_id']}_$index';

                    _amountControllers.putIfAbsent(
                      key,
                      () => TextEditingController(),
                    );
                    _focusNodes.putIfAbsent(key, () => FocusNode());

                    return _buildChitCard(
                      loan,
                      context,
                      _amountControllers[key]!,
                      _focusNodes[key]!,
                      index,
                    );
                  },
                ),
              ),

            if (!_isLoading && _errorMessage == null && _loanData.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(
                  top: height * 0.03,
                  bottom: height * 0.02,
                ),
                child: Center(
                  child: SizedBox(
                    width: 130,
                    height: 40,
                    child: ElevatedButton(
                      onPressed: () {
                        List<Map<String, dynamic>> selectedLoans = [];

                        for (int i = 0; i < _loanData.length; i++) {
                          final loan = _loanData[i];
                          final key = '${loan['loan_id']}_$i';
                          final enteredAmount =
                              _amountControllers[key]?.text ?? '';

                          if (enteredAmount.isNotEmpty &&
                              enteredAmount != '0') {
                            selectedLoans.add({
                              'loan': loan,
                              'amount': enteredAmount,
                            });
                          }
                        }

                        if (selectedLoans.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => Loanrecepitscreen3(
                                selectedLoans: selectedLoans,
                              ),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Please enter amount for at least one loan (amount should not be 0).",
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                      ),
                      child: Ink(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFFBC5EBE), Color(0xFF6E4297)],
                          ),
                        ),
                        child: Center(
                          child: Text(
                            "Next",
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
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
    Map<String, dynamic> loan,
    BuildContext context,
    TextEditingController amountController,
    FocusNode focusNode,
    int index,
  ) {
    final width = MediaQuery.of(context).size.width;

    if (index == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !focusNode.hasFocus) {}
      });
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFBC5EBE), Color(0xFF6E4297)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          children: [
            /// TOP ROW
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _whiteText("ID No - ${loan['loan_id']}"),
                _whiteText("Balance - ${loan['balance']}"),
              ],
            ),

            SizedBox(height: width * 0.03),

            /// SECOND ROW
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _whiteText("Name - ${loan['customer_name']}"),
                _whiteText("Group - ${loan['group_name']}"),
              ],
            ),

            SizedBox(height: width * 0.06),

            /// AMOUNT ROW
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _whiteText("Amount"),
                const SizedBox(width: 16),
                Container(
                  width: 140,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.045,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xff1A237E),
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    // Add input formatters to restrict symbols
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _whiteText(String text) {
    return Text(
      text,
      style: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }

  Widget _labelValueRow(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}