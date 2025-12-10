import 'dart:async';

import 'package:microfinsoft_flutter/staff/menu_screens/VIEW&STATEMENT/loanrepayment1.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/VIEW&STATEMENT/legerview1.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class extractreport extends StatefulWidget {
  const extractreport({super.key});

  @override
  State<extractreport> createState() => _LedgerViewState();
}

class _LedgerViewState extends State<extractreport> {
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _groupController = TextEditingController();

  final TextEditingController _dateController = TextEditingController();

  bool shouldFetchSuggestions = true;   //  FIX 1

  List<dynamic> _foundCustomers = [];

  String _activeSearchField = '';

  bool isDataLoading = false;
  String? token, deviceId, lt, ln, cid;

  final FocusNode _chitIdFocusNode = FocusNode();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _groupFocusNode = FocusNode();

  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _setupFocusListeners();
    _setupTextControllers();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      token = prefs.getString('token') ?? '';
      deviceId = prefs.getString('device_id') ?? '12345';
      lt = prefs.getString('lt') ?? '145';
      ln = prefs.getString('ln') ?? '145';
      cid = prefs.getString('cid') ?? '21472147';
    });
  }

  // Focus handling
  void _setupFocusListeners() {
    _chitIdFocusNode.addListener(() {
      if (_chitIdFocusNode.hasFocus) {
        _activeSearchField = 'chit_id';
        if (_chitIdController.text.isNotEmpty) {
          _filterData(_chitIdController.text, 'chit_id');
        }
      }
    });

    _nameFocusNode.addListener(() {
      if (_nameFocusNode.hasFocus) {
        _activeSearchField = 'name';
        if (_nameController.text.isNotEmpty) {
          _filterData(_nameController.text, 'name');
        }
      }
    });

    _groupFocusNode.addListener(() {
      if (_groupFocusNode.hasFocus) {
        _activeSearchField = 'group';
        if (_groupController.text.isNotEmpty) {
          _filterData(_groupController.text, 'group');
        }
      }
    });
  }

  void _setupTextControllers() {
    _chitIdController.addListener(() {
      if (_chitIdFocusNode.hasFocus) {
        _filterDataWithDebounce(_chitIdController.text, 'chit_id');
      }
    });

    _nameController.addListener(() {
      if (_nameFocusNode.hasFocus) {
        _filterDataWithDebounce(_nameController.text, 'name');
      }
    });

    _groupController.addListener(() {
      if (_groupFocusNode.hasFocus) {
        _filterDataWithDebounce(_groupController.text, 'group');
      }
    });
  }

  void _filterDataWithDebounce(String searchTerm, String searchField) {
    if (!shouldFetchSuggestions) return;   // FIX 2

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _filterData(searchTerm, searchField);
    });
  }

  // Unified fetch logic with FIX
  Future<void> _fetchDataForField(String searchTerm, String searchField) async {
    if (!shouldFetchSuggestions) return;   // FIX 3
    if (token == null || deviceId == null) return;

    setState(() => isDataLoading = true);

    try {
      final body = {
        'lt': lt!,
        'ln': ln!,
        'device_id': deviceId!,
        'cid': cid!,
        'type': '117',
      };

      if (searchField == 'chit_id') body['loan_id'] = searchTerm;
      if (searchField == 'name') body['name'] = searchTerm;
      if (searchField == 'group') body['group_name'] = searchTerm;

      final response = await http.post(
        Uri.parse("https://microfinsoft.com/wapp/api/mobile/"),
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          "Authorization": "Bearer $token",
        },
        body: body,
      );

      final data = json.decode(response.body);

      List<dynamic> results = [];

      if (data["status"] == true) {
        if (searchField == "group" &&
            data.containsKey("groups") &&
            data["groups"] is List) {
          List<dynamic> loans = [];
          for (var g in data["groups"]) {
            if (g["loans"] is List) loans.addAll(g["loans"]);
          }
          results = loans;
        } else if (searchField == "name" &&
            data.containsKey("loans") &&
            data["loans"] is List) {
          results = data["loans"];
        } else if (searchField == "chit_id" &&
            data.containsKey("auto_fill")) {
          results = [data["auto_fill"]];
        } else if (data["data"] is List) {
          results = data["data"];
        }
      }

      setState(() => _foundCustomers = results);
    } catch (e) {
      setState(() => _foundCustomers = []);
    }

    setState(() => isDataLoading = false);
  }

  void _filterData(String searchTerm, String searchField) {
    if (!shouldFetchSuggestions) return;   // FIX 4

    if (searchTerm.isEmpty) {
      setState(() => _foundCustomers = []);
      return;
    }

    _fetchDataForField(searchTerm, searchField);
  }
  // When user selects a suggestion
  void _onCustomerSelected(dynamic customer, int index) {
    try {
      // Disable suggestions temporarily (MAIN FIX)
      shouldFetchSuggestions = false;

      setState(() {
        _chitIdController.text = customer['loan_id']?.toString() ?? '';
        _nameController.text =
            customer['name']?.toString() ?? customer['sub_name']?.toString() ?? '';

        if (customer['group_name'] != null) {
          _groupController.text = customer['group_name'].toString();
        } else if (customer['group_id'] != null) {
          _groupController.text = customer['group_id'].toString();
        } else {
          _groupController.text = "";
        }

        _foundCustomers = [];
      });

      // DO NOT jump focus (you selected Option 2)
      // Just close suggestions properly.

      Future.delayed(const Duration(milliseconds: 400), () {
        shouldFetchSuggestions = true;
      });
    } catch (e) {
      _showError("Selection error");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  // Date Picker
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = "${picked.toLocal()}".split(" ")[0];
      });
    }
  }

  void _validateAndProceed() {
    if (_chitIdController.text.isEmpty || _nameController.text.isEmpty) {
      _showError("Please fill Loan ID and Name");
      return;
    }

    // Disable suggestions completely once user proceeds
    shouldFetchSuggestions = false;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExtractReport1(
          chitId: _chitIdController.text,
          subscriberName: _nameController.text,
          groupName: _groupController.text,
          date: _dateController.text,
        ),
      ),
    );
  }

  // Build suggestions list
  Widget _buildSuggestionList({required double height}) {
    if (_foundCustomers.isEmpty ||
        (!_chitIdFocusNode.hasFocus &&
            !_nameFocusNode.hasFocus &&
            !_groupFocusNode.hasFocus)) {
      return Container();
    }

    return Container(
      margin: const EdgeInsets.only(top: 4),
      constraints: BoxConstraints(maxHeight: height * 0.25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 5),
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final customer = _foundCustomers[index];

          String displayText =
              "Loan ID: ${customer['loan_id'] ?? 'N/A'} | "
              "Name: ${customer['name'] ?? customer['sub_name'] ?? 'N/A'} | "
              "Group: ${customer['group_name'] ?? customer['group_id'] ?? 'N/A'}";

          return ListTile(
            onTap: () => _onCustomerSelected(customer, index),
            title: Text(displayText,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Loan Repayment Schedule",
          style: GoogleFonts.nunito(
            fontSize: width * 0.050,
            color: const Color(0xff1A237E),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(width * 0.04),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // GROUP FIELD
              TextField(
                controller: _groupController,
                focusNode: _groupFocusNode,
                decoration: InputDecoration(
                  hintText: "Group Name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _groupFocusNode.hasFocus)
                _buildSuggestionList(height: height),

              const SizedBox(height: 20),

              // LOAN ID
              TextField(
                controller: _chitIdController,
                focusNode: _chitIdFocusNode,
                decoration: InputDecoration(
                  hintText: "Loan ID",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _chitIdFocusNode.hasFocus)
                _buildSuggestionList(height: height),

              const SizedBox(height: 20),

              // NAME
              TextField(
                controller: _nameController,
                focusNode: _nameFocusNode,
                decoration: InputDecoration(
                  hintText: "Name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _nameFocusNode.hasFocus)
                _buildSuggestionList(height: height),

              const SizedBox(height: 40),

              // BUTTON
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _validateAndProceed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text("Get Report",
                      style: GoogleFonts.nunito(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),

              if (isDataLoading)
                const SizedBox(
                  height: 40,
                  child: Center(child: CircularProgressIndicator()),
                )
            ],
          ),
        ),
      ),
    );
  }
}
