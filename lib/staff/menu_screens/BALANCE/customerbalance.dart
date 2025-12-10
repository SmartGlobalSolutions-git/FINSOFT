import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// 🔹 Data Model for Search API Response
class SubscriberSuggestion {
  final String label;
  final int ledId;
  final String name;

  SubscriberSuggestion({
    required this.label,
    required this.ledId,
    required this.name,
  });

  factory SubscriberSuggestion.fromJson(Map<String, dynamic> json) {
    return SubscriberSuggestion(
      label: json['label']?.toString() ?? '',
      ledId: json['led_id'] == null
          ? 0
          : int.tryParse(json['led_id'].toString()) ?? 0,
      name: json['name']?.toString() ?? '',
    );
  }

  String get displayFormat => '$name - $ledId';
}

/// 🔹 Data Model for Subscriber Records (API 118 FIXED)
class SubscriberRecord {
  final int chitId; // mapped from loan_id
  final int? grpId;
  final int balance;
  final String date;
  final int? due;

  SubscriberRecord({
    required this.chitId,
    this.grpId,
    required this.balance,
    required this.date,
    this.due,
  });

  factory SubscriberRecord.fromJson(Map<String, dynamic> json) {
    return SubscriberRecord(
      chitId: int.tryParse(json['loan_id']?.toString() ?? '0') ?? 0,

      grpId: json['grp_id'] == null
          ? null
          : int.tryParse(json['grp_id'].toString()),

      balance: json['balance'] == null
          ? 0
          : int.tryParse(json['balance'].toString()) ?? 0,

      date: json['date']?.toString() ?? '',

      due: json['due'] == null
          ? null
          : int.tryParse(json['due'].toString()),
    );
  }
}

/// 🔹 Search API Service
class SearchApiService {
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';

  Future<List<SubscriberSuggestion>> fetchSuggestions(String searchName) async {
    if (searchName.isEmpty) return [];

    final prefs = await SharedPreferences.getInstance();
    final lt = prefs.getString('lt') ?? '12345';
    final ln = prefs.getString('ln') ?? '12345';
    final deviceId = prefs.getString('deviceId') ?? '1234';
    final cid = prefs.getString('cid') ?? '21472147';
    final token = prefs.getString('token') ?? '';

    final params = {
      'type': '124',
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'cid': cid,
      'token': token,
      'name': searchName,
    };

    try {
      final response = await http.post(Uri.parse(apiUrl), body: params);
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data
            .map((e) => SubscriberSuggestion.fromJson(e))
            .where((s) =>
                s.name.toLowerCase().startsWith(searchName.toLowerCase()))
            .toList();
      } else {
        print('Failed to load search data: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching search data: $e');
      return [];
    }
  }
}

/// 🔹 Subscriber Balance API Service
class ApiService {
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';

  Future<List<SubscriberRecord>> fetchSubscriberBalance(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final lt = prefs.getString('lt') ?? '12345';
    final ln = prefs.getString('ln') ?? '12345';
    final deviceId = prefs.getString('deviceId') ?? '1234';
    final cid = prefs.getString('cid') ?? '21472147';
    final token = prefs.getString('token') ?? '';

    final params = {
      'type': '118',
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'cid': cid,
      'token': token,
      'name': name,
    };

    try {
      final response = await http.post(Uri.parse(apiUrl), body: params);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);

        if (jsonResponse.containsKey('records')) {
          return (jsonResponse['records'] as List)
              .map((e) => SubscriberRecord.fromJson(e))
              .toList();
        }
        return [];
      } else {
        throw Exception('Failed to load data: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching data: $e');
      return [];
    }
  }
}

/// 🔹 UI Screen
class SubscriberBalance extends StatefulWidget {
  const SubscriberBalance({super.key});

  @override
  State<SubscriberBalance> createState() => _SubscriberBalanceState();
}

class _SubscriberBalanceState extends State<SubscriberBalance> {
  final TextEditingController _subscriberController = TextEditingController();
  bool showReport = false;
  List<SubscriberRecord> subscriberRecords = [];
  int totalBalance = 0;
  bool isLoading = false;
  String? errorMessage;

  List<SubscriberSuggestion> _suggestions = [];
  bool _showSuggestions = false;

