import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// -------------------- API Constants --------------------
const String _baseUrl = 'https://chitsoft.in/wapp/api/chit_api/';
const String _typeInsert = '73';
const String _typeAutofill = '72';
const String _typeView = '71';

// 1. Create a model class to represent the enrollment data
class Enrollment {
  final String chitNo;
  final String memberName;
  final String date;
  final String chitvalue;
  final int collectionType;

  Enrollment({
    required this.chitNo,
    required this.memberName,
    required this.date,
    required this.chitvalue,
    required this.collectionType,
  });

  factory Enrollment.fromJson(Map<String, dynamic> json) {
    return Enrollment(
      chitNo: json['chit_no']?.toString() ?? '',
      memberName: json['member_name']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      chitvalue: json['chit_value']?.toString() ?? '',
      collectionType: json['col_type'] as int? ?? 0,
    );
  }
}

// Model class for detailed enrollment data
class EnrollmentDetail {
  final String? id;
  final String? chitNo;
  final String? enrollDate;
  final String? subName;
  final String? chitSno;
  final String? mobile;
  final String? address;
  final String? gname;
  final String? chitValue;
  final String? chitType;
  final String? totalMonth;
  final String? commission;
  final String? ticketNo;
  final String? ticketQty;
  final String? ticketExt;
  final String? eligibleDate;
  final String? route;
  final String? agent;
  final String? colType;
  final String? cdDate;
  final String? tdDate;

  EnrollmentDetail({
    this.id,
    this.chitNo,
    this.enrollDate,
    this.subName,
    this.chitSno,
    this.mobile,
    this.address,
    this.gname,
    this.chitValue,
    this.chitType,
    this.totalMonth,
    this.commission,
    this.ticketNo,
    this.ticketQty,
    this.ticketExt,
    this.eligibleDate,
    this.route,
    this.agent,
    this.colType,
    this.cdDate,
    this.tdDate,
  });

  factory EnrollmentDetail.fromJson(Map<String, dynamic> json) {
    return EnrollmentDetail(
      id: json['id']?.toString() ?? '',
      chitNo: json['chit_no']?.toString() ?? '',
      enrollDate: json['date']?.toString() ?? '',
      subName: json['sub_name']?.toString() ?? '',
      chitSno: json['chit_sno']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      gname: json['gname']?.toString() ?? '',
      chitValue: json['ch_value']?.toString() ?? '',
      chitType: json['ch_type']?.toString() ?? '',
      totalMonth: json['tom']?.toString() ?? '',
      commission: json['commission']?.toString() ?? '',
      ticketNo: json['t_no']?.toString() ?? '',
      ticketQty: json['t_qty']?.toString() ?? '',
      ticketExt: json['t_ext']?.toString() ?? '',
      eligibleDate: json['adate']?.toString() ?? '',
      route: json['route']?.toString() ?? '',
      agent: json['agent']?.toString() ?? '',
      colType: json['col_type']?.toString() ?? '',
      cdDate: json['cd_date']?.toString() ?? '',
      tdDate: json['td_date']?.toString() ?? '',
    );
  }
}

class EnrollmentHomePage extends StatefulWidget {
  const EnrollmentHomePage({super.key});

  @override
  State<EnrollmentHomePage> createState() => _EnrollmentHomePageState();
}

class _EnrollmentHomePageState extends State<EnrollmentHomePage> {
  int _selectedIndex = 0; // 0 for Add New, 1 for View List

  static final List<Widget> _widgetOptions = <Widget>[
    const NewEnrollment(),
    const _ViewEnrollmentView(),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: const Color(0xff1A237E), size: width * 0.06),
          onPressed: () => Navigator.pop(context),
        ),
        title: _selectedIndex == 0
            ? Text(
                "New Enrollment",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontSize: width * 0.050,
                  fontWeight: FontWeight.bold,
                ),
              )
            : Text(
                "View Enrollment",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontSize: width * 0.050,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = 0;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: _selectedIndex == 0 ? const Color(0xFF1A237E) : Colors.white,
                        border: Border.all(color: const Color(0xFF1A237E)),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(8),
                          bottomLeft: Radius.circular(8),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          "Add New",
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            color: _selectedIndex == 0 ? Colors.white : const Color(0xFF1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = 1;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: _selectedIndex == 1 ? const Color(0xFF1A237E) : Colors.white,
                        border: Border.all(color: const Color(0xFF1A237E)),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          "View List",
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            color: _selectedIndex == 1 ? Colors.white : const Color(0xFF1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(child: _widgetOptions.elementAt(_selectedIndex)),
          ],
        ),
      ),
    );
  }
}

