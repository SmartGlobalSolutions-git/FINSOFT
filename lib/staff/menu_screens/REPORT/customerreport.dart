import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'package:microfinsoft_flutter/staff/loginscreen.dart'; // AuthService for saved login values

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
  });

  factory Subscriber.fromJson(Map<String, dynamic> json) {
    return Subscriber(
      cusId: (json['cus_id'] ?? 0) as int,
      date: (json['date'] ?? 'N/A').toString(),
      name: (json['name'] ?? '').toString(),
      mobile: (json['mobile'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      aadhar: (json['aadhar'] ?? '').toString(),
      pan: (json['pan'] ?? '').toString(),
      dob: (json['dob'] == '0000-00-00' || json['dob'] == null)
          ? 'N/A'
          : json['dob'].toString(),
      pin: (json['pin'] == null || json['pin'] == 0)
          ? 'N/A'
          : json['pin'].toString(),
      state: (json['state'] == null || json['state'] == 0)
          ? 'N/A'
          : json['state'].toString(),
      district: (json['district'] == null || json['district'] == 0)
          ? 'N/A'
          : json['district'].toString(),
    );
  }
}

// ---------------------- MAIN SCREEN ----------------------
class SubscriberReportScreen extends StatefulWidget {
  const SubscriberReportScreen({super.key});

  @override
  State<SubscriberReportScreen> createState() => _SubscriberReportScreenState();
}

class _SubscriberReportScreenState extends State<SubscriberReportScreen> {
  List<Subscriber> _allSubscribers = [];
  List<Subscriber> _filteredSubscribers = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  // API Config
  static const String apiUrl = 'https://microfinsoft.com/wapp/api/mobile/';
  static const String type = '148'; // Fixed for this report

  @override
  void initState() {
    super.initState();
    _fetchSubscriberReport();
    _searchController.addListener(_filterSubscribers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchSubscriberReport() async {
    setState(() {
      _isLoading = true;
      _allSubscribers = [];
      _filteredSubscribers = [];
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final Map<String, String> body = {
        'cid': cid,
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'uid': uid,
        'type': type,
      };

      final response = await http.post(Uri.parse(apiUrl), body: body);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

        if (jsonResponse['error'] == false) {
          List<dynamic> data = jsonResponse['data'];
          setState(() {
            _allSubscribers =
                data.map((item) => Subscriber.fromJson(item)).toList();
            _filteredSubscribers = _allSubscribers;
          });
        } else {
          _showErrorSnackbar('Error: ${jsonResponse['message']}');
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

  void _filterSubscribers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSubscribers = _allSubscribers.where((subscriber) {
        final isMatchByCusId = subscriber.cusId.toString().contains(query);
        final isMatchByName = subscriber.name.toLowerCase().contains(query);
        return isMatchByCusId || isMatchByName;
      }).toList();
    });
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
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
          "Customer Report",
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
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by CUS ID or Name",
                hintStyle: GoogleFonts.nunito(),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xff1A237E)),
              ),
            ),
            SizedBox(height: height * 0.02),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xff1A237E)))
                  : _filteredSubscribers.isEmpty
                      ? Center(
                          child: Text(
                            "No subscribers found",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                                fontSize: width * 0.045, color: Colors.grey[600]),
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
                                        Text("CUS ID: ${item.cusId}",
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
        title: Text("Subscriber Report detail view",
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
                buildDetailRow(Icons.person_pin_circle, "CUS ID",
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
                buildDetailRow(Icons.pin, "Pin", subscriber.pin, width, height),
                buildDetailRow(Icons.location_city, "District",
                    subscriber.district, width, height),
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
