import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ChitStatementScreen extends StatefulWidget {
  const ChitStatementScreen({super.key});

  @override
  State<ChitStatementScreen> createState() => _ChitStatementScreenState();
}

class _ChitStatementScreenState extends State<ChitStatementScreen> {
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _groupController = TextEditingController();

  final FocusNode _chitIdFocusNode = FocusNode();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _groupFocusNode = FocusNode();

  bool showReport = false;
  bool isDataLoading = false;
  late String todayDate;
  Map<String, dynamic>? apiResponse;
  String? errorMessage;

  List<dynamic> _allData = [];
  List<dynamic> _foundCustomers = [];
  String _activeSearchField = '';

  // API params
  String? lt, ln, deviceId, cid, token;
  int? uid;

  @override
  void initState() {
    super.initState();
    todayDate = DateFormat('dd/MM/yyyy').format(DateTime.now());
    _loadApiParams();
    _setupFocusListeners();
    _setupTextControllers();
  }

  Future<void> _loadApiParams() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      lt = prefs.getString('lt');
      ln = prefs.getString('ln');
      deviceId = prefs.getString('deviceId') ?? '12345';
      cid = prefs.getString('cid');
      token = prefs.getString('token');
      uid = prefs.getInt('uid');
    });
    _fetchAllData();
  }

  /// Autofill data (type: 67)
  Future<void> _fetchAllData() async {
    if (lt == null || ln == null || deviceId == null || cid == null || token == null) return;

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
          'device_id': deviceId!,
          'cid': cid!,
          'type': '67',
        },

      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("autofill:$data");
        if (data['data'] != null && data['data'] is List) {
          setState(() => _allData = data['data']);
        }
      }
    } catch (_) {} finally {
      setState(() => isDataLoading = false);
    }
  }

  void _setupFocusListeners() {
    _chitIdFocusNode.addListener(() {
      if (_chitIdFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'chit_id');
        _filterData(_chitIdController.text, 'chit_id');
      }
    });
    _nameFocusNode.addListener(() {
      if (_nameFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'name');
        _filterData(_nameController.text, 'name');
      }
    });
    _groupFocusNode.addListener(() {
      if (_groupFocusNode.hasFocus) {
        setState(() => _activeSearchField = 'group');
        _filterData(_groupController.text, 'group');
      }
    });
  }

  void _setupTextControllers() {
    _chitIdController.addListener(() {
      if (_chitIdFocusNode.hasFocus) _filterDataWithDebounce(_chitIdController.text, 'chit_id');
    });
    _nameController.addListener(() {
      if (_nameFocusNode.hasFocus) _filterDataWithDebounce(_nameController.text, 'name');
    });
    _groupController.addListener(() {
      if (_groupFocusNode.hasFocus) _filterDataWithDebounce(_groupController.text, 'group');
    });
  }

  void _filterDataWithDebounce(String term, String field) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _filterData(term, field);
    });
  }

  void _filterData(String term, String field) {
    if (term.isEmpty) {
      setState(() => _foundCustomers = []);
      return;
    }

    List<dynamic> results = _allData.where((item) {
      final info = _extractBasicInfo(item);
      if (field == 'chit_id') {
        return info['chit_id']?.toString().toLowerCase().contains(term.toLowerCase()) ?? false;
      } else if (field == 'name') {
        return (info['subscriber_name'] ?? info['customer_name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(term.toLowerCase());
      } else if (field == 'group') {
        return (info['group_name'] ?? '').toString().toLowerCase().contains(term.toLowerCase());
      }
      return false;
    }).toList();

    setState(() => _foundCustomers = results);
  }

  Map<String, dynamic> _extractBasicInfo(dynamic item) {
    if (item is Map<String, dynamic>) {
      if (item.containsKey('basic_info') && item['basic_info'] is Map<String, dynamic>) {
        return item['basic_info'];
      } else {
        return item;
      }
    }
    return {};
  }

  void _onCustomerSelected(dynamic customer) {
    final info = _extractBasicInfo(customer);
    setState(() {
      _groupController.text = info['group_name']?.toString() ?? '';
      _chitIdController.text = info['chit_id']?.toString() ?? '';
      _nameController.text = info['subscriber_name']?.toString() ?? info['customer_name']?.toString() ?? '';
      _foundCustomers = [];
    });
    FocusScope.of(context).unfocus();
  }

  /// Get Report (type: 63)
  Future<void> fetchChitData(String chitId) async {
    const apiUrl = 'https://chitsoft.in/wapp/api/chit_api/';

    if (lt == null || ln == null || deviceId == null || cid == null || token == null || uid == null) {
      setState(() {
        errorMessage = "Missing API parameters. Please login again.";
        showReport = false;
      });
      return;
    }

    final bodyParams = {
      'lt': lt!,
      'ln': ln!,
      'device_id': deviceId!,
      'cid': cid!,
      'type': '63',
      'token': token!,
      'uid': uid.toString(),
      'chit_id': chitId,
    };

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: bodyParams,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true && data['data'] != null) {
          setState(() {
            apiResponse = data['data'];
            errorMessage = null;
            showReport = true;
          });
        } else {
          setState(() {
            errorMessage = data['message'] ?? 'Failed to load data';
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
        errorMessage = 'Error fetching data: $e';
        showReport = false;
      });
    }
  }

  Widget _buildSuggestionList(double height) {
    if (_foundCustomers.isEmpty) return Container();
    return Container(
      margin: const EdgeInsets.only(top: 4),
      constraints: BoxConstraints(maxHeight: height * 0.25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 5)],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final info = _extractBasicInfo(_foundCustomers[index]);
          return ListTile(
            onTap: () => _onCustomerSelected(_foundCustomers[index]),
            title: Text(
              "Chit ID: ${info['chit_id'] ?? ''} | Name: ${info['subscriber_name'] ?? info['customer_name'] ?? ''} | Group: ${info['group_name'] ?? ''}",
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Loan Statement",
            style: GoogleFonts.nunito(fontSize: width * 0.05, color: const Color(0xff1A237E))),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group
            TextField(
              controller: _groupController,
              focusNode: _groupFocusNode,
              decoration: InputDecoration(
                labelText: "Group",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _groupFocusNode.hasFocus) _buildSuggestionList(height),
            const SizedBox(height: 15),

            // Chit ID
            TextField(
              controller: _chitIdController,
              focusNode: _chitIdFocusNode,
              decoration: InputDecoration(
                labelText: "Loan ID",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _chitIdFocusNode.hasFocus) _buildSuggestionList(height),
            const SizedBox(height: 15),

            // Name
            TextField(
              controller: _nameController,
              focusNode: _nameFocusNode,
              decoration: InputDecoration(
                labelText: "Name",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _nameFocusNode.hasFocus) _buildSuggestionList(height),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () {
                  if (_chitIdController.text.isNotEmpty) {
                    fetchChitData(_chitIdController.text);
                  } else {
                    setState(() => errorMessage = 'Please enter Loan ID');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: Text("Get Report",
                    style: GoogleFonts.nunito(
                        fontSize: width * 0.045, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),

            if (errorMessage != null)
              Text(errorMessage!, style: GoogleFonts.nunito(color: Colors.red, fontSize: width * 0.04)),

            if (showReport && apiResponse != null) _buildReport(width, height),
          ],
        ),
      ),
    );
  }

  Widget _buildReport(double width, double height) {
    final data = apiResponse!;
    return Column(
      children: [
        Row(
          children: [
            Text("Loan Statement",
                style: GoogleFonts.nunito(
                    fontSize: width * 0.045, fontWeight: FontWeight.bold, color: const Color(0xff1A237E))),
            const Spacer(),
            Text(data['report_date'] ?? todayDate,
                style: GoogleFonts.nunito(fontSize: width * 0.04, color: Colors.orange)),
          ],
        ),
        const SizedBox(height: 10),
        _buildCustomerInfoCard(width, data),
        const SizedBox(height: 20),
        _transactionTable(width, data),
      ],
    );
  }

  /// 🔹 CUSTOMER INFO SECTION (from first version)
  Widget _buildCustomerInfoCard(double width, Map<String, dynamic> data) {
    final info = data['customer_info'] ?? {};
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: EdgeInsets.all(width * 0.03),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(2),
            2: FlexColumnWidth(2),
            3: FlexColumnWidth(2),
          },
          children: [
            _tableDetailRow("Name", info['name'] ?? 'N/A', "CD", info['cd_date'] ?? 'N/A', width),
            _tableDetailRow("Group", info['group'] ?? 'N/A', "TD", info['td_date'] ?? 'N/A', width),
            _tableDetailRow("Loan ID", info['chit_id']?.toString() ?? 'N/A',
                "Running Balance", data['running_balance']?.toString() ?? 'N/A', width, boldRight: true),
          ],
        ),
      ),
    );
  }

  TableRow _tableDetailRow(String label1, String value1, String label2, String value2, double width,
      {bool boldRight = false}) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text("$label1 :", style: GoogleFonts.nunito(fontSize: width * 0.031, color: const Color(0xff1A237E))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(value1, style: GoogleFonts.nunito(fontSize: width * 0.029, color: Colors.black)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text("$label2 :", style: GoogleFonts.nunito(fontSize: width * 0.031, color: const Color(0xff1A237E))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(value2,
              style: GoogleFonts.nunito(
                  fontSize: width * 0.029,
                  fontWeight: boldRight ? FontWeight.bold : FontWeight.normal,
                  color: Colors.black)),
        ),
      ],
    );
  }

  Widget _transactionTable(double width, Map<String, dynamic> data) {
    final transactions = data['transactions'] ?? [];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        border: TableBorder.all(color: Colors.black54),
        defaultColumnWidth: FixedColumnWidth(width * 0.25),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xff1A237E)),
            children: [
              for (var title in ["S.No", "Date", "Type", "Debit", "Credit", "Balance"])
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          for (var tr in transactions)
            TableRow(children: [
              _tableCell(tr['sno'].toString(), width),
              _tableCell(tr['date'] ?? '', width),
              _tableCell(tr['type'] ?? '', width),
              _tableCell(tr['debit'].toString(), width),
              _tableCell(tr['credit'].toString(), width),
              _tableCell(tr['balance'].toString(), width),
            ])
        ],
      ),
    );
  }

  Widget _tableCell(String text, double width) => Padding(
        padding: const EdgeInsets.all(6),
        child: Text(text, textAlign: TextAlign.center, style: GoogleFonts.nunito(fontSize: width * 0.035)),
      );

  @override
  void dispose() {
    _chitIdController.dispose();
    _nameController.dispose();
    _groupController.dispose();
    _chitIdFocusNode.dispose();
    _nameFocusNode.dispose();
    _groupFocusNode.dispose();
    super.dispose();
  }
}