// NewEnrollment.dart
class NewEnrollment extends StatefulWidget {
  const NewEnrollment({super.key});

  @override
  State<NewEnrollment> createState() => _NewEnrollmentState();
}

class _NewEnrollmentState extends State<NewEnrollment> {
  final _formKey = GlobalKey<FormState>();

  Map<String, String> _commonParams = {
    'lt': '12345',
    'ln': '12345',
    'device_id': '1234',
    'cid': '21472147',
    'uid': '0', // Will be updated from SharedPreferences
  };

  final enrollmentDateController = TextEditingController();
  final subNameController = TextEditingController();
  final mobileController = TextEditingController();
  final addressController = TextEditingController();
  final chitValueController = TextEditingController();
  final chitTypeController = TextEditingController();
  final totalMonthController = TextEditingController();
  final tokenNoController = TextEditingController();
  final ticketQtyController = TextEditingController();
  final cdDateController = TextEditingController();
  final tdDateController = TextEditingController();
  final groupController = TextEditingController();

  List<Map<String, dynamic>> _nameSuggestions = [];
  List<Map<String, dynamic>> _groupSuggestions = [];
  String _activeField = " ";

  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _groupFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadCommonParams();

    _nameFocusNode.addListener(() {
      if (_nameFocusNode.hasFocus) setState(() => _activeField = "name");
    });

