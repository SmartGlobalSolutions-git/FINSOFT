import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

class GroupOutstandingPage extends StatefulWidget {
  const GroupOutstandingPage({super.key});

  @override
  State<GroupOutstandingPage> createState() => _GroupOutstandingPageState();
}

class _GroupOutstandingPageState extends State<GroupOutstandingPage> {
  bool _showReport = false;
  bool _isLoadingReport = false;
  List<Map<String, dynamic>> _reportData = [];
  int _totalGroups = 0;
  int _totalMembers = 0;
  num _grandTotalBalance = 0;
  String _asOnDate = "";
  String _dateRange = "";

  final Color primaryColor = const Color(0xFF1A237E);
  final Color accentColor = const Color(0xFFF39C12);
  final Color fieldBgColor = const Color(0xFFF8F9FB);

  // Filter Controllers
  String _selectedAgentName = "Loading...";
  String _selectedGroup = "ALL";

  // Date Filters
  DateTime _dateFrom = DateTime.now().subtract(const Duration(days: 7));
  DateTime _dateTo = DateTime.now();
  final TextEditingController _dateFromController = TextEditingController();
  final TextEditingController _dateToController = TextEditingController();

  // API Parameters
  String _cid = "";
  String _ln = "";
  String _lt = "";
  String _deviceId = "";
  String _uid = "";

  // Dropdown Data
  List<Map<String, dynamic>> _groupList = [];
  String? _selectedGroupId;
  bool _isLoadingGroups = false;

  @override
  void initState() {
    super.initState();
    _dateFromController.text = DateFormat('yyyy-MM-dd').format(_dateFrom);
    _dateToController.text = DateFormat('yyyy-MM-dd').format(_dateTo);
    _loadUserData();
  }

