import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

class LoanOverduePage extends StatefulWidget {
  const LoanOverduePage({super.key});

  @override
  State<LoanOverduePage> createState() => _LoanOverduePageState();
}

class _LoanOverduePageState extends State<LoanOverduePage> {
  bool _showReport = false;
  bool _isLoadingReport = false;
  List<Map<String, dynamic>> _reportData = [];
  int _totalRecords = 0;
  num _grandTotal = 0;
  String _asOnDate = "";
  final Color primaryColor = const Color(0xFF1A237E);
  final Color accentColor = const Color(0xFFF39C12);
  final Color fieldBgColor = const Color(0xFFF8F9FB);

  // Filter Controllers
  String _selectedAgent = "Loading...";
  String _selectedGroup = "ALL";
  String _selectedRoute = "KJP";

  // Date and Days Filters
  DateTime _selectedReportDate = DateTime.now();
  final TextEditingController _dateController = TextEditingController();
  String _selectedDaysFilter = ""; // Default to "ALL"

  // API Parameters
  String _cid = "";
  String _ln = "";
  String _lt = "";
  String _deviceId = "";
  String _uid = "";

  // Dropdown Data
  List<Map<String, dynamic>> _groupList = [];
  List<Map<String, dynamic>> _routeList = [];
  String? _selectedGroupId;
  String? _selectedRouteId;
  bool _isLoadingGroups = false;
  bool _isLoadingRoutes = false;

