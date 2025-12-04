import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'legerview1.dart';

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
    Future.delayed(const Duration(milliseconds: 300), () {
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
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      token = prefs.getString('token') ?? '';
      deviceId = prefs.getString('device_id') ?? '1234';
      lt = prefs.getString('lt') ?? '12345';
      ln = prefs.getString('ln') ?? '12345';
      cid = prefs.getString('cid') ?? '98387658';
    });
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    if (token == null || deviceId == null) return;

    setState(() => isDataLoading = true);

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: {
          'lt': lt!,
          'ln': ln!,
          'device_id': "12345",
          'cid': cid!,
          'type': '67',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("Data:$data");

        if (data['data'] != null && data['data'] is List) {
          setState(() {
            _allData = data['data'];
            _foundCustomers = [];
          });
        } else {
          setState(() {
            _allData = [];
            _foundCustomers = [];
          });
          _showError('No data available from server');
        }
      } else {
        setState(() {
          _allData = [];
          _foundCustomers = [];
        });
        _showError('Server error: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _allData = [];
        _foundCustomers = [];
      });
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

    List<dynamic> results = _allData.where((item) {
      try {
        Map<String, dynamic> basicInfo = _extractBasicInfo(item);

        if (searchField == 'chit_id') {
          final chitId = basicInfo['chit_id']?.toString() ?? '';
          return chitId.toLowerCase().contains(searchTerm.toLowerCase());
        } else if (searchField == 'name') {
          final name = basicInfo['subscriber_name']?.toString() ??
              basicInfo['customer_name']?.toString() ??
              '';
          return name.toLowerCase().contains(searchTerm.toLowerCase());
        } else if (searchField == 'group') {
          final group = basicInfo['group_name']?.toString() ?? '';
          return group.toLowerCase().contains(searchTerm.toLowerCase());
        }
      } catch (_) {
        return false;
      }
      return false;
    }).toList();

    setState(() => _foundCustomers = results);
  }

  Map<String, dynamic> _extractBasicInfo(dynamic item) {
    if (item is Map<String, dynamic>) {
      if (item.containsKey('basic_info') &&
          item['basic_info'] is Map<String, dynamic>) {
        return item['basic_info'];
      } else {
        return item;
      }
    }
    return {};
  }

  void _onCustomerSelected(dynamic customer, int index) {
    try {
      Map<String, dynamic> basicInfo = _extractBasicInfo(customer);

      // Autofill all three fields
      setState(() {
         _groupController.text = basicInfo['group_name']?.toString() ?? '';
        _chitIdController.text = basicInfo['chit_id']?.toString() ?? '';
        _nameController.text = basicInfo['subscriber_name']?.toString() ??
            basicInfo['customer_name']?.toString() ??
            '';
       
        _selectedIndex = index;
        _foundCustomers = [];
      });

      // Set focus to next logical field
      if (_activeSearchField == 'chit_id') {
        _nameFocusNode.requestFocus();
      } else if (_activeSearchField == 'name') {
        _groupFocusNode.requestFocus();
      } else {
        _chitIdFocusNode.unfocus();
        _nameFocusNode.unfocus();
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
            Map<String, dynamic> basicInfo = _extractBasicInfo(customer);

            displayText =
                'Chit ID: ${basicInfo['chit_id'] ?? 'N/A'} | Name: ${basicInfo['subscriber_name'] ?? basicInfo['customer_name'] ?? 'N/A'} | Group: ${basicInfo['group_name'] ?? 'N/A'}';
          } catch (_) {
            displayText = 'Error loading data';
            subtitleText = 'Tap to try again';
          }

          return ListTile(
            onTap: () => _onCustomerSelected(customer, index),
            title: Text(displayText,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            subtitle:
                subtitleText.isNotEmpty ? Text(subtitleText) : null,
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
                  hintText: "Group",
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
                  hintText: "Chit ID",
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
            ],
          ),
        ),
      ),
    );
  }
}