  @override
  void dispose() {
    _dateFromController.dispose();
    _dateToController.dispose();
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
            _selectedAgentName = name;
          });
        }
      }

      // Fetch Groups for Filter
      _fetchGroups();
      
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
      final response = await http.post(
        Uri.parse('https://finsoft.ai.in/wapp/api/mobile/'),
        body: body,
      );
      
      if (response.statusCode == 200) {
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

  Future<void> _fetchReport() async {
    setState(() {
      _isLoadingReport = true;
      _showReport = true;
      _reportData = [];
      _totalGroups = 0;
      _totalMembers = 0;
      _grandTotalBalance = 0;
      _asOnDate = "";
      _dateRange = "";
    });

    try {
      final Map<String, String> body = {
        'cid': _cid,
        'type': '189',
        'ln': _lt, // Swapped: backend expects Latitude in ln
        'lt': _ln, // Swapped: backend expects Longitude in lt
        'device_id': _deviceId,
        'uid': _uid,
        'date_from': _dateFromController.text.trim(),
        'date_to': _dateToController.text.trim(),
      };
      if (_selectedGroupId != null && _selectedGroupId!.isNotEmpty) {
        body['group_filter'] = _selectedGroupId!;
      }
      debugPrint("Report 189 request body: $body");
      final response = await http.post(
        Uri.parse('https://finsoft.ai.in/wapp/api/mobile/'),
        body: body,
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
       debugPrint("Report 189 response body: ${response.body}");
        final Map<String, dynamic> data = json.decode(response.body);
        if (data['error'] == false) {
          setState(() {
            _reportData = List<Map<String, dynamic>>.from(data['data'] ?? []);
            _totalGroups = data['total_groups'] ?? 0;
            _totalMembers = data['grand_total_members'] ?? 0;
            _grandTotalBalance = data['grand_total_balance'] ?? 0;
            _asOnDate = data['as_on_date'] ?? '';
            _dateRange = data['date_range'] ?? '';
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
      debugPrint("Error fetching report 189: $e");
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

  Future<void> _selectDateFrom(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dateFrom,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _dateFrom) {
      setState(() {
        _dateFrom = picked;
        _dateFromController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _selectDateTo(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dateTo,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != _dateTo) {
      setState(() {
        _dateTo = picked;
        _dateToController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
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
          "Group Outstanding Report",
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

  Widget _buildFilterView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          _buildFieldLabel("Agent / Staff"),
          _buildDropdownField(_selectedAgentName),
          const SizedBox(height: 20),
          _buildFieldLabel("Group Filter"),
          _buildApiDropdown(
            value: _selectedGroupId,
            items: _groupList,
            hint: "Select Group (ALL)",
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
          _buildFieldLabel("Date From"),
          _buildDateField(_dateFromController.text, () => _selectDateFrom(context)),
          const SizedBox(height: 20),
          _buildFieldLabel("Date To"),
          _buildDateField(_dateToController.text, () => _selectDateTo(context)),
          const SizedBox(height: 20),
        ],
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
                return _buildGroupCard(_reportData[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildSummaryItem("GROUPS", "$_totalGroups", accentColor),
            _buildVerticalDivider(),
            _buildSummaryItem("MEMBERS", "$_totalMembers", accentColor),
            _buildVerticalDivider(),
            _buildSummaryItem("GRAND TOTAL BAL", "₹$_grandTotalBalance", accentColor),
            _buildVerticalDivider(),
            _buildSummaryItem("DATE RANGE", _dateRange.isNotEmpty ? _dateRange : "N/A", accentColor),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 30,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.grey.shade200,
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade600,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> groupData) {
    final String groupName = groupData['group']?.toString() ?? "N/A";
    final int memberCount = groupData['member_count'] ?? 0;
    final num totalBalance = groupData['total_balance'] ?? 0;
    final String agent = groupData['agent']?.toString() ?? "N/A";
    final List<dynamic> items = groupData['items'] ?? [];

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GroupMembersPage(
              groupName: groupName,
              agentName: agent,
              totalBalance: totalBalance,
              members: items,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.group, color: primaryColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    groupName,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Agent: $agent",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "$memberCount members",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        "₹$totalBalance",
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }
}

class GroupMembersPage extends StatelessWidget {
  final String groupName;
  final String agentName;
  final num totalBalance;
  final List<dynamic> members;

  const GroupMembersPage({
    super.key,
    required this.groupName,
    required this.agentName,
    required this.totalBalance,
    required this.members,
  });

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
    const primaryColor = Color(0xFF1A237E);
    const accentColor = Color(0xFFE65100);
    const fieldBgColor = Color(0xFFF5F5F5);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          groupName,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Agent: $agentName",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    Text(
                      "₹$totalBalance",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  "Total members: ${members.length}",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(
            child: Container(
              color: Colors.grey.shade50,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  final member = members[index] as Map<String, dynamic>;
                  return _buildMemberCard(context, member, fieldBgColor, primaryColor, accentColor);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberCard(BuildContext context, Map<String, dynamic> memberData, Color fieldBgColor, Color primaryColor, Color accentColor) {
    final String name = memberData['name']?.toString() ?? "";
    final String mobile = memberData['mobile']?.toString() ?? "";
    final String address = memberData['address']?.toString() ?? "";
    final String date = memberData['date']?.toString() ?? "";
    final num principal = memberData['principal'] ?? 0;
    final num collection = memberData['collection'] ?? 0;
    final num balance = memberData['balance'] ?? 0;
    final int loanId = memberData['loan_id'] ?? 0;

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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
              ),
              if (mobile.isNotEmpty)
                GestureDetector(
                  onTap: () => _makePhoneCall(mobile),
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
                        const SizedBox(width: 4),
                        Text(
                          mobile,
                          style: GoogleFonts.poppins(
                            color: accentColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Loan ID: $loanId",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              ),
              Text(
                "Date: $date",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on, size: 12, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    address,
                    style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: fieldBgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMetricColumn("Principal", "₹$principal", primaryColor),
                _buildMetricColumn("Collection", "₹$collection", primaryColor),
                _buildMetricColumn("Balance", "₹$balance", primaryColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn(String label, String value, Color primaryColor) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: primaryColor,
          ),
        ),
      ],
    );
  }
}
