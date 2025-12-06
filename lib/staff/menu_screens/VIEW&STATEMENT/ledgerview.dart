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

  List<dynamic> _allData = [];
  List<dynamic> _foundCustomers = [];
  // ignore: unused_field
  int? _selectedIndex;

  String _activeSearchField = '';
  bool isDataLoading = false;
  String? token;
  String? deviceId;
  String? lt;
  String? ln;
  String? cid;

  final FocusNode _chitIdFocusNode = FocusNode();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _groupFocusNode = FocusNode();

  // Timer for debouncing search
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _setupFocusListeners();
    _setupTextControllers();
  }

  void _setupFocusListeners() {
    _chitIdFocusNode.addListener(() {
      if (_chitIdFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'chit_id');
        if (_chitIdController.text.isNotEmpty) {
          _filterData(_chitIdController.text, 'chit_id');
        }
      }
    });

    _nameFocusNode.addListener(() {
      if (_nameFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'name');
        if (_nameController.text.isNotEmpty) {
          _filterData(_nameController.text, 'name');
        }
      }
    });

    _groupFocusNode.addListener(() {
      if (_groupFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'group');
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
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }
    
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _filterData(searchTerm, searchField);
    });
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

  Future<void> _fetchDataForField(String searchTerm, String searchField) async {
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

      // Add search parameter based on field
      if (searchField == 'chit_id' && searchTerm.isNotEmpty) {
        body['loan_id'] = searchTerm;
      } else if (searchField == 'name' && searchTerm.isNotEmpty) {
        body['name'] = searchTerm;
      } else if (searchField == 'group' && searchTerm.isNotEmpty) {
        body['group_id'] = searchTerm;
      }

      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("API Response for $searchField ($searchTerm): $data");

        if (data['status'] == true) {
          if (searchField == 'name') {
            // Handle name search response
            if (data.containsKey('loans') && data['loans'] is List) {
              setState(() {
                _foundCustomers = data['loans'];
              });
            } else {
              setState(() => _foundCustomers = []);
            }
          } else {
            // Handle loan_id or group_id search response
            if (data.containsKey('auto_fill') && data['auto_fill'] is Map) {
              setState(() {
                _foundCustomers = [data['auto_fill']];
              });
            } else {
              setState(() => _foundCustomers = []);
            }
          }
        } else {
          setState(() => _foundCustomers = []);
        }
      } else {
        setState(() => _foundCustomers = []);
        _showError('Server error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() => _foundCustomers = []);
      _showError('Network error: $e');
    } finally {
      setState(() => isDataLoading = false);
    }
  }

  void _filterData(String searchTerm, String searchField) {
    if (searchTerm.isEmpty) {
      setState(() => _foundCustomers = []);
      return;
    }

    // Call API for search
    _fetchDataForField(searchTerm, searchField);
  }

  void _onCustomerSelected(dynamic customer, int index) {
    try {
      // Determine which fields to fill based on what we searched
      if (_activeSearchField == 'chit_id') {
        // When selecting from loan_id search
        setState(() {
          _chitIdController.text = customer['loan_id']?.toString() ?? '';
          _nameController.text = customer['name']?.toString() ?? '';
          _groupController.text = customer['group_name']?.toString() ?? '';
          _selectedIndex = index;
          _foundCustomers = [];
        });
        _nameFocusNode.requestFocus();
      } else if (_activeSearchField == 'name') {
        // When selecting from name search
        setState(() {
          _chitIdController.text = customer['loan_id']?.toString() ?? '';
          _nameController.text = customer['name']?.toString() ?? '';
          _groupController.text = customer['group_name']?.toString() ?? '';
          _selectedIndex = index;
          _foundCustomers = [];
        });
        _groupFocusNode.requestFocus();
      } else if (_activeSearchField == 'group') {
        // When selecting from group search
        setState(() {
          _chitIdController.text = customer['loan_id']?.toString() ?? '';
          _nameController.text = customer['name']?.toString() ?? '';
          _groupController.text = customer['group_name']?.toString() ?? '';
          _selectedIndex = index;
          _foundCustomers = [];
        });
        // No focus change needed, or could move to date field
        _groupFocusNode.unfocus();
      }
    } catch (_) {
      _showError('Error selecting customer');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = "${picked.toLocal()}".split(' ')[0];
      });
    }
  }

  void _validateAndProceed() {
    if (_chitIdController.text.isEmpty ||
        _nameController.text.isEmpty ||
        _groupController.text.isEmpty ||
        _dateController.text.isEmpty) {
      _showError('Please fill all fields to proceed');
      return;
    }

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
      constraints: BoxConstraints(maxHeight: height * 0.25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            blurRadius: 5,
          )
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final customer = _foundCustomers[index];
          String displayText = '';
          String subtitleText = '';

          try {
            if (_activeSearchField == 'name') {
              // Format for name search results
              displayText =
                  'Loan ID: ${customer['loan_id'] ?? 'N/A'} | Name: ${customer['name'] ?? 'N/A'} | Group: ${customer['group_name'] ?? 'N/A'}';
            } else {
              // Format for loan_id or group_id search results
              displayText =
                  'Loan ID: ${customer['loan_id'] ?? 'N/A'} | Name: ${customer['name'] ?? 'N/A'} | Group: ${customer['group_name'] ?? 'N/A'}';
            }
          } catch (_) {
            displayText = 'Error loading data';
            subtitleText = 'Tap to try again';
          }

          return ListTile(
            onTap: () => _onCustomerSelected(customer, index),
            title: Text(displayText,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            subtitle: subtitleText.isNotEmpty ? Text(subtitleText) : null,
          );
        },
      ),
    );
  }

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
          "Ledger View",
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
              TextField(
                controller: _dateController,
                readOnly: true,
                decoration: InputDecoration(
                  hintText: "Select Date",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  suffixIcon: _dateController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () => _dateController.clear(),
                        )
                      : const Icon(Icons.calendar_today, color: Colors.grey),
                ),
                onTap: _selectDate,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _groupController,
                focusNode: _groupFocusNode,
                decoration: InputDecoration(
                  hintText: "Group ID",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _groupFocusNode.hasFocus)
                _buildSuggestionList(height: height),
              const SizedBox(height: 20),
              TextField(
                controller: _chitIdController,
                focusNode: _chitIdFocusNode,
                decoration: InputDecoration(
                  hintText: "Loan ID",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _chitIdFocusNode.hasFocus)
                _buildSuggestionList(height: height),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                focusNode: _nameFocusNode,
                decoration: InputDecoration(
                  hintText: "Name",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _nameFocusNode.hasFocus)
                _buildSuggestionList(height: height),
              const SizedBox(height: 40),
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
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}