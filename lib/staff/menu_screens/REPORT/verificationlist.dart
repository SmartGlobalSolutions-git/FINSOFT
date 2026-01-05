import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart'; // For date formatting

import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:shared_preferences/shared_preferences.dart'; // AuthService for saved login values

// ---------------------- MODEL ----------------------
class Subscriber {
  final int cusId;
  final String date;
  final String name;
  final String mobile;
  final String address;
  final String aadhar;
  final String pan;
  final String dob;
  final String pin;
  final String state;
  final String district;
  final String cate;

  Subscriber({
    required this.cusId,
    required this.date,
    required this.name,
    required this.mobile,
    required this.address,
    required this.aadhar,
    required this.pan,
    required this.dob,
    required this.pin,
    required this.state,
    required this.district,
    required this.cate,
  });

  factory Subscriber.fromJson(Map<String, dynamic> json) {
    return Subscriber(
      cusId: (json['id'] ?? 0) as int,
      date: (json['date'] ?? 'N/A').toString(),
      name: (json['cus_name'] ?? '').toString(),
      mobile: (json['mobile'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      aadhar: (json['adhaar_no'] ?? '').toString(),
      pan: (json['pan_no'] ?? '').toString(),
      dob: (json['dob'] == '0000-00-00' || json['dob'] == null)
          ? 'N/A'
          : json['dob'].toString(),
      pin: (json['pincode'] == null || json['pincode'] == 0)
          ? 'N/A'
          : json['pincode'].toString(),
      state: (json['state'] == null || json['state'] == 0)
          ? 'N/A'
          : json['state'].toString(),
      district: (json['district'] == null || json['district'] == 0)
          ? 'N/A'
          : json['district'].toString(),
      cate: (json['cate'] ?? '').toString(),
    );
  }
}


// ---------------------- MAIN SCREEN ----------------------
class Verificationlist extends StatefulWidget {
  const Verificationlist({super.key});

  @override
  State<Verificationlist> createState() => _VerificationlistState();
}

class _VerificationlistState extends State<Verificationlist> {
  List<Subscriber> _allSubscribers = [];
  List<Subscriber> _filteredSubscribers = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  DateTime? _selectedDate;
  final TextEditingController _dateController = TextEditingController();
  
  // Shared preferences variables
String cid = '';
String ln = '';
String lt = '';
String deviceId = '';
String uid = '';
String staffId = '';
String ledgerId = '';
String staff = '';

  final TextEditingController agentController = TextEditingController();
  

  // API Config
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  static const String type = '167'; // Fixed for this report

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();
    
    _searchController.addListener(_filterSubscribers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateController.dispose();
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
      _fetchSubscriberReport();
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
  

  
  Future<void> _fetchSubscriberReport({String? cusName, String? date}) async {
    setState(() {
      _isLoading = true;
      if (cusName == null && date == null) {
        _allSubscribers = [];
        _filteredSubscribers = [];
      }
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';
     // final staff = (await AuthService.getLedgerId())?.toString() ?? '4'; // Using login name as staff identifier

      final Map<String, String> body = {
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'uid': uid,
        'type': type,
        'staff': ledgerId, // Using login name as staff identifier
      };

      // Add cus_name parameter if provided
      if (cusName != null && cusName.isNotEmpty) {
        body['cus_name'] = cusName;
        _isSearching = true;
      } else {
        _isSearching = false;
      }

      // Add date parameter if provided
      if (date != null && date.isNotEmpty) {
        body['date'] = date;
      }

      final response = await http.post(Uri.parse(apiUrl), body: body);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        print(  '🔍 API Response: $jsonResponse'); // Debug log

        if (jsonResponse['error'] == false) {
          List<dynamic> data = jsonResponse['data'];
          setState(() {
            _allSubscribers =
                data.map((item) => Subscriber.fromJson(item)).toList();
            _filteredSubscribers = _allSubscribers;
          });
        } else {
          _showErrorSnackbar('Error: ${jsonResponse['message'] ?? jsonResponse['error_msg']}');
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
      _fetchSubscriberReport(date: _dateController.text);
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
      _dateController.clear();
    });
    // Fetch all data without date filter
    _fetchSubscriberReport();
  }

  void _filterSubscribers() {
    final query = _searchController.text.toLowerCase();
    if (query.isEmpty) {
      // If search field is empty and we were previously searching,
      // fetch all data again
      if (_isSearching) {
        _fetchSubscriberReport();
      } else {
        setState(() {
          _filteredSubscribers = _allSubscribers;
        });
      }
    } else {
      // Perform local filtering on already loaded data
      setState(() {
        _filteredSubscribers = _allSubscribers.where((subscriber) {
          final isMatchByCusId = subscriber.cusId.toString().contains(query);
          final isMatchByName = subscriber.name.toLowerCase().contains(query);
          return isMatchByCusId || isMatchByName;
        }).toList();
      });
    }
  }

  void _performApiSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty || _selectedDate != null) {
      _fetchSubscriberReport(
        cusName: query.isNotEmpty ? query : null,
        date: _selectedDate != null ? _dateController.text : null,
      );
    } else {
      _fetchSubscriberReport();
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildDateFilterSection(double width) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 10, horizontal: width * 0.03),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_today, color: Color(0xff1A237E), size: 20),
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
    );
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
          " Verification Report",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Filter Section
            _buildDateFilterSection(width),
            SizedBox(height: height * 0.02),
            
            // Search Section
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: "Search by Lead ID or Name",
                      hintStyle: GoogleFonts.nunito(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      prefixIcon: const Icon(Icons.search, color: Color(0xff1A237E)),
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
            
            // Search Status
            if (_isSearching && _searchController.text.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: height * 0.01),
                child: Row(
                  children: [
                    Text(
                      "Searching for: ",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.038,
                        color: Color(0xff1A237E),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      _searchController.text,
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.038,
                        color: Color(0xff1A237E),
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            
            if (_selectedDate != null)
              Padding(
                padding: EdgeInsets.only(bottom: height * 0.01),
                child: Row(
                  children: [
                    Text(
                      "Date selected: ",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.038,
                        color: Color(0xff1A237E),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      DateFormat('dd-MM-yyyy').format(_selectedDate!),
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.038,
                        color: Color(0xff1A237E),
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Spacer(),
                    TextButton(
                      onPressed: _clearDateFilter,
                      child: Text(
                        "Clear Date",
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
            
            // Results Count
            if (_filteredSubscribers.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: height * 0.01),
                child: Text(
                  "Showing ${_filteredSubscribers.length} result(s)",
                  style: GoogleFonts.nunito(
                    fontSize: width * 0.036,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            
            // Main Content
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xff1A237E)))
                  : _filteredSubscribers.isEmpty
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
                                _selectedDate != null && _searchController.text.isNotEmpty
                                    ? "No results found for '${_searchController.text}' on ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}"
                                    : _selectedDate != null
                                        ? "No results found for ${DateFormat('dd-MM-yyyy').format(_selectedDate!)}"
                                        : _searchController.text.isNotEmpty
                                            ? "No results found for '${_searchController.text}'"
                                            : "No subscribers found",
                                textAlign: TextAlign.center,
                                style: GoogleFonts.nunito(
                                    fontSize: width * 0.045, color: Colors.grey[600]),
                              ),
                              if (_selectedDate != null || _searchController.text.isNotEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 15),
                                  child: TextButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      _clearDateFilter();
                                    },
                                    child: Text(
                                      "Clear all filters",
                                      style: GoogleFonts.nunito(
                                        fontSize: width * 0.04,
                                        color: Color(0xff1A237E),
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredSubscribers.length,
                          itemBuilder: (context, index) {
                            var item = _filteredSubscribers[index];
                            return Card(
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side: const BorderSide(color: Colors.black, width: 1),
                              ),
                              margin: EdgeInsets.only(bottom: height * 0.015),
                              child: Padding(
                                padding: EdgeInsets.all(width * 0.04),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.person_pin_circle,
                                            color: const Color(0xff1A237E),
                                            size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Lead ID: ${item.cusId}",
                                            style: GoogleFonts.nunito(
                                                fontSize: width * 0.04,
                                                color: Colors.black)),
                                      ],
                                    ),
                                    SizedBox(height: height * 0.005),
                                    Row(
                                      children: [
                                        Icon(Icons.person,
                                            color: const Color(0xff1A237E),
                                            size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Name : ${item.name}",
                                            style: GoogleFonts.nunito(
                                                fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.calendar_month,
                                            color: const Color(0xff1A237E),
                                            size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Date : ${item.date}",
                                            style: GoogleFonts.nunito(
                                                fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.phone_android_rounded,
                                            color: const Color(0xff1A237E),
                                            size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Mobile : ${item.mobile}",
                                            style: GoogleFonts.nunito(
                                                fontSize: width * 0.038)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on,
                                            color: const Color(0xff1A237E),
                                            size: width * 0.05),
                                        const SizedBox(width: 6),
                                        Text("Address : ${item.address}",
                                            style: GoogleFonts.nunito(
                                                fontSize: width * 0.038)),
                                      ],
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
                                                  SubscriberDetailScreen(
                                                      subscriber: item),
                                            ),
                                          );
                                        },
                                        child: Text("View Full Detail »",
                                            style: GoogleFonts.nunito(
                                                color: const Color(0xff1A237E),
                                                decoration:
                                                    TextDecoration.underline)),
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
      floatingActionButton: _selectedDate != null || _searchController.text.isNotEmpty
          ? FloatingActionButton(
              onPressed: () {
                _searchController.clear();
                _clearDateFilter();
              },
              backgroundColor: Color(0xff1A237E),
              child: Icon(Icons.clear_all, color: Colors.white),
              tooltip: 'Clear all filters',
            )
          : null,
    );
  }
}

// ---------------------- DETAIL SCREEN ----------------------
class SubscriberDetailScreen extends StatelessWidget {
  final Subscriber subscriber;
  const SubscriberDetailScreen({super.key, required this.subscriber});

  Widget buildDetailRow(IconData icon, String title, String value,
      double width, double height) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.007),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xff1A237E), size: width * 0.05),
          SizedBox(width: width * 0.02),
          SizedBox(
            width: width * 0.25,
            child: Text(title,
                style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w600,
                    fontSize: width * 0.038,
                    color: const Color(0xff1A237E))),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.nunito(
                    fontSize: width * 0.038, color: Colors.black87)),
          ),
        ],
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
            onPressed: () => Navigator.pop(context)),
        title: Text("Lead Report detail view",
            style: GoogleFonts.nunito(
                color: const Color(0xff1A237E), fontSize: width * 0.050)),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: width * 0.05, vertical: height * 0.015),
        child: Card(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: Colors.black54, width: 1)),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildDetailRow(Icons.person_pin_circle, "Lead ID",
                    subscriber.cusId.toString(), width, height),
                buildDetailRow(
                    Icons.person, "Name", subscriber.name, width, height),
                buildDetailRow(Icons.phone_android_rounded, "Mobile",
                    subscriber.mobile, width, height),
                buildDetailRow(Icons.location_on, "Address", subscriber.address,
                    width, height),
                buildDetailRow(Icons.calendar_month, "Date of Birth",
                    subscriber.dob, width, height),
                buildDetailRow(Icons.credit_card, "Aadhar", subscriber.aadhar,
                    width, height),
                buildDetailRow(
                    Icons.credit_card, "PAN", subscriber.pan, width, height),
                    buildDetailRow(
                    Icons.credit_card, "Category", subscriber.cate, width, height),
                    

                buildDetailRow(Icons.pin, "Pin", subscriber.pin, width, height),
                // buildDetailRow(Icons.location_city, "District",
                //     subscriber.district, width, height),
                buildDetailRow(Icons.location_city, "State", subscriber.state,
                    width, height),
              ],
            ),
          ),
        ),
      ),
    );
  }
}