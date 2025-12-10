// lib/staff/family_balance.dart
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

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

  // FIX: Prevent auto-suggestions from reopening after selection
  bool _shouldFetchSuggestions = true;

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

    debugPrint("🔑 Loaded Params: lt=$_lt ln=$_ln cid=$_cid");
  }

  @override
  void dispose() {
    _subscriberController.removeListener(_onTextChanged);
    _subscriberController.dispose();
    _subscriberFocusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final query = _subscriberController.text.trim();

    // FIX: Stop suggestions from showing after selecting a suggestion
    if (!_shouldFetchSuggestions) return;

    if (query.isNotEmpty) {
      _fetchFamilySuggestions(query);
    } else {
      setState(() => _familySuggestions = []);
    }
  }

  // FETCH GROUP SUGGESTIONS (Type: 125)
  Future<void> _fetchFamilySuggestions(String query) async {
    final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');

    final body = {
      'lt': _lt ?? '12345',
      'ln': _ln ?? '12345',
      'device_id': _deviceId ?? '1234',
      'cid': _cid ?? '21472147',
      'type': '125',
      'token': _token ?? '',
      'search': query,
    };

    try {
      final response = await http.post(url, body: body);

      if (response.statusCode == 200) {
        final jsonBody = json.decode(response.body);

        if (jsonBody["status"] == true && jsonBody["data"] != null) {
          final List<dynamic> data = jsonBody["data"];

          final suggestions = data
              .map((item) => item["group_name"].toString())
              .where((name) => name.toLowerCase().startsWith(query.toLowerCase()))
              .toList();

          setState(() => _familySuggestions = suggestions);
        } else {
          setState(() => _familySuggestions = []);
        }
      } else {
        setState(() => _familySuggestions = []);
      }
    } catch (e) {
      debugPrint("❌ ERROR fetching suggestions: $e");
      setState(() => _familySuggestions = []);
    }
  }

  Future<void> _fetchFamilyBalance(String familyName) async {
    setState(() {
      isLoading = true;
      showReport = true;
      balances = [];
      totalBalance = 0;
    });

    final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');

    final body = {
      'lt': _lt ?? '12345',
      'ln': _ln ?? '12345',
      'device_id': _deviceId ?? '1234',
      'cid': _cid ?? '21472147',
      'type': '120',
      'token': _token ?? '',
      'group_name': familyName,
    };

    try {
      final response = await http.post(url, body: body);
      print("🔍 RESPONSE 120 ===> ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          balances = List<Map<String, dynamic>>.from(data['data']);
          totalBalance = data['total_running_balance'] as int;
        });
      }
    } catch (e) {
      debugPrint("❌ Error fetching family data: $e");
    } finally {
      setState(() => isLoading = false);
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
          "Group Balance",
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
                "Group Name",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.05,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: height * 0.03),

              TextField(
                controller: _subscriberController,
                focusNode: _subscriberFocusNode,
                decoration: InputDecoration(
                  labelText: "Enter Group Name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),

              if (_familySuggestions.isNotEmpty)
                Container(
                  constraints: BoxConstraints(maxHeight: height * 0.3),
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
                            _shouldFetchSuggestions = false; // FIX
                            _subscriberController.text = suggestion;
                            _familySuggestions = [];
                          });

                          // Re-enable suggestions after delay (optional)
                          Future.delayed(Duration(milliseconds: 300), () {
                            _shouldFetchSuggestions = true;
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
                    backgroundColor: Color(0xff1A237E),
                  ),
                  onPressed: () {
                    final groupName = _subscriberController.text.trim();

                    if (groupName.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Enter Group Name"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    // FIX: Ensure suggestions do not come again
                    _familySuggestions = [];
                    _shouldFetchSuggestions = false;

                    Future.delayed(Duration(milliseconds: 500), () {
                      _shouldFetchSuggestions = true;
                    });

                    _subscriberFocusNode.unfocus();
                    _fetchFamilyBalance(groupName);
                  },
                  child: Text(
                    "Search",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.04,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              SizedBox(height: height * 0.02),

              if (showReport)
                isLoading
                    ? Center(child: CircularProgressIndicator())
                    : Column(
                        children: [
                          Container(
                            color: Color(0xff1A237E),
                            padding: EdgeInsets.all(12),
                            child: Row(
                              children: [
                                buildTableHeader("Name", width),
                                buildTableHeader("Loan ID", width),
                                buildTableHeader("Group Name", width),
                                buildTableHeader("Balance", width),
                              ],
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: balances.length,
                            itemBuilder: (context, index) {
                              final row = balances[index];
                              return Container(
                                color: index.isEven
                                    ? Colors.grey[200]
                                    : Colors.white,
                                padding: EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    buildTableCell(row["subscriber_name"] ?? "NA", width),
                                    buildTableCell(row["loan_id"]?.toString() ?? "NA", width),
                                    buildTableCell(row["group_name"] ?? "NA", width),
                                    buildTableCell(row["running_balance"]?.toString() ?? "NA", width),
                                  ],
                                ),
                              );
                            },
                          ),
                          Container(
                            color: Colors.grey[300],
                            padding: EdgeInsets.all(12),
                            child: Row(
                              children: [
                                buildTableCell("", width),
                                buildTableCell("", width),
                                buildTableCell("Total", width,
                                    isBold: true, color: Color(0xff1A237E)),
                                buildTableCell(totalBalance.toString(), width,
                                    isBold: true, color: Color(0xff1A237E)),
                              ],
                            ),
                          )
                        ],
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