    _groupFocusNode.addListener(() {
      if (_groupFocusNode.hasFocus) setState(() => _activeField = "group");
    });
  }

  @override
  void dispose() {
    enrollmentDateController.dispose();
    subNameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    chitValueController.dispose();
    chitTypeController.dispose();
    totalMonthController.dispose();
    tokenNoController.dispose();
    ticketQtyController.dispose();
    cdDateController.dispose();
    tdDateController.dispose();
    groupController.dispose();
    _nameFocusNode.dispose();
    _groupFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCommonParams() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getInt('uid')?.toString() ?? '0';
    final cid = prefs.getString('cid') ?? '21472147';
    final deviceId = prefs.getString('deviceId') ?? '1234';
    final lt = prefs.getString('lt') ?? '12345';
    final ln = prefs.getString('ln') ?? '12345';

    setState(() {
      _commonParams = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'uid': uid,
      };
    });
  }

  // Autofill function
  void _autofillFromItem(Map<String, dynamic> data, bool isName) {
    setState(() {
      if (isName) {
        // Autofill sub name
        subNameController.text = data['sub_name'] ?? '';
        addressController.text = data['address'] ?? '';
        mobileController.text = data['mobile'] ?? '';
        chitValueController.text = data['ch_value'] ?? '';
        chitTypeController.text = data['ch_type'] ?? '';
        totalMonthController.text = data['tom']?.toString() ?? '';
        enrollmentDateController.text = data['adate'] ?? '';
        cdDateController.text = data['cd_date'] ?? '';
        tdDateController.text = data['td_date'] ?? '';
        tokenNoController.text = data['t_no']?.toString() ?? '';
        ticketQtyController.text = data['t_qty']?.toString() ?? '';
      } else {
        // Autofill group
        groupController.text = data['gname'] ?? '';
        // Autofill related chit info from group selection
        chitValueController.text = data['ch_value'] ?? '';
        chitTypeController.text = data['ch_type'] ?? '';
        totalMonthController.text = data['tom']?.toString() ?? '';
        cdDateController.text = data['cd_date'] ?? '';
        tdDateController.text = data['td_date'] ?? '';
      }
    });
  }

  void _onSuggestionSelected(Map<String, dynamic> item, bool isName) {
    _autofillFromItem(item, isName);
    setState(() {
      if (isName) {
        _nameSuggestions = [];
      } else {
        _groupSuggestions = [];
      }
    });
    if (isName) _nameFocusNode.unfocus();
    if (!isName) _groupFocusNode.unfocus();
  }

  Future<void> _fetchSuggestions(String query, {bool isName = true}) async {
    if (query.isEmpty) {
      setState(() {
        if (isName) {
          _nameSuggestions = [];
        } else {
          _groupSuggestions = [];
        }
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'type': _typeAutofill,
          ..._commonParams,
          if (isName) 'sub_name': query,
          if (!isName) 'gname': query,
        },
      );

      final cleanedBody = response.body.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      final jsonStart = cleanedBody.indexOf(RegExp(r'[\{\[]'));
      if (jsonStart == -1) return;
      final jsonResponse = json.decode(cleanedBody.substring(jsonStart));

      if (jsonResponse != null && jsonResponse['Enrollment'] is List) {
        setState(() {
          if (isName) {
            _nameSuggestions = List<Map<String, dynamic>>.from(jsonResponse['Enrollment']);
          } else {
            _groupSuggestions = List<Map<String, dynamic>>.from(jsonResponse['Enrollment']);
          }
        });
      }
    } catch (e) {
      debugPrint("Suggestion API Exception: $e");
    }
  }

  Future<void> _saveEnrollment() async {
    if (!_formKey.currentState!.validate()) return;

    final body = {
      'type': _typeInsert,
      ..._commonParams,
      'name': subNameController.text,
      't_qty': ticketQtyController.text,
      't_no': tokenNoController.text,
      'cd_date': cdDateController.text,
      'td_date': tdDateController.text,
      'adate': enrollmentDateController.text,
      'gname': groupController.text,
    };

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: body,
      );

      final cleanedBody = response.body.replaceAll(RegExp(r'<[^>]*>'), '').trim();
      final jsonStart = cleanedBody.indexOf(RegExp(r'[\{\[]'));
      if (jsonStart == -1) return;
      final jsonResponse = json.decode(cleanedBody.substring(jsonStart));

      if (jsonResponse != null && jsonResponse['status'] == "success") {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enrollment saved successfully!')),
        );
        _clearForm();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${jsonResponse?['message'] ?? 'Unknown'}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Insert API Exception: $e')),
      );
    }
  }

  void _clearForm() {
    setState(() {
      subNameController.clear();
      groupController.clear();
      addressController.clear();
      mobileController.clear();
      chitValueController.clear();
      chitTypeController.clear();
      totalMonthController.clear();
      enrollmentDateController.clear();
      cdDateController.clear();
      tdDateController.clear();
      tokenNoController.clear();
      ticketQtyController.clear();
    });
  }

  Widget _buildSuggestionList(bool isName, double height) {
    final suggestions = isName ? _nameSuggestions : _groupSuggestions;
    if (suggestions.isEmpty) return const SizedBox.shrink();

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
        itemCount: suggestions.length,
        itemBuilder: (context, index) {
          final item = suggestions[index];
          return ListTile(
            onTap: () => _onSuggestionSelected(item, isName),
            title: Text(
              isName ? "${item['sub_name'] ?? ''}" : "${item['gname'] ?? ''}",
              style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
            ),
            subtitle: isName
                ? Text(item['mobile']?.toString() ?? '', style: GoogleFonts.nunito(color: Colors.black54))
                : null,
          );
        },
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    String hint = "",
    bool readOnly = false,
    bool isDatePicker = false,
    bool isRequired = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly || isDatePicker,
        decoration: InputDecoration(
          labelText: label + (isRequired ? " *" : ""),
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          suffixIcon: isDatePicker
              ? IconButton(
                  icon: const Icon(Icons.calendar_today, color: Color(0xFF1A237E)),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      controller.text = "${date.day}/${date.month}/${date.year}";
                    }
                  },
                )
              : null,
        ),
        validator: isRequired
            ? (value) => (value == null || value.isEmpty) ? 'Please enter $label' : null
            : null,
      ),
    );
  }

  Widget _buildSaveButton(double height) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1A237E),
          padding: EdgeInsets.symmetric(vertical: height * 0.02),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: _saveEnrollment,
        child: Text(
          "Save Enrollment",
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(6),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildTextField("Enrollment Date", enrollmentDateController, isDatePicker: true, isRequired: true),

            // Sub Name Field
            TextField(
              controller: subNameController,
              focusNode: _nameFocusNode,
              decoration: const InputDecoration(
                labelText: "Sub Name *",
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => _fetchSuggestions(val, isName: true),
            ),
            const SizedBox(height: 10),
            if (_nameSuggestions.isNotEmpty && _nameFocusNode.hasFocus)
              _buildSuggestionList(true, height),

            _buildTextField("Address", addressController, readOnly: true),
            _buildTextField("Phone", mobileController, readOnly: true),

            // Group Name Field
            TextField(
              controller: groupController,
              focusNode: _groupFocusNode,
              decoration: const InputDecoration(
                labelText: "Group *",
                border: OutlineInputBorder(),
              ),
              onChanged: (val) => _fetchSuggestions(val, isName: false),
            ),
            const SizedBox(height: 10),
            if (_groupSuggestions.isNotEmpty && _groupFocusNode.hasFocus)
              _buildSuggestionList(false, height),

            _buildTextField("Chit Value", chitValueController, readOnly: true),
            _buildTextField("Chit Type", chitTypeController, readOnly: true),
            _buildTextField("Total Months", totalMonthController, readOnly: true),
            _buildTextField("Token NO", tokenNoController, isRequired: true),
            _buildTextField("Ticket Qty", ticketQtyController, isRequired: true),
            _buildTextField("CD Date", cdDateController, isDatePicker: true),
            _buildTextField("TD Date", tdDateController, isDatePicker: true),

            const SizedBox(height: 20),
            _buildSaveButton(height),
          ],
        ),
      ),
    );
  }
}

