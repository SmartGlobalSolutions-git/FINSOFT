import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MiniStatementScreen extends StatefulWidget {
  const MiniStatementScreen({super.key});

  @override
  State<MiniStatementScreen> createState() => _MiniStatementScreenState();
}

class _MiniStatementScreenState extends State<MiniStatementScreen> {
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _manualUidController = TextEditingController();

  bool showReport = false;
  bool isLoading = false;
  String errorMessage = '';

  // API configuration
  final String baseUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  String lt = '';
  String ln = '';
  String deviceId = '';
  String cid = '';
  final String type = '106';
  String token = '';
  String uid = '';

  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadStoredData();
  }

  @override
  void dispose() {
    _chitIdController.dispose();
    _manualUidController.dispose();
    super.dispose();
  }

  Future<void> _loadStoredData() async {
    final prefs = await SharedPreferences.getInstance();

    final loadedToken = prefs.getString('token') ?? '';
    final loadedDeviceId = prefs.getString('deviceId') ?? '1234';
    final loadedCid = prefs.getString('cid') ?? '21472147';
    final loadedLt = prefs.getString('lt') ?? '12345';
    final loadedLn = prefs.getString('ln') ?? '12345';

    // Try many common keys/formats for UID
    String loadedUid = '';
    try {
      final int? uidInt = prefs.getInt('uid');
      if (uidInt != null) {
        loadedUid = uidInt.toString();
      } else {
        loadedUid = prefs.getString('uid') ?? '';
      }

      if (loadedUid.isEmpty) {
        loadedUid = prefs.getString('user_id') ??
            prefs.getString('userId') ??
            prefs.getString('id') ??
            prefs.getString('userid') ??
            '';
      }

      // If app stored a user JSON object/string, try to parse it
      if (loadedUid.isEmpty) {
        final userJson = prefs.getString('user') ?? prefs.getString('userData') ?? '';
        if (userJson.isNotEmpty) {
          try {
            final Map<String, dynamic> userMap = json.decode(userJson);
            loadedUid = (userMap['id'] ?? userMap['uid'] ?? userMap['userId'] ?? '').toString();
          } catch (_) {
            // ignore parse errors
          }
        }
      }

      // Try to extract from JWT-like token payload (best-effort)
      if (loadedUid.isEmpty && loadedToken.isNotEmpty) {
        final extracted = _tryExtractUidFromJwt(loadedToken);
        if (extracted.isNotEmpty) {
          loadedUid = extracted;
        }
      }
    } catch (e) {
      debugPrint('Error loading UID from prefs: $e');
    }

    setState(() {
      token = loadedToken;
      deviceId = loadedDeviceId;
      cid = loadedCid;
      lt = loadedLt;
      ln = loadedLn;
      uid = loadedUid;
    });

    debugPrint('Loaded Data: token=$token uid=$uid deviceId=$deviceId cid=$cid lt=$lt ln=$ln');
  }

  /// Best-effort JWT payload parsing for common uid/id/sub claims.
  String _tryExtractUidFromJwt(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length < 2) return '';
      var payload = parts[1];

      // Normalize base64 (URL-safe -> standard) and pad
      payload = payload.replaceAll('-', '+').replaceAll('_', '/');
      while (payload.length % 4 != 0) {
        payload += '=';
      }

      final decoded = utf8.decode(base64.decode(payload));
      final Map<String, dynamic> map = json.decode(decoded);
      return (map['uid'] ?? map['user_id'] ?? map['userId'] ?? map['id'] ?? map['sub'] ?? '').toString();
    } catch (e) {
      debugPrint('JWT decode failed: $e');
      return '';
    }
  }

  Future<void> _showEnterUidDialog() async {
    _manualUidController.text = uid; // prefill if available (rare)
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Enter User ID'),
          content: TextField(
            controller: _manualUidController,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(hintText: 'Enter UID (user id)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final val = _manualUidController.text.trim();
                if (val.isEmpty) {
                  // keep simple feedback
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a valid UID')),
                  );
                  return;
                }
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('uid', val);
                setState(() {
                  uid = val;
                });
                Navigator.pop(context);
              },
              child: const Text('Save & Use'),
            ),
          ],
        );
      },
    );
  }

  Future<void> fetchMiniStatement() async {
    final chitId = _chitIdController.text.trim();

    if (chitId.isEmpty) {
      setState(() {
        errorMessage = 'Please enter Loan ID';
      });
      return;
    }

    if (token.isEmpty) {
      setState(() {
        errorMessage = 'Please login first';
      });
      return;
    }

    // If UID missing, prompt the user to enter it (instead of immediate failure)
    if (uid.isEmpty) {
      setState(() {
        errorMessage = 'User ID not found. Please enter your User ID.';
      });
      await _showEnterUidDialog();
      if (uid.isEmpty) {
        // user didn't provide UID
        setState(() {
          errorMessage = 'User ID required to fetch report.';
        });
        return;
      }
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
      showReport = false;
      transactions.clear();
    });

    try {
      final Map<String, String> body = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'type': type,
        'loan_id': chitId,
        'token': token,
        'uid': uid,
      };

      debugPrint('API Request URL: $baseUrl');
      debugPrint('API Request Body: $body');

      final response = await http.post(
        Uri.parse(baseUrl),
        body: body,
      );

      debugPrint('API Response Status: ${response.statusCode}');
      debugPrint('API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);

        if (responseData['status'] == true) {
          List<Map<String, dynamic>> convertedTransactions = [];
          if (responseData['data'] != null && responseData['data'] is List) {
            for (var item in responseData['data']) {
              if (item is Map<String, dynamic>) {
                convertedTransactions.add(item);
              } else if (item is Map) {
                convertedTransactions.add(Map<String, dynamic>.from(item));
              }
            }
          }

          setState(() {
            transactions = convertedTransactions;
            showReport = true;
            errorMessage = '';
          });
        } else {
          setState(() {
            errorMessage = responseData['message']?.toString() ?? 'No transactions found for this loan ID';
            showReport = false;
          });
        }
      } else {
        setState(() {
          errorMessage = 'Server error: ${response.statusCode}';
          showReport = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Network error: $e';
        showReport = false;
      });
      debugPrint('Error: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void refreshData() {
    setState(() {
      showReport = false;
      transactions.clear();
      _chitIdController.clear();
      errorMessage = '';
    });
  }

  String formatDate(String dateString) {
    try {
      if (dateString.isEmpty) return 'N/A';
      final DateTime date = DateTime.parse(dateString);
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String getPaymentType(dynamic pType) {
    if (pType == null) return 'N/A';
    String type = pType.toString();

    switch (type) {
      case '1':
        return 'Cash';
      case '2':
        return 'Card';
      case '3':
        return 'Bank Transfer';
      case '4':
        return 'Online';
      default:
        return type;
    }
  }

  String getSafeString(dynamic value) {
    if (value == null) return 'N/A';
    return value.toString();
  }

  String getReceiptNumber(dynamic transId) {
    if (transId == null) return 'N/A';
    return transId.toString().padLeft(6, '0');
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "Mini statement",
          style: GoogleFonts.nunito(
            fontSize: width * 0.050,
            color: const Color(0xff1A237E),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xff1A237E)),
            onPressed: refreshData,
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.05,
          vertical: height * 0.02,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _chitIdController,
              decoration: InputDecoration(
                labelText: "Loan Id",
                labelStyle: GoogleFonts.nunito(
                  color: Colors.grey.shade700,
                  fontSize: width * 0.04,
                ),
                floatingLabelBehavior: FloatingLabelBehavior.auto,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: height * 0.02,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              style: GoogleFonts.nunito(
                fontSize: width * 0.045,
                color: const Color(0xff1A237E),
              ),
              keyboardType: TextInputType.number,
            ),

            // If UID missing show helpful banner/button
            if (uid.isEmpty) ...[
              SizedBox(height: height * 0.01),
              Container(
                padding: EdgeInsets.all(width * 0.03),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange.shade700, size: width * 0.04),
                    SizedBox(width: width * 0.02),
                    Expanded(
                      child: Text(
                        'User ID not found on this device. Tap "Enter UID" to provide and save it (one-time).',
                        style: GoogleFonts.nunito(
                          color: Colors.orange.shade700,
                          fontSize: width * 0.035,
                        ),
                      ),
                    ),
                    SizedBox(width: width * 0.02),
                    ElevatedButton(
                      onPressed: _showEnterUidDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: Text('Enter UID', style: GoogleFonts.nunito(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],

            if (errorMessage.isNotEmpty) ...[
              SizedBox(height: height * 0.01),
              Container(
                padding: EdgeInsets.all(width * 0.03),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade600, size: width * 0.04),
                    SizedBox(width: width * 0.02),
                    Expanded(
                      child: Text(
                        errorMessage,
                        style: GoogleFonts.nunito(
                          color: Colors.red.shade700,
                          fontSize: width * 0.035,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            SizedBox(height: height * 0.03),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                SizedBox(
                  width: width * 0.4,
                  height: height * 0.06,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : fetchMiniStatement,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: isLoading
                        ? SizedBox(
                            width: width * 0.05,
                            height: width * 0.05,
                            child: const CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            "Get Report",
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.045,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
            SizedBox(height: height * 0.02),

            if (isLoading) ...[
              Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(const Color(0xff1A237E)),
                    ),
                    SizedBox(height: height * 0.02),
                    Text(
                      "Fetching transactions...",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.04,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (showReport && transactions.isNotEmpty) ...[
              Text(
                "Last ${transactions.length} Transactions",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.045,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xff1A237E),
                ),
              ),
              SizedBox(height: height * 0.01),

              Expanded(
                child: ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    return Container(
                      margin: EdgeInsets.only(bottom: height * 0.015),
                      padding: EdgeInsets.all(width * 0.04),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: width * 0.03,
                                  vertical: height * 0.005,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xff1A237E),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _chitIdController.text,
                                  style: GoogleFonts.nunito(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: width * 0.03,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                (getSafeString(tx["time"]).isEmpty) ? 'N/A' : getSafeString(tx["time"]),
                                style: GoogleFonts.nunito(
                                  color: Colors.black54,
                                  fontSize: width * 0.035,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: height * 0.01),

                          Row(
                            children: [
                              Expanded(
                                  child: Text("Date",
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.bold,
                                          fontSize: width * 0.03,
                                          color: const Color(0xff1A237E)))),
                              Expanded(
                                  child: Text("Receipt No",
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.bold,
                                          fontSize: width * 0.03,
                                          color: const Color(0xff1A237E)))),
                              Expanded(
                                  child: Text("Pay Type",
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.bold,
                                          fontSize: width * 0.03,
                                          color: const Color(0xff1A237E)))),
                              Expanded(
                                  child: Text("Amount",
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.bold,
                                          fontSize: width * 0.03,
                                          color: const Color(0xff1A237E)))),
                            ],
                          ),
                          SizedBox(height: height * 0.005),

                          Row(
                            children: [
                              Expanded(
                                  child: Text(formatDate(getSafeString(tx["transDate"])),
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.03,
                                      ))),
                              Expanded(
                                  child: Text(getReceiptNumber(tx["receipt_no"]),
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.03,
                                      ))),
                              Expanded(
                                  child: Text(getPaymentType(tx["pay_type"]),
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.03,
                                      ))),
                              Expanded(
                                  child: Text(getSafeString(tx["amount"]),
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.03,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green.shade700,
                                      ))),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ] else if (showReport && transactions.isEmpty) ...[
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long,
                        size: width * 0.15,
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(height: height * 0.02),
                      Text(
                        "No Transactions Found",
                        style: GoogleFonts.nunito(
                          fontSize: width * 0.045,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: height * 0.01),
                      Text(
                        "There are no transactions for Loan ID: ${_chitIdController.text}",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          fontSize: width * 0.035,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.search,
                        size: width * 0.2,
                        color: Colors.grey.shade300,
                      ),
                      SizedBox(height: height * 0.02),
                      Text(
                        "Enter Loan ID to View Transactions",
                        style: GoogleFonts.nunito(
                          fontSize: width * 0.04,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: height * 0.01),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: width * 0.1),
                        child: Text(
                          "Enter a valid Loan ID above and click 'Get Report' to view the mini statement",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.035,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
