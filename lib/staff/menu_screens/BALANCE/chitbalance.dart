import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';


class ChitBalance extends StatefulWidget {
  const ChitBalance({super.key});

  @override
  State<ChitBalance> createState() => _ChitBalanceState();
}

class _ChitBalanceState extends State<ChitBalance> {
  final TextEditingController _chitController = TextEditingController();
  bool showReport = false;
  bool isLoading = false;
  String errorMessage = '';

  List<Map<String, dynamic>> chitBalances = [];

  // New state variables for search suggestions
  List<Map<String, dynamic>> searchSuggestions = [];
  bool isSearching = false;
  Timer? _debounce;
  String? searchError;

  // Login params
  String? lt, ln, deviceId, cid, token;

  @override
  void initState() {
    super.initState();
    _loadLoginParams();
    _chitController.addListener(_onChitControllerChange);
  }

  @override
  void dispose() {
    _chitController.removeListener(_onChitControllerChange);
    _chitController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Load login parameters using AuthService
  Future<void> _loadLoginParams() async {
    lt = await AuthService.getLt();
    ln = await AuthService.getLn();
    deviceId = await AuthService.getDeviceId();
    cid = await AuthService.getCid();
    token = await AuthService.getToken();

    setState(() {});
  }

  // Debounce logic for suggestion fetching
  void _onChitControllerChange() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (_chitController.text.isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 500), () {
        _fetchSuggestions(_chitController.text);
      });
    } else {
      setState(() {
        searchSuggestions = [];
        searchError = null;
      });
    }
  }

  // Function to fetch search suggestions
  Future<void> _fetchSuggestions(String searchText) async {
    if (searchText.isEmpty) {
      setState(() {
        searchSuggestions = [];
        searchError = null;
        isSearching = false;
      });
      return;
    }

    if (lt == null || ln == null || deviceId == null || cid == null || token == null) {
      setState(() {
        searchError = "Login details missing. Please login again.";
      });
      return;
    }

    setState(() {
      isSearching = true;
      searchSuggestions = [];
      searchError = null;
    });

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '21',
          'lt': lt!,
          'ln': ln!,
          'device_id': deviceId!,
          'cid': cid!,
          'token': token!,
          'search': searchText,
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        final List<Map<String, dynamic>> filteredSuggestions = data
            .map((e) => e as Map<String, dynamic>)
            .where((item) {
          final String chitId = item['chit_id']?.toString() ?? '';
          final String mobile = item['mobile']?.toString() ?? '';
          final String subName = item['sub_name']?.toString() ?? '';

          return chitId.startsWith(searchText) ||
              subName.toLowerCase().contains(searchText.toLowerCase()) ||
              mobile.contains(searchText);
        }).toList();

        setState(() {
          searchSuggestions = filteredSuggestions;
          if (searchSuggestions.isEmpty) {
            searchError = 'No matching Chits found.';
          }
        });
      } else {
        setState(() {
          searchError =
              'Failed to load search data. Status code: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        searchError = 'An error occurred during search: ${e.toString()}';
      });
    } finally {
      setState(() {
        isSearching = false;
      });
    }
  }

  // Handle suggestion selection
  void _onSuggestionSelected(Map<String, dynamic> suggestion) {
    _chitController.text = suggestion['chit_id']?.toString() ?? '';
    setState(() {
      searchSuggestions = [];
      searchError = null;
    });
  }

  // Fetch chit balance (type: 65)
  Future<void> _fetchChitBalance() async {
    setState(() {
      isLoading = true;
      showReport = false;
      errorMessage = '';
      chitBalances = [];
      searchSuggestions = [];
      searchError = null;
    });

    try {
      final String chitId = _chitController.text;

      if (chitId.isEmpty) {
        setState(() {
          errorMessage = 'Please enter a Chit ID.';
          isLoading = false;
        });
        return;
      }

      if (lt == null || ln == null || deviceId == null || cid == null || token == null) {
        setState(() {
          errorMessage = "Login details missing. Please login again.";
          isLoading = false;
        });
        return;
      }

      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '65',
          'chit_id': chitId,
          'lt': lt!,
          'ln': ln!,
          'device_id': deviceId!,
          'cid': cid!,
          'token': token!,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['status'] == 'success') {
          final String chitID = data['chit_id']?.toString() ?? 'N/A';
          final String groupId = data['group_id']?.toString() ?? 'N/A';
          final String ticketNo = data['ticket_no']?.toString() ?? 'N/A';
          final int balance = data['balance'] ?? 0;

          setState(() {
            chitBalances = [
              {
                "chit": chitID,
                "group": '$groupId\n$ticketNo',
                "balance": balance,
              }
            ];
            showReport = true;
          });
        } else {
          setState(() {
            errorMessage = data['message']?.toString() ??
                'No data found for the provided Chit ID.';
          });
        }
      } else {
        setState(() {
          errorMessage =
              'Failed to load data. Status code: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'An error occurred: ${e.toString()}';
      });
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
          "Chit Balance",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.05,
            fontWeight: FontWeight.bold,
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
                "Chit ID",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.05,
                  fontWeight: FontWeight.w600,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: height * 0.03),

              TextField(
                controller: _chitController,
                textAlignVertical: TextAlignVertical.center,
                keyboardType: TextInputType.text,
                onChanged: (text) {
                  setState(() {
                    showReport = false;
                    errorMessage = '';
                  });
                },
                decoration: InputDecoration(
                  labelText: "Enter chit ID",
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

              if (isSearching)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Color(0xff1A237E), strokeWidth: 2),
                    ),
                  ),
                )
              else if (searchError != null && _chitController.text.isNotEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10.0),
                    child: Text(
                      searchError!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        color: Colors.orange,
                        fontSize: width * 0.04,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else if (searchSuggestions.isNotEmpty &&
                  _chitController.text.isNotEmpty)
                Container(
                  constraints: BoxConstraints(maxHeight: height * 0.3),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: searchSuggestions.length,
                    itemBuilder: (context, index) {
                      final suggestion = searchSuggestions[index];
                      final displayLabel =
                          '${suggestion['sub_name'] ?? ''} - '
                          '${suggestion['chit_id']?.toString() ?? 'N/A'} - '
                          '${suggestion['mobile']?.toString() ?? 'N/A'}';

                      return InkWell(
                        onTap: () => _onSuggestionSelected(suggestion),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              vertical: height * 0.01,
                              horizontal: width * 0.03),
                          color: index.isEven ? Colors.grey[50] : Colors.white,
                          child: Text(
                            displayLabel,
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.04,
                              color: Colors.black87,
                            ),
                          ),
                        ),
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
                  onPressed: isLoading ? null : _fetchChitBalance,
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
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

              if (errorMessage.isNotEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10.0),
                    child: Text(
                      errorMessage,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        color: Colors.red,
                        fontSize: width * 0.04,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else if (showReport && chitBalances.isNotEmpty)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        decoration: const BoxDecoration(
                            color: Color(0xff1A237E),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(8),
                              topRight: Radius.circular(8),
                            )),
                        padding: EdgeInsets.symmetric(
                            vertical: height * 0.015,
                            horizontal: width * 0.02),
                        child: Row(
                          children: [
                            buildTableHeader("Chit ID", width),
                            buildTableHeader("Group ID/\nTicket No", width),
                            buildTableHeader("Balance", width),
                          ],
                        ),
                      ),

                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: chitBalances.length,
                        itemBuilder: (context, index) {
                          final row = chitBalances[index];
                          return Container(
                            color:
                                index.isEven ? Colors.grey[100] : Colors.white,
                            padding: EdgeInsets.symmetric(
                                vertical: height * 0.015,
                                horizontal: width * 0.02),
                            child: Row(
                              children: [
                                buildTableCell(row['chit'], width),
                                buildTableCell(row['group'], width),
                                buildTableCell(
                                    row['balance'].toString(), width),
                              ],
                            ),
                          );
                        },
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