// View Enrollment View
class _ViewEnrollmentView extends StatefulWidget {
  const _ViewEnrollmentView();

  @override
  State<_ViewEnrollmentView> createState() => _ViewEnrollmentViewState();
}

class _ViewEnrollmentViewState extends State<_ViewEnrollmentView> {
  List<Enrollment> enrollments = [];
  List<Enrollment> filteredEnrollments = [];
  bool isLoading = true;

  // Parameters that will be loaded from SharedPreferences
  late Map<String, dynamic> params;

  // New state variables for date selection
  DateTime? selectedDate;
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeParams();
    _searchController.addListener(_filterEnrollments);
  }

  Future<void> _initializeParams() async {
    final prefs = await SharedPreferences.getInstance();

    // Read UID and CID safely
    final uidRaw = prefs.get('uid'); // could be int or String
    final cidRaw = prefs.get('cid');

    final uid = uidRaw != null ? uidRaw.toString() : '0';
    final cid = cidRaw != null ? cidRaw.toString() : '';

    final deviceId = prefs.getString('deviceId') ?? '';
    final lt = prefs.getString('lt') ?? '';
    final ln = prefs.getString('ln') ?? '';
    final subName = prefs.getString('name') ?? '';

    setState(() {
      params = {
        "lt": lt,
        "ln": ln,
        "device_id": deviceId,
        "cid": cid,
        "type": _typeView,
        "uid": uid,
      };
    });

    debugPrint("✅ Loaded Params for View Enrollment:");
    debugPrint("   UID: $uid");
    debugPrint("   CID: $cid");
    debugPrint("   Device ID: $deviceId");
    debugPrint("   LT: $lt, LN: $ln");
    debugPrint("   Sub Name: $subName");
    debugPrint("   Type: $_typeView");

    fetchEnrollments();
  }

  @override
  void dispose() {
    _dateController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Function to filter enrollments based on search query
  void _filterEnrollments() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        filteredEnrollments = List.from(enrollments);
      } else {
        filteredEnrollments = enrollments.where((enrollment) {
          return enrollment.chitNo.toLowerCase().contains(query) ||
              enrollment.memberName.toLowerCase().contains(query) ||
              enrollment.chitvalue.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  // Function to show the date picker and update the state
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xff1A237E),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            dialogTheme: DialogThemeData(backgroundColor: Colors.white),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
        _dateController.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  // Function to fetch data from the API
  Future<void> fetchEnrollments() async {
    setState(() {
      isLoading = true;
      enrollments = [];
      filteredEnrollments = [];
    });

    Map<String, dynamic> requestParams = Map.from(params);

    if (selectedDate != null) {
      requestParams['date'] = DateFormat('yyyy-MM-dd').format(selectedDate!);
    }

    debugPrint("📤 Fetch Enrollments API Request:");
    requestParams.forEach((key, value) {
      debugPrint("   $key: $value");
    });

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        body: requestParams,
      );

      if (response.statusCode == 200) {
        // Clean the response body by removing any HTML tags
        final cleanedBody = response.body.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        
        // Find the start of JSON data
        final jsonStart = cleanedBody.indexOf(RegExp(r'[\{\[]'));
        
        if (jsonStart == -1) {
          throw FormatException("No JSON data found in response");
        }
        
        final jsonString = cleanedBody.substring(jsonStart);
        final Map<String, dynamic> responseData = json.decode(jsonString);
        final List<dynamic> enrollmentList = responseData['Enrollment'] ?? [];

        if (enrollmentList.isNotEmpty) {
          setState(() {
            enrollments = enrollmentList.map((json) => Enrollment.fromJson(json)).toList();
            filteredEnrollments = List.from(enrollments);
            isLoading = false;
          });
          debugPrint("✅ Loaded ${enrollments.length} enrollments");
        } else {
          setState(() {
            isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No enrollments found for the selected criteria.')),
          );
        }
      } else {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load data: ${response.statusCode}')),
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred: $e')),
      );
      debugPrint("Error fetching enrollments: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: height * 0.01),
        // Date Selection
        GestureDetector(
          onTap: () => _selectDate(context),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: width * 0.04, vertical: height * 0.015),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xff1A237E)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      color: const Color(0xff1A237E),
                      size: width * 0.06,
                    ),
                    SizedBox(width: width * 0.02),
                    Text(
                      _dateController.text.isNotEmpty ? _dateController.text : "Select Date",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.04,
                        color: const Color(0xff1A237E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: height * 0.02),

        // Search Field
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: "Search by Chit No, Name, or Chit Value",
            hintStyle: GoogleFonts.nunito(fontSize: width * 0.04),
            prefixIcon: Icon(
              Icons.search,
              color: const Color(0xff1A237E),
              size: width * 0.06,
            ),
            contentPadding: EdgeInsets.symmetric(vertical: height * 0.015, horizontal: width * 0.04),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xff1A237E)),
            ),
          ),
        ),
        SizedBox(height: height * 0.015),

        // Search Button
        Center(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff1A237E),
              padding: EdgeInsets.symmetric(horizontal: width * 0.2, vertical: height * 0.015),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: fetchEnrollments,
            icon: Icon(Icons.search, color: Colors.white, size: width * 0.05),
            label: Text(
              "Search Enrollments",
              style: GoogleFonts.nunito(fontSize: width * 0.045, color: Colors.white),
            ),
          ),
        ),
        SizedBox(height: height * 0.02),

        // Results Count
        if (!isLoading && filteredEnrollments.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              "Found ${filteredEnrollments.length} enrollment(s)",
              style: GoogleFonts.nunito(
                fontSize: width * 0.04,
                color: const Color(0xff1A237E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

        // Enrollments List
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredEnrollments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: width * 0.15, color: Colors.grey),
                          SizedBox(height: height * 0.02),
                          Text(
                            "No enrollments found",
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.045,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: height * 0.01),
                          Text(
                            "Try adjusting your search criteria or date",
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.035,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredEnrollments.length,
                      itemBuilder: (context, index) {
                        final enrollment = filteredEnrollments[index];
                        return Container(
                          margin: EdgeInsets.only(bottom: height * 0.015),
                          padding: EdgeInsets.all(width * 0.04),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.shade300,
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.confirmation_number, color: const Color(0xff1A237E), size: width * 0.05),
                                  SizedBox(width: width * 0.02),
                                  Expanded(
                                    child: Text("Chit no: ${enrollment.chitNo}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.04,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                        )),
                                  ),
                                ],
                              ),
                              SizedBox(height: height * 0.005),
                              Row(
                                children: [
                                  Icon(Icons.person, color: const Color(0xff1A237E), size: width * 0.05),
                                  SizedBox(width: width * 0.02),
                                  Expanded(
                                    child: Text("Name: ${enrollment.memberName}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.04,
                                          color: Colors.black,
                                        )),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(Icons.date_range, color: const Color(0xff1A237E), size: width * 0.05),
                                  SizedBox(width: width * 0.02),
                                  Expanded(
                                    child: Text("Date: ${enrollment.date}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.04,
                                          color: Colors.black,
                                        )),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(Icons.currency_rupee_rounded, color: const Color(0xff1A237E), size: width * 0.05),
                                  SizedBox(width: width * 0.02),
                                  Expanded(
                                    child: Text("Chit Value: ${enrollment.chitvalue}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.04,
                                          color: Colors.black,
                                        )),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Icon(Icons.article, color: const Color(0xff1A237E), size: width * 0.05),
                                  SizedBox(width: width * 0.02),
                                  Expanded(
                                    child: Text("Collection Type: ${enrollment.collectionType}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.04,
                                          color: Colors.black,
                                        )),
                                  ),
                                ],
                              ),
                              SizedBox(height: height * 0.005),
                              Align(
                                alignment: Alignment.centerRight,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => EnrollmentDetailScreen(
                                          chitNo: enrollment.chitNo,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "View Full Detail >>",
                                    style: GoogleFonts.nunito(
                                      fontSize: width * 0.04,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xff1A237E),
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class EnrollmentDetailScreen extends StatefulWidget {
  final String chitNo;

  const EnrollmentDetailScreen({super.key, required this.chitNo});

  @override
  _EnrollmentDetailScreenState createState() => _EnrollmentDetailScreenState();
}

class _EnrollmentDetailScreenState extends State<EnrollmentDetailScreen> {
  EnrollmentDetail? enrollmentDetail;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchEnrollmentDetails();
  }

  Future<void> fetchEnrollmentDetails() async {
    setState(() {
      isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getInt('uid')?.toString() ?? '0';
    final cid = prefs.getString('cid') ?? '21472147';
    final deviceId = prefs.getString('deviceId') ?? '1234';
    final lt = prefs.getString('lt') ?? '12345';
    final ln = prefs.getString('ln') ?? '12345';

    final Map<String, dynamic> params = {
      "lt": lt,
      "ln": ln,
      "device_id": deviceId,
      "cid": cid,
      "type": _typeAutofill,
      "chit_no": widget.chitNo,
      "uid": uid,
    };

    debugPrint("📤 Fetch Enrollment Details API Request:");
    params.forEach((key, value) {
      debugPrint("   $key: $value");
    });

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        body: params,
      );

      if (response.statusCode == 200) {
        // Clean the response body by removing any HTML tags
        final cleanedBody = response.body.replaceAll(RegExp(r'<[^>]*>'), '').trim();
        
        // Find the start of JSON data
        final jsonStart = cleanedBody.indexOf(RegExp(r'[\{\[]'));
        
        if (jsonStart == -1) {
          throw FormatException("No JSON data found in response");
        }
        
        final jsonString = cleanedBody.substring(jsonStart);
        final Map<String, dynamic> responseData = json.decode(jsonString);
        final List<dynamic> enrollmentList = responseData['Enrollment'] ?? [];

        if (enrollmentList.isNotEmpty) {
          setState(() {
            enrollmentDetail = EnrollmentDetail.fromJson(enrollmentList.first);
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No details found for this enrollment.')),
          );
        }
      } else {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load details: ${response.statusCode}')),
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred: $e')),
      );
      debugPrint("Error fetching enrollment details: $e");
    }
  }

  Widget buildRow(String label, String? value, double width) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: width * 0.32,
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: width * 0.038,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: GoogleFonts.nunito(
                fontSize: width * 0.038,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;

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
          "Enrollment Details",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: const Color(0xff1A237E),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.confirmation_number, color: Colors.white, size: width * 0.06),
                    SizedBox(width: width * 0.03),
                    Text(
                      "Chit No: ${widget.chitNo}",
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: width * 0.045,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : enrollmentDetail == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: width * 0.15, color: Colors.grey),
                              SizedBox(height: 16),
                              Text(
                                "No details available",
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.045,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Card(
                          elevation: 2,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: Colors.black12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: ListView(
                              children: [
                                buildRow("ID NO", enrollmentDetail!.id, width),
                                buildRow("Chit no", enrollmentDetail!.chitNo, width),
                                buildRow("Enroll Date", enrollmentDetail!.enrollDate, width),
                                buildRow("Sub Name", enrollmentDetail!.subName, width),
                                buildRow("Chit Sno", enrollmentDetail!.chitSno, width),
                                buildRow("Mobile", enrollmentDetail!.mobile, width),
                                buildRow("Address", enrollmentDetail!.address, width),
                                buildRow("Group Name", enrollmentDetail!.gname, width),
                                buildRow("Chit Value", enrollmentDetail!.chitValue, width),
                                buildRow("Chit Type", enrollmentDetail!.chitType, width),
                                buildRow("Total Month", enrollmentDetail!.totalMonth, width),
                                buildRow("Commission", enrollmentDetail!.commission, width),
                                buildRow("Ticket No", enrollmentDetail!.ticketNo, width),
                                buildRow("Ticket Qty", enrollmentDetail!.ticketQty, width),
                                buildRow("Ticket Ext", enrollmentDetail!.ticketExt, width),
                                buildRow("Eligible Date", enrollmentDetail!.eligibleDate, width),
                                buildRow("Route", enrollmentDetail!.route, width),
                                buildRow("Agent", enrollmentDetail!.agent, width),
                                buildRow("Coll Type", enrollmentDetail!.colType, width),
                                buildRow("CD date", enrollmentDetail!.cdDate, width),
                                buildRow("TD date", enrollmentDetail!.tdDate, width),
                              ],
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}