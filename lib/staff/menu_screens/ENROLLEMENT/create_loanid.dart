import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class CreateTempIDScreen extends StatefulWidget {
  const CreateTempIDScreen({super.key});

  @override
  State<CreateTempIDScreen> createState() => _CreateTempIDScreenState();
}

class _CreateTempIDScreenState extends State<CreateTempIDScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _clNoController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // NEW FIELDS
  final TextEditingController _principalController = TextEditingController();
  final TextEditingController _dueStartController = TextEditingController();
  final TextEditingController _dueEndController = TextEditingController();
  final TextEditingController _dueAmountController = TextEditingController();
  final TextEditingController _interestController = TextEditingController();
  final TextEditingController _netController = TextEditingController();

  String? _loanTypeValue;
  String? _routeValue;
  String? _schemeValue;
  String? _agent1Value;
  String? _colType;

  List<Map<String, dynamic>> loanTypes = [];
  List<Map<String, dynamic>> routes = [];
  List<Map<String, dynamic>> subscribers = [];
  List<Map<String, dynamic>> schemes = [];
  List<Map<String, dynamic>> agents = [];
  List<Map<String, dynamic>> collectionTypes = [];

  // Auto-fill variables
  List<Map<String, dynamic>> _foundCustomers = [];
  bool _showSuggestions = false;
  Timer? _debounceTimer;
  bool _isMobileEditable = false;
  bool _isAddressEditable = false;

  bool isLoading = true;


  

  @override
  void initState() {
    super.initState();
    fetchDropdowns();
    _setupNameControllerListener();
  }

  void _setupNameControllerListener() {
    _nameController.addListener(() {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        if (_nameController.text.isNotEmpty && _nameController.text.isNotEmpty) {
          _fetchNameAutoFill(_nameController.text);
        } else {
          setState(() {
            _foundCustomers = [];
            _showSuggestions = false;
          });
        }
      });
    });
  }

  // ⭐ NEW: Name Auto-fill API
  Future<void> _fetchNameAutoFill(String searchTerm) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lt = prefs.getString('lt') ?? '145';
      final ln = prefs.getString('ln') ?? '145';
      final deviceId = prefs.getString('device_id') ?? '12345';
      final cid = prefs.getString('cid') ?? '21472147';
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: {
          'type': '124',
          'cid': cid,
          'ln': ln,
          'lt': lt,
          'device_id': deviceId,
          'name': searchTerm,
        },
      );

      print("Auto-fill API Response: ${response.body}");

      final jsonData = json.decode(response.body);
      if (jsonData is List && jsonData.isNotEmpty) {
        setState(() {
          _foundCustomers = List<Map<String, dynamic>>.from(jsonData);
          _showSuggestions = true;
        });
      } else {
        setState(() {
          _foundCustomers = [];
          _showSuggestions = false;
        });
      }
    } catch (e) {
      print("Error fetching name auto-fill: $e");
      setState(() {
        _foundCustomers = [];
        _showSuggestions = false;
      });
    }
  }

  void _onCustomerSelected(Map<String, dynamic> customer) {
    setState(() {
      // Fill name field
      _nameController.text = customer['name']?.toString() ?? '';
      
      // Fill mobile field (non-editable)
      _mobileController.text = customer['mobile']?.toString() ?? '';
      _isMobileEditable = false;
      
      // Fill address field (non-editable)
      _addressController.text = customer['address']?.toString() ?? '';
      _isAddressEditable = false;
      
      // Clear suggestions
      _foundCustomers = [];
      _showSuggestions = false;
    });
    
    // Remove focus from name field
    FocusScope.of(context).unfocus();
  }

  Widget _buildSuggestionList() {
    if (!_showSuggestions || _foundCustomers.isEmpty) {
      return Container();
    }

    return Container(
      margin: const EdgeInsets.only(top: 4),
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
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final customer = _foundCustomers[index];
          final displayText = customer['label'] ?? 
                            '${customer['name'] ?? ''} - ${customer['mobile'] ?? ''}';

          return ListTile(
            onTap: () => _onCustomerSelected(customer),
            title: Text(
              displayText,
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
          );
        },
      ),
    );
  }

  Future<void> fetchDropdowns() async {
    await Future.wait([
      fetchLoanTypes(),
      fetchRoutes(),
      fetchSubscribers(),
      fetchSchemes(),
      fetchAgents(),
      fetchCollectionTypes(),
    ]);
    setState(() => isLoading = false);
  }

  // Updated: Loan Type Fetch (API type: 126)
  Future<void> fetchLoanTypes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lt = prefs.getString('lt') ?? '145';
      final ln = prefs.getString('ln') ?? '145';
      final deviceId = prefs.getString('device_id') ?? '12345';
      final cid = prefs.getString('cid') ?? '21472147';
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: {
          'type': '126',
          'cid': cid,
          'ln': ln,
          'lt': lt,
          'device_id': deviceId,
        },
      );

      final jsonData = json.decode(response.body);
      if (jsonData["status"] == true && jsonData["data"] != null) {
        setState(() {
          loanTypes = List<Map<String, dynamic>>.from(jsonData["data"]);
        });
      }
    } catch (_) {}
  }

  // Updated: Route Fetch (API type: 127)
  Future<void> fetchRoutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lt = prefs.getString('lt') ?? '145';
      final ln = prefs.getString('ln') ?? '145';
      final deviceId = prefs.getString('device_id') ?? '12345';
      final cid = prefs.getString('cid') ?? '21472147';
      final token = prefs.getString('token') ?? '';

      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
        },
        body: {
          'type': '127',
          'cid': cid,
          'ln': ln,
          'lt': lt,
          'device_id': deviceId,
        },
      );

      final jsonData = json.decode(response.body);
      if (jsonData["status"] == true && jsonData["data"] != null) {
        setState(() {
          routes = List<Map<String, dynamic>>.from(jsonData["data"]);
        });
      }
    } catch (_) {}
  }

  Future<void> fetchSubscribers() async {}
  Future<void> fetchSchemes() async {}
  Future<void> fetchAgents() async {}
  Future<void> fetchCollectionTypes() async {}

 Future<void> _saveTempId() async {
  // -------------------- VALIDATION --------------------
  if (_nameController.text.isEmpty) {
    _showError('Please enter Name');
    return;
  }
  if (_mobileController.text.isEmpty) {
    _showError('Please enter Mobile');
    return;
  }
  if (_dateController.text.isEmpty) {
    _showError('Please select Joining Date');
    return;
  }
  if (_loanTypeValue == null) {
    _showError('Please select Loan Type');
    return;
  }
  if (_principalController.text.isEmpty) {
    _showError('Please enter Principal Amount');
    return;
  }

  try {
    // -------------------- SHARED PREFERENCES --------------------
    final prefs = await SharedPreferences.getInstance();

    final String lt       = prefs.get('lt')?.toString() ?? '145';
    final String ln       = prefs.get('ln')?.toString() ?? '145';
    final String deviceId = prefs.get('device_id')?.toString() ?? '12345';
    final String cid      = prefs.get('cid')?.toString() ?? '21472147';
    final String token    = prefs.get('token')?.toString() ?? '';
    final String uid      = prefs.get('uid')?.toString() ?? '';

    // -------------------- DATE FORMATTING --------------------
    String formatDate(String value) {
      if (value.isEmpty) return '';
      try {
        final date = DateFormat("dd/MM/yyyy").parse(value);
        return DateFormat("yyyy-MM-dd").format(date);
      } catch (_) {
        return value;
      }
    }

    final String formattedDate     = formatDate(_dateController.text);
    final String formattedDueStart = formatDate(_dueStartController.text);
    final String formattedDueEnd   = formatDate(_dueEndController.text);

    // -------------------- API CALL --------------------
    final response = await http.post(
      Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Authorization': 'Bearer $token',
      },
      body: {
        'type': '122',
        'cid': cid,
        'ln': ln,
        'lt': lt,
        'device_id': deviceId,
        'loan_type': _loanTypeValue?.toString() ?? '',
        'name': _nameController.text.trim(),
        'date': formattedDate,
        'address': _addressController.text.trim(),
        'route': _routeValue?.toString() ?? '',
        'principal': _principalController.text.trim(),
        'interest': _interestController.text.isNotEmpty
            ? _interestController.text.trim()
            : '0',
        'net_paid': _netController.text.isNotEmpty
            ? _netController.text.trim()
            : '0',
        'due_start': formattedDueStart,
        'due_end': formattedDueEnd,
        'due': _dueAmountController.text.isNotEmpty
            ? _dueAmountController.text.trim()
            : '0',
        'mobile': _mobileController.text.trim(),
        'uid': uid,
      },
    );

    debugPrint("Save API Response: ${response.body}");

    // -------------------- RESPONSE HANDLING --------------------
    final Map<String, dynamic> jsonData = json.decode(response.body);

    final bool isSuccess =
        response.statusCode == 200 && jsonData['error'] == false;

    if (isSuccess) {
      final String loanId = jsonData['loan_id']?.toString() ?? '';

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Success'),
          content: Text('Loan ID created successfully: $loanId'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context); // go back
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      _showError(
        jsonData['message']?.toString() ?? 'Failed to save Loan ID',
      );
    }
  } catch (e, stackTrace) {
    debugPrint('Save Loan Error: $e');
    debugPrintStack(stackTrace: stackTrace);
    _showError('Something went wrong. Please try again.');
  }
}


  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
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
        title: Text(
          "Create Loan ID",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(width * 0.05),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title("Loan Type"),
                    _dropdown(
                      value: _loanTypeValue,
                      items: loanTypes
                          .map((e) =>
                              "${e['value']}-${e['name']}")
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          _loanTypeValue = val.split('-')[0];
                          setState(() {});
                        }
                      },
                    ),

                    SizedBox(height: 15),

                    _title("Route"),
                    _dropdown(
                      value: _routeValue,
                      items: routes
                          .map((e) =>
                              "${e['id']}-${e['name']}")
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          _routeValue = val.split('-')[0];
                          setState(() {});
                        }
                      },
                    ),

                    SizedBox(height: 20),

                    _title("Name"),
                    _input(_nameController),
                    _buildSuggestionList(),

                    SizedBox(height: 15),
                    _title("Mobile"),
                    _input(
                      _mobileController, 
                      type: TextInputType.phone,
                      enabled: _isMobileEditable,
                    ),

                    SizedBox(height: 15),

                    // NEW: PRINCIPAL BELOW SCHEME
                    _title("Principal Amount"),
                    _input(_principalController, type: TextInputType.number),

                    SizedBox(height: 15),

                    _title("Interest"),
                    _input(_interestController, type: TextInputType.number),

                    SizedBox(height: 15),

                    // DATE PICKER
                    _title("Joining Date"),
                    _dateField(_dateController),

                    SizedBox(height: 15),

                    // NEW: DUE START DATE
                    _title("Due Start Date"),
                    _dateField(_dueStartController),

                    SizedBox(height: 15),

                    // NEW: DUE END DATE
                    _title("Due End Date"),
                    _dateField(_dueEndController),

                    SizedBox(height: 15),

                    // NEW: DUE AMOUNT BELOW JOIN DATE
                    _title("Due"),
                    _input(_dueAmountController, type: TextInputType.number),

                    _title("Net paid"),
                    _input(_netController, type: TextInputType.number),

                    SizedBox(height: 20),
                    _title("Address"),
                    _input(
                      _addressController, 
                      maxLines: 2,
                      enabled: _isAddressEditable,
                    ),

                    SizedBox(height: 20),

                    Center(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange),
                        onPressed: _saveTempId,
                        child: const Text("Save",
                            style:
                                TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                    )
                  ],
                ),
              ),
            ),
    );
  }

  Widget _title(String text) {
    return Text(text,
        style: GoogleFonts.nunito(
            fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black));
  }

  Widget _input(TextEditingController c,
      {TextInputType type = TextInputType.text, 
       int maxLines = 1, 
       bool enabled = true}) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      keyboardType: type,
      enabled: enabled,
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  Widget _dropdown(
      {required List<String> items,
      required String? value,
      required Function(String?) onChanged}) {
    return DropdownButtonFormField<String>(
      value: value != null && items.any((e) => e.startsWith(value))
          ? items.firstWhere((e) => e.startsWith(value))
          : null,
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
    );
  }

  Widget _dateField(TextEditingController controller) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      decoration: const InputDecoration(
        suffixIcon:
            Icon(Icons.calendar_month, color: Color(0xff1A237E)),
        border: OutlineInputBorder(),
      ),
      onTap: () async {
        DateTime? picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          controller.text = DateFormat("dd/MM/yyyy").format(picked);
        }
      },
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}