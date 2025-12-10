import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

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

  // FIX FLAG
  bool shouldFetchSuggestions = true;

  bool showReport = false;
  bool isDataLoading = false;
  late String todayDate;
  Map<String, dynamic>? apiResponse;
  String? errorMessage;

  List<dynamic> _foundCustomers = [];
  String _activeSearchField = '';

  // API params
  String? lt, ln, deviceId, cid, token;
  int? uid;

  Timer? _debounceTimer;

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
      lt = prefs.getString('lt') ?? '145';
      ln = prefs.getString('ln') ?? '145';
      deviceId = prefs.getString('device_id') ?? '12345';
      cid = prefs.getString('cid') ?? '21472147';
      token = prefs.getString('token') ?? '';
      uid = prefs.getInt('uid');
    });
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
      if (_chitIdFocusNode.hasFocus)
        _filterDataWithDebounce(_chitIdController.text, 'chit_id');
    });
    _nameController.addListener(() {
      if (_nameFocusNode.hasFocus)
        _filterDataWithDebounce(_nameController.text, 'name');
    });
    _groupController.addListener(() {
      if (_groupFocusNode.hasFocus)
        _filterDataWithDebounce(_groupController.text, 'group');
    });
  }

  // FIX 1
  void _filterDataWithDebounce(String term, String field) {
    if (!shouldFetchSuggestions) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _filterData(term, field);
    });
  }

  // FIX 2
  void _filterData(String searchTerm, String searchField) {
    if (!shouldFetchSuggestions) return;

    if (searchTerm.isEmpty) {
      setState(() => _foundCustomers = []);
      return;
    }
    _fetchDataForField(searchTerm, searchField);
  }

  // FIX 3
  Future<void> _fetchDataForField(String searchTerm, String searchField) async {
    if (!shouldFetchSuggestions) return;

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
      print("Auto-fill response: $data");

      if (data['status'] == true) {
        List<dynamic> results = [];

        if (searchField == 'group' && data['groups'] is List) {
          List allLoans = [];
          for (var group in data['groups']) {
            if (group['loans'] is List) allLoans.addAll(group['loans']);
          }
          results = allLoans;
        } else if (searchField == 'name' && data['loans'] is List) {
          results = data['loans'];
        } else if (searchField == 'chit_id' && data['auto_fill'] is Map) {
          results = [data['auto_fill']];
        } else if (data['data'] is List) {
          results = data['data'];
        }

        setState(() => _foundCustomers = results);
      } else {
        setState(() => _foundCustomers = []);
      }
    } catch (e) {
      print("Autofill error: $e");
      _showError("Network error: $e");
      setState(() => _foundCustomers = []);
    }

    setState(() => isDataLoading = false);
  }

  void _onCustomerSelected(dynamic customer, int index) {
    try {
      shouldFetchSuggestions = false;

      setState(() {
        _chitIdController.text = customer['loan_id']?.toString() ?? '';
        _nameController.text =
            customer['name']?.toString() ?? customer['sub_name']?.toString() ?? '';
        _groupController.text =
            customer['group_name']?.toString() ?? customer['group_id']?.toString() ?? '';

        _foundCustomers = [];
      });

      Future.delayed(const Duration(milliseconds: 400), () {
        shouldFetchSuggestions = true;
      });

      if (_activeSearchField == 'chit_id') {
        _nameFocusNode.requestFocus();
      } else if (_activeSearchField == 'name') {
        _groupFocusNode.requestFocus();
      } else if (_activeSearchField == 'group') {
        _groupFocusNode.unfocus();
      }
    } catch (_) {
      _showError('Error selecting record');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<void> fetchChitData(String chitId) async {
    shouldFetchSuggestions = false; // stop suggestions during report

    const apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';

    final bodyParams = {
      'lt': lt!,
      'ln': ln!,
      'device_id': deviceId!,
      'cid': cid!,
      'type': '105',
      'token': token!,
      'loan_id': chitId,
      'loan_name': _nameController.text,
    };

    setState(() => isDataLoading = true);

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: bodyParams,
      );

      final data = jsonDecode(response.body);
      print("Report response: $data");

      if (response.statusCode == 200 &&
          data['status'] == true &&
          data['header'] != null) {
        final transformedData = {
          'customer_info': {
            'name': data['header']['loan_name'] ?? '',
            'group': data['header']['loan_type'] ?? '',
            'cd_date': data['header']['from_date'] ?? '',
            'td_date': data['header']['to_date'] ?? '',
            'chit_id': data['header']['loan_id'] ?? '',
          },
          'transactions': data['transactions'] ?? [],
          'running_balance':
              data['transactions']?.last?['balance']?.toString() ?? '0',
          'report_date': todayDate,
        };

        setState(() {
          apiResponse = transformedData;
          errorMessage = null;
          showReport = true;
        });
      } else {
        setState(() {
          errorMessage = data['message'] ?? 'Failed to load report';
          showReport = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error fetching data: $e';
        showReport = false;
      });
    } finally {
      Future.delayed(const Duration(milliseconds: 400), () {
        shouldFetchSuggestions = true; // enable again
      });
      setState(() => isDataLoading = false);
    }
  }

  Widget _buildSuggestionList(double height) {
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
          BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 5)
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final customer = _foundCustomers[index];

          String displayText =
              'Loan ID: ${customer['loan_id'] ?? 'N/A'} | '
              'Name: ${customer['name'] ?? customer['sub_name'] ?? 'N/A'} | '
              'Group: ${customer['group_name'] ??
                  customer['group_id']?.toString() ??
                  'N/A'}';

          return ListTile(
            onTap: () => _onCustomerSelected(customer, index),
            title: Text(displayText,
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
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
            style: GoogleFonts.nunito(
                fontSize: width * 0.05,
                color: const Color(0xff1A237E),
                fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _groupController,
              focusNode: _groupFocusNode,
              decoration: InputDecoration(
                labelText: "Group",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _groupFocusNode.hasFocus)
              _buildSuggestionList(height),
            const SizedBox(height: 15),

            TextField(
              controller: _chitIdController,
              focusNode: _chitIdFocusNode,
              decoration: InputDecoration(
                labelText: "Loan ID",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _chitIdFocusNode.hasFocus)
              _buildSuggestionList(height),
            const SizedBox(height: 15),

            TextField(
              controller: _nameController,
              focusNode: _nameFocusNode,
              decoration: InputDecoration(
                labelText: "Name",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            if (_foundCustomers.isNotEmpty && _nameFocusNode.hasFocus)
              _buildSuggestionList(height),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () {
                  if (_chitIdController.text.isNotEmpty &&
                      _nameController.text.isNotEmpty) {
                    fetchChitData(_chitIdController.text);
                  } else {
                    _showError('Please enter Loan ID and Name');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                child: isDataLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("Get Report",
                        style: GoogleFonts.nunito(
                            fontSize: width * 0.045,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),

            if (errorMessage != null)
              Text(errorMessage!,
                  style: GoogleFonts.nunito(
                      color: Colors.red, fontSize: width * 0.04)),

            if (showReport && apiResponse != null)
              _buildReport(width, height),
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
                    fontSize: width * 0.045,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xff1A237E))),
            const Spacer(),
            Text(data['report_date'] ?? todayDate,
                style: GoogleFonts.nunito(
                    fontSize: width * 0.04, color: Colors.orange)),
          ],
        ),
        const SizedBox(height: 10),
        _buildCustomerInfoCard(width, data),
        const SizedBox(height: 20),
        _transactionTable(width, data),
      ],
    );
  }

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
            _tableDetailRow("Name", info['name'] ?? 'N/A', "From Date",
                info['cd_date'] ?? 'N/A', width),
            _tableDetailRow("Loan Type", info['group'] ?? 'N/A', "To Date",
                info['td_date'] ?? 'N/A', width),
            _tableDetailRow(
                "Loan ID",
                info['chit_id']?.toString() ?? 'N/A',
                "Running Balance",
                data['running_balance']?.toString() ?? 'N/A',
                width,
                boldRight: true),
          ],
        ),
      ),
    );
  }

  TableRow _tableDetailRow(String label1, String value1, String label2,
      String value2, double width,
      {bool boldRight = false}) {
    return TableRow(children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text("$label1 :",
            style: GoogleFonts.nunito(
                fontSize: width * 0.031,
                color: const Color(0xff1A237E),
                fontWeight: FontWeight.bold)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(value1,
            style: GoogleFonts.nunito(
                fontSize: width * 0.029, color: Colors.black)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text("$label2 :",
            style: GoogleFonts.nunito(
                fontSize: width * 0.031,
                color: const Color(0xff1A237E),
                fontWeight: FontWeight.bold)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(value2,
            style: GoogleFonts.nunito(
                fontSize: width * 0.029,
                fontWeight: boldRight ? FontWeight.bold : FontWeight.normal,
                color: Colors.black)),
      ),
    ]);
  }

  Widget _transactionTable(double width, Map<String, dynamic> data) {
    final transactions = data['transactions'] ?? [];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        border: TableBorder.all(color: Colors.black54),
        columnWidths: {
          0: FixedColumnWidth(width * 0.12),
          1: FixedColumnWidth(width * 0.22),
          2: FixedColumnWidth(width * 0.25),
          3: FixedColumnWidth(width * 0.2),
          4: FixedColumnWidth(width * 0.2),
          5: FixedColumnWidth(width * 0.22),
        },
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xff1A237E)),
            children: [
              for (var title in [
                "S.No",
                "Date",
                "Type",
                "Debit",
                "Credit",
                "Balance"
              ])
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: width * 0.035)),
                ),
            ],
          ),
          for (var tr in transactions)
            TableRow(children: [
              _tableCell(tr['sno']?.toString() ?? '', width),
              _tableCell(tr['date']?.toString() ?? '', width),
              _tableCell(tr['type']?.toString() ?? '', width),
              _tableCell(tr['debit']?.toString() ?? '', width),
              _tableCell(tr['credit']?.toString() ?? '', width),
              _tableCell(tr['balance']?.toString() ?? '', width),
            ])
        ],
      ),
    );
  }

  Widget _tableCell(String text, double width) => Padding(
        padding: const EdgeInsets.all(6),
        child: Text(text,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: width * 0.035)),
      );

  @override
  void dispose() {
    _chitIdController.dispose();
    _nameController.dispose();
    _groupController.dispose();
    _chitIdFocusNode.dispose();
    _nameFocusNode.dispose();
    _groupFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }
}