  Future<void> _searchSubscriberBalance() async {
    final name = _subscriberController.text.trim();
    if (name.isEmpty) {
      setState(() {
        showReport = false;
        errorMessage = "Please enter a Subscriber Name.";
      });
      return;
    }

    setState(() {
      isLoading = true;
      showReport = false;
      errorMessage = null;
      subscriberRecords = [];
      totalBalance = 0;
      _showSuggestions = false;
    });

    try {
      final records = await ApiService().fetchSubscriberBalance(name);
      if (records.isNotEmpty) {
        final total = records.map((e) => e.balance).reduce((a, b) => a + b);
        setState(() {
          subscriberRecords = records;
          totalBalance = total;
          showReport = true;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage = "No records found for '$name'.";
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = "An error occurred: $e";
      });
    }
  }

  void _onSearchTextChanged(String text) async {
    final searchName = text.trim();
    if (searchName.isNotEmpty) {
      final suggestions = await SearchApiService().fetchSuggestions(searchName);
      setState(() {
        _suggestions = suggestions;
        _showSuggestions = true;
      });
    } else {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
    }
  }

  void _selectSuggestion(SubscriberSuggestion suggestion) {
    _subscriberController.text = suggestion.name;
    _subscriberController.selection = TextSelection.fromPosition(
      TextPosition(offset: _subscriberController.text.length),
    );
    setState(() {
      _showSuggestions = false;
      _suggestions = [];
    });
  }

  @override
  void dispose() {
    _subscriberController.dispose();
    super.dispose();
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
          "Customer Balance",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
            fontWeight: FontWeight.w600,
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
                "Customer Name",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.05,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: height * 0.02),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _subscriberController,
                    onChanged: _onSearchTextChanged,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      labelText: "Name",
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
                  if (_showSuggestions && _suggestions.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(6),
                          bottomRight: Radius.circular(6),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      constraints: BoxConstraints(maxHeight: height * 0.3),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _suggestions.length,
                        itemBuilder: (context, index) {
                          final suggestion = _suggestions[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              suggestion.displayFormat,
                              style: GoogleFonts.nunito(
                                fontSize: width * 0.038,
                                color: Colors.black87,
                              ),
                            ),
                            onTap: () => _selectSuggestion(suggestion),
                          );
                        },
                      ),
                    ),
                ],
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
                  onPressed: isLoading ? null : _searchSubscriberBalance,
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : Text(
                          "Search",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              SizedBox(height: height * 0.02),
              if (errorMessage != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      errorMessage!,
                      style: GoogleFonts.nunito(
                        color: Colors.red,
                        fontSize: width * 0.04,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              if (showReport && subscriberRecords.isNotEmpty)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    /// Header Row
                    Container(
                      color: const Color(0xff1A237E),
                      padding: EdgeInsets.symmetric(
                          vertical: height * 0.015,
                          horizontal: width * 0.02),
                      child: Row(
                        children: [
                          buildTableHeader("Loan ID / Group ID", width),
                          buildTableHeader("Due", width),
                          buildTableHeader("Date", width),
                          buildTableHeader("Balance", width),
                        ],
                      ),
                    ),

                    /// Data Rows
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: subscriberRecords.length,
                      itemBuilder: (context, index) {
                        final row = subscriberRecords[index];
                        final chitGroup =
                            "${row.chitId} / ${row.grpId ?? '-'}";
                        final dueText =
                            row.due != null ? row.due.toString() : "-";
                        return Container(
                          color: index.isEven ? Colors.grey[200] : Colors.white,
                          padding: EdgeInsets.symmetric(
                              vertical: height * 0.015,
                              horizontal: width * 0.02),
                          child: Row(
                            children: [
                              buildTableCell(chitGroup, width),
                              buildTableCell(dueText, width),
                              buildTableCell(row.date, width),
                              buildTableCell(row.balance.toString(), width),
                            ],
                          ),
                        );
                      },
                    ),

                    /// Total Row
                    Container(
                      padding: EdgeInsets.symmetric(
                          vertical: height * 0.015,
                          horizontal: width * 0.02),
                      child: Row(
                        children: [
                          buildTableCell("Total", width,
                              isBold: true, color: const Color(0xff1A237E)),
                          buildTableCell("", width),
                          buildTableCell("", width),
                          buildTableCell(totalBalance.toString(), width,
                              isBold: true, color: const Color(0xff1A237E)),
                        ],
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

  /// Helper Widgets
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
