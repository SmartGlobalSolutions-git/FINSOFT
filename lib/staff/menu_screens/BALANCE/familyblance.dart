// lib/staff/family_balance.dart
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
// Import AuthService

class FamilyBalance extends StatefulWidget {
  const FamilyBalance({super.key});

  @override
  State<FamilyBalance> createState() => _FamilyBalanceState();
}

class _FamilyBalanceState extends State<FamilyBalance> {
  final TextEditingController _subscriberController = TextEditingController();
  final FocusNode _subscriberFocusNode = FocusNode();
  bool showReport = false;
  bool isLoading = false;
  List<Map<String, dynamic>> balances = [];
  int totalBalance = 0;
  List<String> _familySuggestions = [];
  String? _selectedFamilyName;

  String? _lt, _ln, _cid, _deviceId, _token;

  @override
  void initState() {
    super.initState();
    _subscriberController.addListener(_onTextChanged);
    _loadAuthParams();
  }

  Future<void> _loadAuthParams() async {
    _lt = await AuthService.getLt();
    _ln = await AuthService.getLn();
    _cid = await AuthService.getCid();
    _deviceId = await AuthService.getDeviceId();
    _token = await AuthService.getToken();

    debugPrint("🔑 Loaded SharedPrefs Params:");
    debugPrint("lt=$_lt, ln=$_ln, cid=$_cid, deviceId=$_deviceId, token=$_token");
  }

  @override
  void dispose() {
    _subscriberController.removeListener(_onTextChanged);
    _subscriberController.dispose();
    _subscriberFocusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final query = _subscriberController.text;
    if (query.isNotEmpty) {
      _fetchFamilySuggestions(query);
    } else {
      setState(() {
        _familySuggestions = [];
      });
    }
  }

  Future<void> _fetchFamilySuggestions(String query) async {
    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');

    final body = {
      'lt': _lt ?? '12345',
      'ln': _ln ?? '12345',
      'device_id': _deviceId ?? '1234',
      'cid': _cid ?? '21472147',
      'type': '23',
      'token': _token ?? '',
      'search': query,
    };

    try {
      final response = await http.post(url, body: body);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<String> suggestions = data
            .where((item) =>
                item['family_name'] != null &&
                item['family_name']
                    .toString()
                    .toLowerCase()
                    .startsWith(query.toLowerCase()))
            .map<String>((item) => item['family_name'].toString())
            .toList();

        setState(() {
          _familySuggestions = suggestions;
        });
      } else {
        debugPrint("Failed to load suggestions: ${response.statusCode}");
        setState(() {
          _familySuggestions = [];
        });
      }
    } catch (e) {
      debugPrint("Error fetching suggestions: $e");
      setState(() {
        _familySuggestions = [];
      });
    }
  }

  Future<void> _fetchFamilyBalance(String familyName) async {
    setState(() {
      isLoading = true;
      showReport = true;
      balances = [];
      totalBalance = 0;
    });

    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');

    final body = {
      'lt': _lt ?? '12345',
      'ln': _ln ?? '12345',
      'device_id': _deviceId ?? '1234',
      'cid': _cid ?? '21472147',
      'type': '66',
      'token': _token ?? '',
      'family_name': familyName,
    };

    try {
      final response = await http.post(url, body: body);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          balances = List<Map<String, dynamic>>.from(data['data']);
          totalBalance = data['total_running_balance'] as int;
        });
      } else {
        debugPrint("Failed to load data: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Error fetching data: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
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
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Family Balance",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(width * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Family Name",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.050,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: height * 0.03),
              TextField(
                controller: _subscriberController,
                focusNode: _subscriberFocusNode,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  labelText: "Enter Family Name",
                  labelStyle: GoogleFonts.nunito(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    vertical: height * 0.018,
                    horizontal: width * 0.03,
                  ),
                ),
              ),
              if (_familySuggestions.isNotEmpty)
                Container(
                  constraints: BoxConstraints(
                    maxHeight: height * 0.3,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _familySuggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = _familySuggestions[index];
                      return ListTile(
                        title: Text(suggestion),
                        onTap: () {
                          setState(() {
                            _subscriberController.text = suggestion;
                          });
                        },
                      );
                    },
                  ),
                ),
              SizedBox(height: height * 0.02),
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1A237E),
                    padding: EdgeInsets.symmetric(
                        horizontal: width * 0.1, vertical: height * 0.015),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _familySuggestions = [];
                    });
                    _subscriberFocusNode.unfocus();
                    _fetchFamilyBalance(_subscriberController.text);
                  },
                  child: Text(
                    "Search",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.04,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: height * 0.015),
              if (showReport)
                isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SizedBox(
                        width: double.infinity,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              color: const Color(0xff1A237E),
                              padding: EdgeInsets.symmetric(
                                  vertical: height * 0.015,
                                  horizontal: width * 0.02),
                              child: Row(
                                children: [
                                  buildTableHeader("Name", width),
                                  buildTableHeader("Chit No", width),
                                  buildTableHeader("Group ID", width),
                                  buildTableHeader("Balance", width),
                                ],
                              ),
                            ),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: balances.length,
                              itemBuilder: (context, index) {
                                final row = balances[index];
                                return Container(
                                  color: index.isEven
                                      ? Colors.grey[200]
                                      : Colors.white,
                                  padding: EdgeInsets.symmetric(
                                      vertical: height * 0.015,
                                      horizontal: width * 0.02),
                                  child: Row(
                                    children: [
                                      buildTableCell(
                                          row['subscriber_name']?.toString() ??
                                              "NA",
                                          width),
                                      buildTableCell(
                                          row['chit_id']?.toString() ?? "NA",
                                          width),
                                      buildTableCell(
                                          row['group_name']?.toString() ?? "NA",
                                          width),
                                      buildTableCell(
                                          row['running_balance']?.toString() ??
                                              "NA",
                                          width),
                                    ],
                                  ),
                                );
                              },
                            ),
                            Container(
                              color: Colors.grey[300],
                              padding: EdgeInsets.symmetric(
                                  vertical: height * 0.015,
                                  horizontal: width * 0.02),
                              child: Row(
                                children: [
                                  buildTableCell("", width),
                                  buildTableCell("", width),
                                  buildTableCell("Total", width,
                                      isBold: true,
                                      color: const Color(0xff1A237E)),
                                  buildTableCell(totalBalance.toString(), width,
                                      isBold: true,
                                      color: const Color(0xff1A237E)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTableHeader(String text, double width) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          fontSize: width * 0.035,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget buildTableCell(String text, double width,
      {bool isBold = false, Color? color}) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          fontSize: width * 0.035,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          color: color ?? Colors.black,
        ),
      ),
    );
  }
}
