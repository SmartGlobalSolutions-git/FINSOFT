import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'legerview1.dart';
import 'dart:async';

class LedgerView extends StatefulWidget {
  const LedgerView({super.key});

  @override
  State<LedgerView> createState() => _LedgerViewState();
}

class _LedgerViewState extends State<LedgerView> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _groupController = TextEditingController();

  List<dynamic> _foundCustomers = [];
  int? _selectedIndex;

  String _activeSearchField = '';

  bool shouldFetchSuggestions = true; // MAIN FIX
  bool isDataLoading = false;

  String? token;
  String? deviceId;
  String? lt;
  String? ln;
  String? cid;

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

  @override
  void dispose() {
    _dateController.dispose();
    _chitIdController.dispose();
    _nameController.dispose();
    _groupController.dispose();
    _chitIdFocusNode.dispose();
    _nameFocusNode.dispose();
    _groupFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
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

  // ------------------- AUTOFILL FIX BLOCKERS ---------------------

  void _filterDataWithDebounce(String searchTerm, String searchField) {
    if (!shouldFetchSuggestions) return; // FIX

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _filterData(searchTerm, searchField);
    });
  }

  void _filterData(String searchTerm, String searchField) {
    if (!shouldFetchSuggestions) return; // FIX

    if (searchTerm.isEmpty) {
      setState(() => _foundCustomers = []);
      return;
    }
    _fetchDataForField(searchTerm, searchField);
  }

  Future<void> _fetchDataForField(String searchTerm, String searchField) async {
    if (!shouldFetchSuggestions) return; // FIX

    if (token == null || deviceId == null) return;

    setState(() => isDataLoading = true);

    try {
      Map<String, String> body = {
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
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: body,
      );

      final data = json.decode(response.body);

      List<dynamic> results = [];

      if (searchField == 'group' &&
          data['groups'] is List) {
        for (var g in data['groups']) {
          if (g['loans'] is List) {
            results.addAll(g['loans']);
          }
        }
      } else if (searchField == 'name' && data['loans'] is List) {
        results = data['loans'];
      } else if (searchField == 'chit_id' &&
          data['auto_fill'] is Map) {
        results = [data['auto_fill']];
      } else if (data['data'] is List) {
        results = data['data'];
      }

      setState(() => _foundCustomers = results);
    } catch (e) {
      setState(() => _foundCustomers = []);
      _showError("Network error: $e");
    }

    setState(() => isDataLoading = false);
  }

  // ---------------------------------------------------------------

  void _onCustomerSelected(dynamic customer, int index) {
    try {
      shouldFetchSuggestions = false; // FIX disable temporary

      setState(() {
        _chitIdController.text = customer['loan_id']?.toString() ?? '';
        _nameController.text =
            customer['name']?.toString() ??
            customer['sub_name']?.toString() ??
            '';
        _groupController.text =
            customer['group_name']?.toString() ??
            customer['group_id']?.toString() ??
            '';

        _selectedIndex = index;
        _foundCustomers = [];
      });

      // DO NOT jump focus (your Option 2)
      Future.delayed(const Duration(milliseconds: 400), () {
        shouldFetchSuggestions = true;
      });
    } catch (_) {
      _showError("Error selecting customer");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _validateAndProceed() {
    if (_chitIdController.text.isEmpty ||
        _nameController.text.isEmpty) {
      _showError("Please fill Loan ID & Name");
      return;
    }

    shouldFetchSuggestions = false; // FIX disable fully on submit

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LedgerView1(
          chitId: _chitIdController.text,
          subscriberName: _nameController.text,
          groupName: _groupController.text,
          date: _dateController.text,
        ),
      ),
    );
  }

  Widget _buildSuggestionList({required double height}) {
    if (_foundCustomers.isEmpty ||
        (!_chitIdFocusNode.hasFocus &&
            !_nameFocusNode.hasFocus &&
            !_groupFocusNode.hasFocus)) {
      return Container();
    }

    return Container(
      margin: const EdgeInsets.only(top: 4),
      constraints: BoxConstraints(
  maxHeight: MediaQuery.of(context).viewInsets.bottom > 0
      ? height * 0.1   // smaller height when keyboard is open
      : height * 0.30,  // bigger height normally
),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 6),
        ],
      ),
      child: ListView.builder(
        itemCount: _foundCustomers.length,
        itemBuilder: (_, index) {
          final c = _foundCustomers[index];
          String text =
              "Loan ID: ${c['loan_id']} | "
              "Name: ${c['name'] ?? c['sub_name']} | "
              "Group: ${c['group_name'] ?? c['group_id']}";

          return ListTile(
            onTap: () => _onCustomerSelected(c, index),
            title: Text(text,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        title: Text("Ledger View",
            style: GoogleFonts.nunito(
                fontSize: w * 0.05,
                fontWeight: FontWeight.bold,
                color: const Color(0xff1A237E))),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: SingleChildScrollView(
        padding: EdgeInsets.all(w * 0.04),
        child: Column(
          children: [

            const SizedBox(height: 20),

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
              _buildSuggestionList(height: h),

            const SizedBox(height: 20),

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
              _buildSuggestionList(height: h),

            const SizedBox(height: 20),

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
              _buildSuggestionList(height: h),

            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _validateAndProceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: Text("Get Report",
                    style: GoogleFonts.nunito(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            if (isDataLoading)
              const Padding(
                padding: EdgeInsets.all(10),
                child: CircularProgressIndicator(),
              )
          ],
        ),
      ),
    );
  }
}
