import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:shared_preferences/shared_preferences.dart'; // AuthService for saved login values

// ---------------------- MODELS ----------------------
class VerificationStatus {
  final int uid;
  final int cid;
  final String date;
  final String fDate;
  final String leadId;
  final String cate; // Changed from int to String
  final String cusName;
  final String? cname;
  final String? email;
  final String mobile;
  final String address;
  final String adhaarNo;
  final String panNo;
  final String pincode;
  final String fHusband;
  final String dob;
  final String gender;
  final String? agent;
  final int age;
  final String vBy;
  final String remarks;
  final String dtime;
  final String leadStatus;
  final String? state; // Added state field

  VerificationStatus({
    required this.uid,
    required this.cid,
    required this.date,
    required this.fDate,
    required this.leadId,
    required this.cate,
    required this.cusName,
    this.cname,
    this.email,
    required this.mobile,
    required this.address,
    required this.adhaarNo,
    required this.panNo,
    required this.pincode,
    required this.fHusband,
    required this.dob,
    required this.gender,
    this.agent,
    required this.age,
    required this.vBy,
    required this.remarks,
    required this.dtime,
    required this.leadStatus,
    this.state,
  });

  factory VerificationStatus.fromJson(Map<String, dynamic> json) {
    return VerificationStatus(
      uid: 0, // Not present in API response
      cid: 0, // Not present in API response
      date: (json['date'] ?? 'N/A').toString(),
      fDate: 'N/A', // Not present in API response
      leadId: (json['lead_id'] ?? '').toString(),
      cate: (json['cate'] ?? 'Enquiry').toString(),
      cusName: (json['cus_name'] ?? '').toString(),
      cname: null, // Not present in API response
      email: json['email']?.toString(),
      mobile: (json['mobile'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      adhaarNo: (json['adhaar_no'] ?? '').toString(),
      panNo: (json['pan_no'] ?? '').toString(),
      pincode: (json['pincode'] == null || json['pincode'] == '')
          ? 'N/A'
          : json['pincode'].toString(),
      fHusband: (json['f_husband'] ?? '').toString(),
      dob: (json['dob'] == '0000-00-00' || json['dob'] == null)
          ? 'N/A'
          : json['dob'].toString(),
      gender: (json['gender'] ?? '').toString(),
      agent: null, // Not present in API response
      age: (json['age'] ?? 0) as int,
      vBy: '', // Not present in API response
      remarks: (json['remarks'] ?? '').toString(),
      dtime: '', // Not present in API response
      leadStatus: (json['lead_status'] ?? 'PENDING').toString(),
      state: json['state']?.toString(),
    );
  }
}

// ---------------------- MAIN SCREEN ----------------------
class Verificationstatus extends StatefulWidget {
  const Verificationstatus({super.key});

  @override
  State<Verificationstatus> createState() => _VerificationstatusState();
}

class _VerificationstatusState extends State<Verificationstatus> {
  List<VerificationStatus> _allStatuses = [];
  List<VerificationStatus> _filteredStatuses = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController agentController = TextEditingController();
  String? _selectedStatusFilter;
  DateTime? _selectedDate;
  final TextEditingController _dateController = TextEditingController();
  String cid = '';
  String ln = '';
  String lt = '';
  String deviceId = '';
  String uid = '';
  String staffId = '';
  String ledgerId = '';
  String staff = '';

  // API Config
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  static const String verificationReportType = '169';
  static const String verifiedDetailsType =
      '174'; // New API type for verified details

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();
    _fetchVerificationReport();
    _searchController.addListener(_filterStatuses);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateController.dispose();
    agentController.dispose();
    super.dispose();
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      setState(() {
        cid = prefs.getString('cid') ?? '21472147';
        ln = prefs.getString('ln') ?? '13';
        lt = prefs.getString('lt') ?? '278';
        deviceId = prefs.getString('device_id') ?? '9292';
        uid = prefs.getInt('uid')?.toString() ?? '12'; // Staff ID for API
        staffId = prefs.getInt('uid')?.toString() ?? '7'; // Default staff ID
        ledgerId = prefs.getInt('led_id')?.toString() ?? '';

        // Auto-fill agent name from user data
        dynamic userData = prefs.get("user_data");
        if (userData != null) {
          try {
            if (userData is String) userData = json.decode(userData);
            if (userData is Map<String, dynamic>) {
              agentController.text = userData["name"]?.toString() ?? "";
            } else if (userData is List && userData.isNotEmpty) {
              agentController.text = userData.first["name"]?.toString() ?? "";
            }
          } catch (_) {}
        }
      });

      // Fetch all customers on init
      _fetchVerificationReport();
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '12';
        staffId = '7';
      });
    }
  }

  Future<void> _fetchVerificationReport({String? cusName, String? date}) async {
    setState(() {
      _isLoading = true;
      if (cusName == null && date == null) {
        _allStatuses = [];
        _filteredStatuses = [];
      }
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';
      //  final led_id = await AuthService.getLedgerId() ?? '';

      final Map<String, String> body = {
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        //'uid': uid,
        'type': verificationReportType,
        'staff': ledgerId,
      };

      // Add cus_name parameter if provided
      if (cusName != null && cusName.isNotEmpty) {
        body['cus_name'] = cusName;
      }

      // Add date parameter if provided
      if (date != null && date.isNotEmpty) {
        body['date'] = date;
      }

      final response = await http.post(Uri.parse(apiUrl), body: body);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        print('API Response: $jsonResponse');

        if (jsonResponse['error'] == false) {
          List<dynamic> data = jsonResponse['data'];
          setState(() {
            _allStatuses = data
                .map((item) => VerificationStatus.fromJson(item))
                .toList();
            _filteredStatuses = _allStatuses;
          });
        } else {
          _showErrorSnackbar(
            'Error: ${jsonResponse['message'] ?? jsonResponse['error_msg']}',
          );
        }
      } else {
        _showErrorSnackbar('Server Error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackbar('Failed to fetch data. Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: const Color(0xff1A237E),
            colorScheme: const ColorScheme.light(
              primary: Color(0xff1A237E),
              onPrimary: Colors.white,
            ),
            buttonTheme: const ButtonThemeData(
              textTheme: ButtonTextTheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
      // Fetch data with selected date
      _fetchVerificationReport(date: _dateController.text);
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
      _dateController.clear();
    });
    // Fetch all data without date filter
    _fetchVerificationReport();
  }

  void _filterStatuses() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _filteredStatuses = _allStatuses.where((status) {
        // Text search filter
        final isMatchByName = status.cusName.toLowerCase().contains(query);
        final isMatchByMobile = status.mobile.contains(query);
        final isMatchById = status.leadId.toString().contains(query);

        // Status filter
        final isMatchByStatus =
            _selectedStatusFilter == null ||
            status.leadStatus == _selectedStatusFilter;

        return (isMatchByName || isMatchByMobile || isMatchById) &&
            isMatchByStatus;
      }).toList();
    });
  }

  void _setStatusFilter(String? status) {
    setState(() {
      _selectedStatusFilter = status;
    });
    _filterStatuses();
  }

  void _performApiSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty || _selectedDate != null) {
      _fetchVerificationReport(
        cusName: query.isNotEmpty ? query : null,
        date: _selectedDate != null ? _dateController.text : null,
      );
    } else {
      _fetchVerificationReport();
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'VERIFIED':
        return Colors.green;
      case 'PENDING':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  // ---------------------- UI ----------------------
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
          "Verification Status Report",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.05,
          vertical: height * 0.015,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Filter
            Container(
              padding: EdgeInsets.symmetric(
                vertical: 10,
                horizontal: width * 0.03,
              ),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: Color(0xff1A237E),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    "Date Filter:",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.038,
                      fontWeight: FontWeight.w600,
                      color: Color(0xff1A237E),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _dateController,
                      readOnly: true,
                      decoration: InputDecoration(
                        hintText: "Select a date",
                        hintStyle: GoogleFonts.nunito(),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onTap: () => _selectDate(context),
                    ),
                  ),
                  if (_selectedDate != null)
                    IconButton(
                      icon: Icon(Icons.clear, color: Colors.red, size: 20),
                      onPressed: _clearDateFilter,
                      tooltip: 'Clear date filter',
                    ),
                  IconButton(
                    icon: Icon(Icons.calendar_month, color: Color(0xff1A237E)),
                    onPressed: () => _selectDate(context),
                    tooltip: 'Pick a date',
                  ),
                ],
              ),
            ),
            SizedBox(height: height * 0.02),

            // Search and Status Filter Row
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search by Name, Mobile or ID",
                      hintStyle: GoogleFonts.nunito(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Color(0xff1A237E),
                      ),
                    ),
                    onSubmitted: (_) => _performApiSearch(),
                  ),
                ),
                SizedBox(width: width * 0.02),
                IconButton(
                  icon: const Icon(Icons.search, color: Color(0xff1A237E)),
                  onPressed: _performApiSearch,
                  tooltip: 'Search via API',
                ),
              ],
            ),
            SizedBox(height: height * 0.02),

            // Status Filter Chips
            Text(
              "Filter by Status:",
              style: GoogleFonts.nunito(
                fontSize: width * 0.038,
                fontWeight: FontWeight.w600,
                color: Color(0xff1A237E),
              ),
            ),
            SizedBox(height: height * 0.01),
            Wrap(
              spacing: 10,
              children: [
                FilterChip(
                  label: Text('ALL', style: GoogleFonts.nunito()),
                  selected: _selectedStatusFilter == null,
                  onSelected: (_) => _setStatusFilter(null),
                  backgroundColor: Colors.grey[200],
                  selectedColor: Color(0xff1A237E),
                  labelStyle: GoogleFonts.nunito(
                    color: _selectedStatusFilter == null
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                FilterChip(
                  label: Text('VERIFIED', style: GoogleFonts.nunito()),
                  selected: _selectedStatusFilter == 'VERIFIED',
                  onSelected: (_) => _setStatusFilter('VERIFIED'),
                  backgroundColor: Colors.grey[200],
                  selectedColor: Colors.green,
                  labelStyle: GoogleFonts.nunito(
                    color: _selectedStatusFilter == 'VERIFIED'
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
                FilterChip(
                  label: Text('PENDING', style: GoogleFonts.nunito()),
                  selected: _selectedStatusFilter == 'PENDING',
                  onSelected: (_) => _setStatusFilter('PENDING'),
                  backgroundColor: Colors.grey[200],
                  selectedColor: Colors.orange,
                  labelStyle: GoogleFonts.nunito(
                    color: _selectedStatusFilter == 'PENDING'
                        ? Colors.white
                        : Colors.black,
                  ),
                ),
              ],
            ),
            SizedBox(height: height * 0.02),

            // Filters Info
            if (_selectedDate != null ||
                _searchController.text.isNotEmpty ||
                _selectedStatusFilter != null)
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[100]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.filter_alt, color: Color(0xff1A237E), size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getFiltersInfo(),
                        style: GoogleFonts.nunito(
                          fontSize: width * 0.035,
                          color: Color(0xff1A237E),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        _clearDateFilter();
                        _setStatusFilter(null);
                      },
                      child: Text(
                        "Clear All",
                        style: GoogleFonts.nunito(
                          fontSize: width * 0.035,
                          color: Colors.red,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(height: height * 0.02),

            // Results Count
            if (_filteredStatuses.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: height * 0.01),
                child: Row(
                  children: [
                    Text(
                      "Showing ${_filteredStatuses.length} of ${_allStatuses.length} record(s)",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.036,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Spacer(),
                    // Status Count Summary
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: 5),
                        Text(
                          "${_allStatuses.where((s) => s.leadStatus == 'VERIFIED').length} Verified",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.034,
                            color: Colors.green,
                          ),
                        ),
                        SizedBox(width: 15),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: 5),
                        Text(
                          "${_allStatuses.where((s) => s.leadStatus == 'PENDING').length} Pending",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.034,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

            // Main Content
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A237E),
                      ),
                    )
                  : _filteredStatuses.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 60,
                            color: Colors.grey[400],
                          ),
                          SizedBox(height: 10),
                          Text(
                            _getEmptyStateMessage(),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.045,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredStatuses.length,
                      itemBuilder: (context, index) {
                        var item = _filteredStatuses[index];
                        return Card(
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                            side: BorderSide(
                              color: _getStatusColor(
                                item.leadStatus,
                              ).withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          margin: EdgeInsets.only(bottom: height * 0.015),
                          child: Padding(
                            padding: EdgeInsets.all(width * 0.04),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header with Status
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.person_pin_circle,
                                          color: const Color(0xff1A237E),
                                          size: width * 0.05,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          " Lead ID: ${item.leadId}",
                                          style: GoogleFonts.nunito(
                                            fontSize: width * 0.04,
                                            color: Colors.black,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(
                                          item.leadStatus,
                                        ).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _getStatusColor(
                                            item.leadStatus,
                                          ),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: _getStatusColor(
                                                item.leadStatus,
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            item.leadStatus,
                                            style: GoogleFonts.nunito(
                                              fontSize: width * 0.035,
                                              color: _getStatusColor(
                                                item.leadStatus,
                                              ),
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: height * 0.01),

                                // Customer Details
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person,
                                      color: const Color(0xff1A237E),
                                      size: width * 0.05,
                                    ),
                                    SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "Name: ${item.cusName}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.038,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: height * 0.005),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.phone_android_rounded,
                                      color: const Color(0xff1A237E),
                                      size: width * 0.05,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      "Mobile: ${item.mobile}",
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.038,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: height * 0.005),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_month,
                                      color: const Color(0xff1A237E),
                                      size: width * 0.05,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      "Date: ${item.date}",
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.038,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: height * 0.005),
                                // Added State field
                                if (item.state != null &&
                                    item.state!.isNotEmpty)
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.location_city,
                                        color: const Color(0xff1A237E),
                                        size: width * 0.05,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        "State: ${item.state!}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.038,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (item.state != null &&
                                    item.state!.isNotEmpty)
                                  SizedBox(height: height * 0.005),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      color: const Color(0xff1A237E),
                                      size: width * 0.05,
                                    ),
                                    SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "Address: ${item.address}",
                                        style: GoogleFonts.nunito(
                                          fontSize: width * 0.038,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // Additional Info if available
                                if (item.fHusband.isNotEmpty)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: height * 0.005,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.family_restroom,
                                          color: const Color(0xff1A237E),
                                          size: width * 0.05,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          "Father/Husband: ${item.fHusband}",
                                          style: GoogleFonts.nunito(
                                            fontSize: width * 0.038,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                SizedBox(height: height * 0.01),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              VerificationDetailScreen(
                                                verification: item,
                                              ),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      "View Full Detail »",
                                      style: GoogleFonts.nunito(
                                        color: const Color(0xff1A237E),
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _getFiltersInfo() {
    List<String> filters = [];
    if (_selectedDate != null) {
      filters.add("Date: ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}");
    }
    if (_searchController.text.isNotEmpty) {
      filters.add("Search: ${_searchController.text}");
    }
    if (_selectedStatusFilter != null) {
      filters.add("Status: $_selectedStatusFilter");
    }
    return "Active filters: ${filters.join(', ')}";
  }

  String _getEmptyStateMessage() {
    if (_selectedStatusFilter != null) {
      return "No $_selectedStatusFilter records found";
    } else if (_searchController.text.isNotEmpty) {
      return "No results found for '${_searchController.text}'";
    } else if (_selectedDate != null) {
      return "No records found for ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}";
    }
    return "No verification records found";
  }
}

// ---------------------- DETAIL SCREEN ----------------------
class VerificationDetailScreen extends StatefulWidget {
  final VerificationStatus verification;
  const VerificationDetailScreen({super.key, required this.verification});

  @override
  State<VerificationDetailScreen> createState() =>
      _VerificationDetailScreenState();
}

class _VerificationDetailScreenState extends State<VerificationDetailScreen> {
  Map<String, dynamic>? _loanDetails;
  bool _isLoadingLoanDetails = false;
  String? _errorMessage;

  // API Config
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  static const String verifiedDetailsType = '174';

  // Map string category to numeric key for type 174
  String _getCategoryKey(String cate) {
    // Based on your API response where cate is "Enquiry"
    // We need to map it to the appropriate key for type 174
    // For now, let's use a default mapping
    if (cate == 'Cow Loan') return '16001';
    if (cate == 'Business Loan') return '16002';
    if (cate == 'Gold Loan') return '16003';
    // Default for "Enquiry" or other string categories
    return '16001'; // Default to Cow Loan category
  }

  @override
  void initState() {
    super.initState();
    // Only fetch loan details if the status is VERIFIED
    if (widget.verification.leadStatus == 'VERIFIED') {
      _fetchLoanDetails();
    }
  }

  Future<void> _fetchLoanDetails() async {
    if (_isLoadingLoanDetails) return;

    setState(() {
      _isLoadingLoanDetails = true;
      _errorMessage = null;
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      // Use the verification date or current date
      final verificationDate = widget.verification.date != 'N/A'
          ? widget.verification.date
          : DateFormat('yyyy-MM-dd').format(DateTime.now());

      final Map<String, String> body = {
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'uid': uid,
        'type': verifiedDetailsType,
        'date': verificationDate,
      };

      print(
        '🔍 FETCHING LOAN DETAILS FOR LEAD ${widget.verification.leadId}, CATEGORY: ${widget.verification.cate}',
      );

      final response = await http.post(Uri.parse(apiUrl), body: body);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        print('Loan Details API Response: $jsonResponse');

        if (jsonResponse['error'] == false && jsonResponse['data'] != null) {
          final data = jsonResponse['data'];

          // Find loan details for this specific lead ID
          final leadId = widget.verification.leadId;
          final category = widget.verification.cate;
          final categoryKey = _getCategoryKey(category);

          print('🔍 Looking for Lead ID: $leadId in Category: $categoryKey');

          if (data[categoryKey] != null && data[categoryKey] is List) {
            final List<dynamic> categoryData = data[categoryKey];
            print(
              '📊 Found ${categoryData.length} items in category $categoryKey',
            );

            // Search for the specific lead in the category data
            for (var item in categoryData) {
              final itemLeadId = item['lead_id']?.toString();
              print('🔍 Checking item with lead_id: $itemLeadId');

              if (itemLeadId == leadId) {
                print('✅ Found matching loan details for Lead ID: $leadId');
                setState(() {
                  _loanDetails = item;
                });
                return;
              }
            }

            // If we get here, no matching lead was found
            print('❌ No matching lead found in category $categoryKey');
            print('📋 Available lead IDs in this category:');
            for (var item in categoryData) {
              print('  - ${item['lead_id']}');
            }

            setState(() {
              _errorMessage =
                  'No loan details found for Lead ID: $leadId in category $categoryKey';
            });
          } else {
            print('❌ Category $categoryKey not found or empty in response');
            print('📋 Available categories in response: ${data.keys}');
            setState(() {
              _errorMessage = 'No data found for category $categoryKey';
            });
          }
        } else {
          setState(() {
            _errorMessage =
                jsonResponse['message'] ??
                jsonResponse['error_msg'] ??
                'Failed to load loan details';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Server Error: ${response.statusCode}';
        });
      }
    } catch (e) {
      print('❌ Error fetching loan details: $e');
      setState(() {
        _errorMessage = 'Failed to fetch loan details. Error: $e';
      });
    } finally {
      setState(() => _isLoadingLoanDetails = false);
    }
  }

  Widget buildDetailRow(
    IconData icon,
    String title,
    String value,
    double width,
    double height, {
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.007),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xff1A237E), size: width * 0.05),
          SizedBox(width: width * 0.02),
          SizedBox(
            width: width * 0.35,
            child: Text(
              title,
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w600,
                fontSize: width * 0.038,
                color: const Color(0xff1A237E),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: width * 0.038,
                color: valueColor ?? Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'VERIFIED':
        return Colors.green;
      case 'PENDING':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  // Build loan details section based on category
  Widget _buildLoanDetailsSection(double width, double height) {
    if (widget.verification.leadStatus != 'VERIFIED') {
      return SizedBox.shrink();
    }

    if (_isLoadingLoanDetails) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: height * 0.02),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xff1A237E)),
        ),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: EdgeInsets.all(12),
        margin: EdgeInsets.symmetric(vertical: height * 0.01),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red[200]!),
        ),
        child: Row(
          children: [
            Icon(Icons.error, color: Colors.red, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                _errorMessage!,
                style: GoogleFonts.nunito(
                  fontSize: width * 0.035,
                  color: Colors.red[700],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_loanDetails == null) {
      return SizedBox.shrink();
    }

    final loanDetails = _loanDetails!;
    List<Widget> loanDetailsWidgets = [];

    // Determine category based on string value
    final category = widget.verification.cate.toLowerCase();

    if (category.contains('cow') ||
        category == 'enquiry' ||
        category == 'lead') {
      // Cow Loan Details
      loanDetailsWidgets.addAll([
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            "Loan Details",
            style: GoogleFonts.nunito(
              fontSize: width * 0.04,
              color: Colors.green[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (loanDetails['name'] != null)
          buildDetailRow(
            Icons.person,
            "Applicant Name",
            loanDetails['name'].toString(),
            width,
            height,
          ),
        if (loanDetails['f_name'] != null)
          buildDetailRow(
            Icons.family_restroom,
            "Father's Name",
            loanDetails['f_name'].toString(),
            width,
            height,
          ),
        if (loanDetails['cow_breed'] != null)
          buildDetailRow(
            Icons.agriculture,
            "Cow Breed",
            loanDetails['cow_breed'].toString(),
            width,
            height,
          ),
        if (loanDetails['cow_no'] != null)
          buildDetailRow(
            Icons.numbers,
            "Cow Number",
            loanDetails['cow_no'].toString(),
            width,
            height,
          ),
        if (loanDetails['annual_inc'] != null)
          buildDetailRow(
            Icons.attach_money,
            "Annual Income",
            loanDetails['annual_inc'].toString(),
            width,
            height,
          ),
        if (loanDetails['f_location'] != null)
          buildDetailRow(
            Icons.location_on,
            "Farm Location",
            loanDetails['f_location'].toString(),
            width,
            height,
          ),
        if (loanDetails['loan_amt_req'] != null)
          buildDetailRow(
            Icons.money,
            "Loan Amount Required",
            loanDetails['loan_amt_req'].toString(),
            width,
            height,
          ),
        if (loanDetails['loan_tenure'] != null)
          buildDetailRow(
            Icons.calendar_today,
            "Loan Tenure",
            loanDetails['loan_tenure'].toString(),
            width,
            height,
          ),
        if (loanDetails['monthly_milk_income'] != null)
          buildDetailRow(
            Icons.monetization_on,
            "Monthly Milk Income",
            loanDetails['monthly_milk_income'].toString(),
            width,
            height,
          ),
        if (loanDetails['dtime'] != null)
          buildDetailRow(
            Icons.access_time,
            "Submitted At",
            loanDetails['dtime'].toString(),
            width,
            height,
          ),
      ]);
    } else if (category.contains('business')) {
      // Business Loan Details
      loanDetailsWidgets.addAll([
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            "Business Loan Details",
            style: GoogleFonts.nunito(
              fontSize: width * 0.04,
              color: Colors.blue[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (loanDetails['name'] != null)
          buildDetailRow(
            Icons.person,
            "Applicant Name",
            loanDetails['name'].toString(),
            width,
            height,
          ),
        if (loanDetails['business_name'] != null)
          buildDetailRow(
            Icons.business,
            "Business Name",
            loanDetails['business_name'].toString(),
            width,
            height,
          ),
        if (loanDetails['business_address'] != null)
          buildDetailRow(
            Icons.location_on,
            "Business Address",
            loanDetails['business_address'].toString(),
            width,
            height,
          ),
        if (loanDetails['year_of_business'] != null)
          buildDetailRow(
            Icons.calendar_today,
            "Years in Business",
            loanDetails['year_of_business'].toString(),
            width,
            height,
          ),
        if (loanDetails['loan_amount'] != null)
          buildDetailRow(
            Icons.money,
            "Loan Amount",
            loanDetails['loan_amount'].toString(),
            width,
            height,
          ),
        if (loanDetails['sanctioned_amount'] != null)
          buildDetailRow(
            Icons.money,
            "Sanctioned Amount",
            loanDetails['sanctioned_amount'].toString(),
            width,
            height,
          ),
        if (loanDetails['interest_rate'] != null)
          buildDetailRow(
            Icons.percent,
            "Interest Rate",
            loanDetails['interest_rate'].toString(),
            width,
            height,
          ),
        if (loanDetails['monthly_income'] != null)
          buildDetailRow(
            Icons.attach_money,
            "Monthly Income",
            loanDetails['monthly_income'].toString(),
            width,
            height,
          ),
        if (loanDetails['turnover'] != null)
          buildDetailRow(
            Icons.bar_chart,
            "Turnover",
            loanDetails['turnover'].toString(),
            width,
            height,
          ),
        if (loanDetails['dtime'] != null)
          buildDetailRow(
            Icons.access_time,
            "Submitted At",
            loanDetails['dtime'].toString(),
            width,
            height,
          ),
      ]);
    } else if (category.contains('gold')) {
      // Gold Loan Details
      loanDetailsWidgets.addAll([
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            "Gold Loan Details",
            style: GoogleFonts.nunito(
              fontSize: width * 0.04,
              color: Colors.amber[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (loanDetails['name'] != null)
          buildDetailRow(
            Icons.person,
            "Applicant Name",
            loanDetails['name'].toString(),
            width,
            height,
          ),
        if (loanDetails['gold_type'] != null)
          buildDetailRow(
            Icons.diamond,
            "Gold Type",
            loanDetails['gold_type'].toString(),
            width,
            height,
          ),
        if (loanDetails['gross_weight'] != null)
          buildDetailRow(
            Icons.scale,
            "Gross Weight",
            loanDetails['gross_weight'].toString(),
            width,
            height,
          ),
        if (loanDetails['net_weight'] != null)
          buildDetailRow(
            Icons.scale,
            "Net Weight",
            loanDetails['net_weight'].toString(),
            width,
            height,
          ),
        if (loanDetails['gold_purity'] != null)
          buildDetailRow(
            Icons.percent,
            "Gold Purity",
            loanDetails['gold_purity'].toString(),
            width,
            height,
          ),
        if (loanDetails['market_value_per_g'] != null)
          buildDetailRow(
            Icons.monetization_on,
            "Market Value/Gram",
            loanDetails['market_value_per_g'].toString(),
            width,
            height,
          ),
        if (loanDetails['elligible_loan_amt'] != null)
          buildDetailRow(
            Icons.money,
            "Eligible Loan Amount",
            loanDetails['elligible_loan_amt'].toString(),
            width,
            height,
          ),
        if (loanDetails['requested_loan_amt'] != null)
          buildDetailRow(
            Icons.money,
            "Requested Loan Amount",
            loanDetails['requested_loan_amt'].toString(),
            width,
            height,
          ),
        if (loanDetails['interest_rate'] != null)
          buildDetailRow(
            Icons.percent,
            "Interest Rate",
            loanDetails['interest_rate'].toString(),
            width,
            height,
          ),
        if (loanDetails['dtime'] != null)
          buildDetailRow(
            Icons.access_time,
            "Submitted At",
            loanDetails['dtime'].toString(),
            width,
            height,
          ),
      ]);
    }

    return Column(children: loanDetailsWidgets);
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
          "Verification Details",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.05,
          vertical: height * 0.015,
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Status Banner
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _getStatusColor(
                    widget.verification.leadStatus,
                  ).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _getStatusColor(widget.verification.leadStatus),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _getStatusColor(widget.verification.leadStatus),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "VERIFICATION STATUS",
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.035,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            widget.verification.leadStatus,
                            style: GoogleFonts.nunito(
                              fontSize: width * 0.045,
                              color: _getStatusColor(
                                widget.verification.leadStatus,
                              ),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.verification.leadStatus == 'VERIFIED')
                            Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                _getLoanTypeString(widget.verification.cate),
                                style: GoogleFonts.nunito(
                                  fontSize: width * 0.035,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      widget.verification.leadStatus == 'VERIFIED'
                          ? Icons.verified
                          : Icons.pending_actions,
                      color: _getStatusColor(widget.verification.leadStatus),
                      size: 30,
                    ),
                  ],
                ),
              ),
              SizedBox(height: height * 0.02),

              // Details Card
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: Colors.black54, width: 1),
                ),
                child: Padding(
                  padding: EdgeInsets.all(width * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Personal Details
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          "Personal Details",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Color(0xff1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      buildDetailRow(
                        Icons.person,
                        "Lead ID",
                        widget.verification.leadId.toString(),
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.person,
                        "Name",
                        widget.verification.cusName,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.phone_android_rounded,
                        "Mobile",
                        widget.verification.mobile,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.calendar_month,
                        "Date of Birth",
                        widget.verification.dob,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.person,
                        "Gender",
                        widget.verification.gender,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.family_restroom,
                        "Father/Husband",
                        widget.verification.fHusband,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.numbers,
                        "Age",
                        widget.verification.age.toString(),
                        width,
                        height,
                      ),
                      // Added State field
                      if (widget.verification.state != null &&
                          widget.verification.state!.isNotEmpty)
                        buildDetailRow(
                          Icons.location_city,
                          "State",
                          widget.verification.state!,
                          width,
                          height,
                        ),

                      SizedBox(height: height * 0.02),

                      // Address Details
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          "Address Details",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Color(0xff1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      buildDetailRow(
                        Icons.location_on,
                        "Address",
                        widget.verification.address,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.pin,
                        "Pincode",
                        widget.verification.pincode,
                        width,
                        height,
                      ),

                      SizedBox(height: height * 0.02),

                      // Document Details
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          "Document Details",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Color(0xff1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      buildDetailRow(
                        Icons.credit_card,
                        "Aadhar Number",
                        widget.verification.adhaarNo,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.credit_card,
                        "PAN Number",
                        widget.verification.panNo,
                        width,
                        height,
                      ),

                      SizedBox(height: height * 0.02),

                      // Loan Details (Only for verified items - fetched on-demand)
                      _buildLoanDetailsSection(width, height),

                      SizedBox(height: height * 0.02),

                      // Verification Details
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          "Verification Details",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Color(0xff1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      buildDetailRow(
                        Icons.calendar_today,
                        "Submission Date",
                        widget.verification.date,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.calendar_today,
                        "Verification Date",
                        widget.verification.fDate,
                        width,
                        height,
                      ),
                      buildDetailRow(
                        Icons.category,
                        "Category",
                        widget.verification.cate,
                        width,
                        height,
                      ), // Display string category

                      // buildDetailRow(Icons.verified_user, "Verified By",
                      //     widget.verification.vBy, width, height),
                      // buildDetailRow(Icons.access_time, "Date Time",
                      //     widget.verification.dtime, width, height),
                      SizedBox(height: height * 0.02),

                      // Remarks
                      Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                          "Remarks",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.04,
                            color: Color(0xff1A237E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Text(
                          widget.verification.remarks.isNotEmpty
                              ? widget.verification.remarks
                              : "No remarks provided",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.038,
                            color: widget.verification.remarks.isNotEmpty
                                ? Colors.black87
                                : Colors.grey[500],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getLoanTypeString(String category) {
    // Return the category string as is
    return category;
  }

  String _getCategoryDisplayString(String category) {
    // Return the category string as is
    return category;
  }
}