  @override
  void initState() {
    super.initState();
    _dateController.text = DateFormat('yyyy-MM-dd').format(_selectedReportDate);
    _loadUserData();
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
        _cid = prefs.getString('cid') ?? '';
        _ln = prefs.getString('ln') ?? '';
        _lt = prefs.getString('lt') ?? '';
        _deviceId = prefs.getString('deviceId') ?? prefs.getString('device_id') ?? '';
        _uid = prefs.getInt('uid')?.toString() ?? '';
      });

      final userDataStr = prefs.get('user_data');
      if (userDataStr != null) {
        dynamic userData = userDataStr;
        if (userData is String) userData = json.decode(userData);
        
        String name = "";
        if (userData is Map<String, dynamic>) {
          name = userData["name"]?.toString() ?? "";
        } else if (userData is List && userData.isNotEmpty) {
          name = userData.first["name"]?.toString() ?? "";
        }
        
        if (name.isNotEmpty) {
          setState(() {
            _selectedAgent = name;
          });
        }
      }

      // Fetch Dropdown Data
      _fetchGroups();
      _fetchRoutes();
      
    } catch (e) {
      debugPrint("Error loading user data: $e");
    }
  }

  Future<void> _fetchGroups() async {
    setState(() => _isLoadingGroups = true);
    try {
      final body = {
        'cid': _cid,
        'type': '186',
        'ln': _ln,
        'lt': _lt,
        'device_id': _deviceId,
        'uid': _uid,
      };
      debugPrint("Group request body: $body");
      final response = await http.post(
        Uri.parse('https://finsoft.ai.in/wapp/api/mobile/'),
        body: body,
      );
      
      if (response.statusCode == 200) {
        debugPrint("Group data: ${response.body}");
        final data = json.decode(response.body);
        if (data['error'] == false && data['groups'] != null) {
          setState(() {
            _groupList = List<Map<String, dynamic>>.from(data['groups']['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching groups: $e");
    } finally {
      setState(() => _isLoadingGroups = false);
    }
  }

  Future<void> _fetchRoutes() async {
    setState(() => _isLoadingRoutes = true);
    try {
      final response = await http.post(
        Uri.parse('https://finsoft.ai.in/wapp/api/mobile/'),
        body: {
          'cid': _cid,
          'type': '127',
          'ln': _ln,
          'lt': _lt,
          'device_id': _deviceId,
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true && data['data'] != null) {
          setState(() {
            _routeList = List<Map<String, dynamic>>.from(data['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching routes: $e");
    } finally {
      setState(() => _isLoadingRoutes = false);
    }
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoadingReport = true;
      _showReport = true;
      _reportData = [];
      _totalRecords = 0;
      _grandTotal = 0;
      _asOnDate = "";
    });

    try {
      final Map<String, String> body = {
        'cid': _cid,
        'type': '185',
        'ln': _lt, // Swapped: backend expects Latitude in ln
        'lt': _ln, // Swapped: backend expects Longitude in lt
        'device_id': _deviceId,
        'uid': _uid,
        'report_date': _dateController.text.trim(),
        'days_filter': _selectedDaysFilter,
      };
      if (_selectedGroupId != null && _selectedGroupId!.isNotEmpty) {
        body['grp'] = _selectedGroupId!;
      }
      if (_selectedRouteId != null && _selectedRouteId!.isNotEmpty) {
        body['route'] = _selectedRouteId!;
      }
      debugPrint("Report request body: $body");
      final response = await http.post(
        Uri.parse('https://finsoft.ai.in/wapp/api/mobile/'),
        body: body,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        // debugPrint("Loan overdue response: ${response.body}");
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['error'] == false) {
          setState(() {
            _reportData = List<Map<String, dynamic>>.from(data['data'] ?? []);
            _totalRecords = data['total_records'] ?? 0;
            _grandTotal = data['grand_total'] ?? 0;
            _asOnDate = data['as_on_date'] ?? '';
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['message'] ?? 'Failed to fetch report data')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server Error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      debugPrint("Error fetching report: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingReport = false;
        });
      }
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final Uri launchUri = Uri.parse('tel:$cleanPhone');
    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not launch $launchUri: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            if (_showReport) {
              setState(() => _showReport = false);
            } else {
              Navigator.pop(context);
            }
          },
          icon: Icon(Icons.arrow_back, color: primaryColor),
        ),
        title: Text(
          "Loan Overdue Report",
          style: GoogleFonts.poppins(
            color: primaryColor,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _showReport ? _buildReportView() : _buildFilterView(),
      bottomNavigationBar: _showReport ? null : _buildFilterSubmitButton(),
    );
  }

  // --- Filter View (Screenshot 1) ---
  Widget _buildFilterView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          
          const SizedBox(height: 20),
          _buildFieldLabel("Agent / Staff"),
          _buildDropdownField(_selectedAgent),
          const SizedBox(height: 20),
          _buildFieldLabel("Group"),
          _buildApiDropdown(
            value: _selectedGroupId,
            items: _groupList,
            hint: "Select Group",
            isLoading: _isLoadingGroups,
            onChanged: (val) {
              setState(() {
                _selectedGroupId = val;
                if (val != null) {
                  final selected = _groupList.firstWhere((e) => e['id'].toString() == val);
                  _selectedGroup = selected['name'];
                } else {
                  _selectedGroup = "ALL";
                }
              });
            },
            onClear: () {
              setState(() {
                _selectedGroupId = null;
                _selectedGroup = "ALL";
              });
            },
          ),
          const SizedBox(height: 20),
          _buildFieldLabel("Route"),
          _buildApiDropdown(
            value: _selectedRouteId,
            items: _routeList,
            hint: "Select Route",
            isLoading: _isLoadingRoutes,
            onChanged: (val) {
              setState(() {
                _selectedRouteId = val;
                if (val != null) {
                  final selected = _routeList.firstWhere((e) => e['id'].toString() == val);
                  _selectedRoute = selected['name'];
                } else {
                  _selectedRoute = "ALL";
                }
              });
            },
            onClear: () {
              setState(() {
                _selectedRouteId = null;
                _selectedRoute = "ALL";
              });
            },
          ),
          const SizedBox(height: 20),
          _buildFieldLabel("Report Date"),
          _buildDateField(_dateController.text, () => _selectReportDate(context)),
          const SizedBox(height: 20),
          _buildFieldLabel("Days Filter"),
          _buildApiDropdown(
            value: _selectedDaysFilter,
            items: const [
              {'id': '', 'name': 'ALL'},
              {'id': '30', 'name': '30 days'},
              {'id': '60', 'name': '60 days'},
              {'id': '90', 'name': '90 days'},
              {'id': '91', 'name': '90+ days'},
            ],
            hint: "Select Days",
            isLoading: false,
            onChanged: (val) {
              setState(() {
                _selectedDaysFilter = val ?? "";
              });
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _selectReportDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedReportDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _selectedReportDate) {
      setState(() {
        _selectedReportDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Widget _buildDateField(String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: fieldBgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              value.isNotEmpty ? value : "Select Date",
              style: GoogleFonts.poppins(
                fontSize: 15,
                color: primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            Icon(Icons.calendar_month, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }


  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildDropdownField(String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: fieldBgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        value,
        style: GoogleFonts.poppins(
          fontSize: 15,
          color: primaryColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildApiDropdown({
    required String? value,
    required List<Map<String, dynamic>> items,
    required String hint,
    required bool isLoading,
    required ValueChanged<String?> onChanged,
    VoidCallback? onClear,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: fieldBgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButtonFormField<String>(
                value: value,
                hint: Text(
                  isLoading ? "Loading..." : hint,
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey),
                ),
                items: items.map((item) {
                  return DropdownMenuItem<String>(
                    value: item['id'].toString(),
                    child: Text(
                      item['name'].toString(),
                      style: GoogleFonts.poppins(fontSize: 14, color: primaryColor),
                    ),
                  );
                }).toList(),
                onChanged: onChanged,
                icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade400),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                isExpanded: true,
              ),
            ),
          ),
          if (value != null && onClear != null)
            GestureDetector(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Icon(
                  Icons.close,
                  size: 20,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterSubmitButton() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: ElevatedButton(
        onPressed: _fetchReport,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          minimumSize: const Size(double.infinity, 56),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
        child: Text(
          "Submit",
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // --- Report View (Screenshot 2) ---
  Widget _buildReportView() {
    if (_isLoadingReport) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF1A237E),
        ),
      );
    }

    if (_reportData.isEmpty) {
      return Center(
        child: Text(
          "No records found",
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: Colors.grey,
          ),
        ),
      );
    }

    return Column(
      children: [
        _buildSummaryHeader(),
        Expanded(
          child: Container(
            color: Colors.grey.shade50,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _reportData.length,
              itemBuilder: (context, index) {
                return _buildReportCard(_reportData[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildSummaryItem("RECORDS", "$_totalRecords", accentColor),
          _buildVerticalDivider(),
          _buildSummaryItem("GRAND TOTAL", "₹$_grandTotal", accentColor),
          _buildVerticalDivider(),
          _buildSummaryItem("AS ON DATE", _asOnDate.isNotEmpty ? _asOnDate : "N/A", accentColor),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 30,
      width: 1,
      color: Colors.grey.shade200,
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildReportCard(Map<String, dynamic> data) {
    final String customerName = data['customer_name']?.toString() ?? "";
    final String initial = customerName.isNotEmpty ? customerName[0].toUpperCase() : "U";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Part
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.blue.shade50,
                  child: Text(
                    initial,
                    style: GoogleFonts.poppins(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              customerName,
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: primaryColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.calendar_month, size: 14, color: primaryColor),
                              const SizedBox(width: 4),
                              Text(
                                data['due_date']?.toString() ?? "",
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        data['address']?.toString() ?? "",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () {
                          final phone = data['mobile']?.toString() ?? "";
                          if (phone.isNotEmpty) {
                            _makePhoneCall(phone);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.call, size: 12, color: accentColor),
                              const SizedBox(width: 6),
                              Text(
                                data['mobile']?.toString() ?? "",
                                style: GoogleFonts.poppins(
                                  color: accentColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),

          // Chit/Group Info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: _buildInfoColumn("Loan No", data['loan_no']?.toString() ?? ""),
                ),
                Expanded(
                  child: _buildInfoColumn("Group", data['group']?.toString() ?? ""),
                ),
              ],
            ),
          ),

          // Balance Sub-Row
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBE6), // Light yellow gold
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricItem("Loan Amt", "₹${data['loan_amount'] ?? 0}"),
                _buildMetricItem("Overdue Amt", "₹${data['overdue_amount'] ?? 0}"),
              ],
            ),
          ),

          // Footer info
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Route: ${data['route'] ?? ''}",
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                ),
                Text(
                  "Agent: ${data['agent'] ?? ''}",
                  style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade400),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: primaryColor,
          ),
        ),
      ],
    );
  }
}
