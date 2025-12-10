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
  String errorMessage = "";

  List<Map<String, dynamic>> chitBalances = [];

  // Suggestions
  List<Map<String, dynamic>> searchSuggestions = [];
  bool isSearching = false;
  Timer? _debounce;
  String? searchError;

  // IMPORTANT FIX FLAG
  bool shouldFetchSuggestions = true;

  // login params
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

  Future<void> _loadLoginParams() async {
    lt = await AuthService.getLt();
    ln = await AuthService.getLn();
    deviceId = await AuthService.getDeviceId();
    cid = await AuthService.getCid();
    token = await AuthService.getToken();
    setState(() {});
  }

  // --------- DEBOUNCE + FIX ----------
  void _onChitControllerChange() {
    if (!shouldFetchSuggestions) return;

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    if (_chitController.text.isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 400), () {
        _fetchSuggestions(_chitController.text.trim());
      });
    } else {
      setState(() {
        searchSuggestions = [];
        searchError = null;
      });
    }
  }

  // ---------- FETCH SUGGESTIONS ----------
  Future<void> _fetchSuggestions(String searchText) async {
    if (!shouldFetchSuggestions) return;

    if (searchText.isEmpty) {
      setState(() {
        searchSuggestions = [];
        searchError = null;
        isSearching = false;
      });
      return;
    }

    if (lt == null || ln == null || deviceId == null || cid == null || token == null) {
      setState(() => searchError = "Login details missing.");
      return;
    }

    setState(() {
      isSearching = true;
      searchSuggestions = [];
      searchError = null;
    });

    try {
      final response = await http.post(
        Uri.parse("https://microfinsoft.com/wapp/api/mobile/"),
        body: {
          "type": "102",
          "lt": lt!,
          "ln": ln!,
          "device_id": deviceId!,
          "cid": cid!,
          "token": token!,
          "search": searchText
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);

        if (jsonResponse["status"] == true && jsonResponse["data"] != null) {
          final List list = jsonResponse["data"];

          final filtered = list
              .map((e) => e as Map<String, dynamic>)
              .where((item) {
                final loanId = item["loan_id"]?.toString().trim() ?? "";
                final name = item["name"]?.toString().trim() ?? "";
                return loanId.startsWith(searchText) ||
                       name.toLowerCase().contains(searchText.toLowerCase());
              })
              .toList();

          setState(() {
            searchSuggestions = filtered;
            searchError = filtered.isEmpty ? "No matching Loan IDs found." : null;
          });
        } else {
          setState(() => searchError = "No results found.");
        }
      } else {
        setState(() => searchError = "Failed (${response.statusCode})");
      }
    } catch (e) {
      setState(() => searchError = "Error: ${e.toString()}");
    } finally {
      setState(() => isSearching = false);
    }
  }

  // ---------- SUGGESTION SELECT FIX ----------
  void _onSuggestionSelected(Map<String, dynamic> suggestion) {
    shouldFetchSuggestions = false;  // STOP suggestion fetching temporarily

    _chitController.text = suggestion["loan_id"]?.toString().trim() ?? "";

    setState(() {
      searchSuggestions = [];
      searchError = null;
    });

    // Re-enable suggestions later
    Future.delayed(const Duration(milliseconds: 300), () {
      shouldFetchSuggestions = true;
    });
  }

  // ---------- FETCH CHIT BALANCE ----------
  Future<void> _fetchChitBalance() async {
    setState(() {
      isLoading = true;
      showReport = false;
      errorMessage = "";
      chitBalances = [];
      searchSuggestions = [];
      searchError = null;
    });

    // PREVENT SUGGESTIONS WHILE SEARCHING
    shouldFetchSuggestions = false;

    Future.delayed(const Duration(milliseconds: 500), () {
      shouldFetchSuggestions = true;
    });

    try {
      final chitId = _chitController.text.trim();

      if (chitId.isEmpty) {
        setState(() {
          errorMessage = "Please enter a Loan ID.";
          isLoading = false;
        });
        return;
      }

      final response = await http.post(
        Uri.parse("https://microfinsoft.com/wapp/api/mobile/"),
        body: {
          "type": "119",
          "loan_id": chitId,
          "lt": lt!,
          "ln": ln!,
          "device_id": deviceId!,
          "cid": cid!,
          "token": token!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data["status"] == "success") {
          final chitID = data["loan_id"]?.toString() ?? "N/A";
          final groupId = data["group_name"]?.toString() ?? "N/A";
          final ticketNo = data["name"]?.toString() ?? "N/A";
          final balance = data["balance"] ?? 0;

          setState(() {
            chitBalances = [
              {
                "chit": "$chitID\n$ticketNo",
                "group": groupId,
                "balance": balance,
              }
            ];
            showReport = true;
          });
        } else {
          setState(() {
            errorMessage = data["message"]?.toString() ?? "No data for this Loan ID.";
          });
        }
      } else {
        setState(() => errorMessage = "Failed (${response.statusCode})");
      }
    } catch (e) {
      setState(() => errorMessage = "Error: ${e.toString()}");
    } finally {
      setState(() => isLoading = false);
    }
  }

  // ---------- BUILD UI ----------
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
          "Loan Balance",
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
              Text("Loan ID",
                style: GoogleFonts.nunito(
                  fontSize: width * 0.05,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: height * 0.03),

              TextField(
                controller: _chitController,
                decoration: InputDecoration(
                  labelText: "Enter Loan ID",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onChanged: (_) {
                  setState(() {
                    showReport = false;
                    errorMessage = "";
                  });
                },
              ),

              // SUGGESTION AREA
              if (isSearching)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Color(0xff1A237E),
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                )
              else if (searchError != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      searchError!,
                      style: GoogleFonts.nunito(
                        color: Colors.orange,
                        fontSize: width * 0.04,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              else if (searchSuggestions.isNotEmpty)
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

                      final displayText =
                          "${suggestion["loan_id"]} - ${suggestion["name"]}";

                      return InkWell(
                        onTap: () => _onSuggestionSelected(suggestion),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                          color: index.isEven ? Colors.grey[50] : Colors.white,
                          child: Text(
                            displayText,
                            style: GoogleFonts.nunito(fontSize: width * 0.04),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              SizedBox(height: height * 0.02),

              Center(
                child: ElevatedButton(
                  onPressed: isLoading ? null : _fetchChitBalance,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xff1A237E),
                  ),
                  child: isLoading
                      ? SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ))
                      : Text(
                          "Search",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              if (errorMessage.isNotEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      errorMessage,
                      style: GoogleFonts.nunito(
                        color: Colors.red,
                        fontSize: width * 0.04,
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
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Color(0xff1A237E),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(8),
                            topRight: Radius.circular(8),
                          ),
                        ),
                        padding: EdgeInsets.all(12),
                        child: Row(
                          children: [
                            buildTableHeader("Loan ID/\nName", width),
                            buildTableHeader("Group Name", width),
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
                            padding: EdgeInsets.all(12),
                            color: index.isEven ? Colors.grey[100] : Colors.white,
                            child: Row(
                              children: [
                                buildTableCell(row["chit"], width),
                                buildTableCell(row["group"], width),
                                buildTableCell(row["balance"].toString(), width),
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
          fontWeight: FontWeight.bold,
          fontSize: width * 0.035,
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
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          fontSize: width * 0.035,
          color: color ?? Colors.black,
        ),
      ),
    );
  }
}
