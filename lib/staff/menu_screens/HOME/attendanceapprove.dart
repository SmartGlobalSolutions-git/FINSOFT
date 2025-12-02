import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceApprove extends StatefulWidget {
  const AttendanceApprove({super.key});

  @override
  State<AttendanceApprove> createState() => _AttendanceApproveState();
}

class _AttendanceApproveState extends State<AttendanceApprove> {
  List<Map<String, String>> approvalList = [];
  List<Map<String, String>> filteredList = [];
  List<String> statusList = [];

  TextEditingController searchController = TextEditingController();

  bool _isLoading = false;
  bool _prefsLoaded = false;

  // summary counts
  int totalAgents = 0;
  int approvedAgents = 0;
  int disapprovedAgents = 0;

  // Shared Prefs values
  String? _uid; // approver user
  String? _cid;
  String? _lt;
  String? _ln;
  String? _deviceId;

  static const String apiUrl = 'https://chitsoft.in/wapp/api/chit_api/';
  static const String typeFetch = '104';
  static const String typeUpdate = '104';

  @override
  void initState() {
    super.initState();
    _initPrefs();
  }

  // ----------------------------
  // Load Shared Prefs
  // ----------------------------
  Future<void> _initPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    _cid = _safeRead(prefs.get('cid'));
    _lt = _safeRead(prefs.get('lt'));
    _ln = _safeRead(prefs.get('ln'));
    _deviceId = _safeRead(prefs.get('device_id'));
    _uid = _safeRead(prefs.get('uid'));

    _prefsLoaded = true;

    if (mounted) setState(() {});
    _fetchAttendanceData();
  }

  String _safeRead(dynamic value) {
    if (value == null) return "";
    return value.toString();
  }

  // Convert value to safe string
  String safeString(dynamic value) {
    try {
      if (value == null) return "";
      if (value is String) return value;
      return value.toString();
    } catch (_) {
      return "";
    }
  }

  // ----------------------------
  // FETCH Attendance List
  // ----------------------------
  Future<void> _fetchAttendanceData() async {
    if (!_prefsLoaded) return;

    setState(() => _isLoading = true);

    final Map<String, String> body = {
      'type': typeFetch,
      'cid': _cid ?? "",
      'lt': _lt ?? "",
      'ln': _ln ?? "",
      'device_id': _deviceId ?? "",
      'uid': _uid ?? "", // approver user
    };

    try {
      final response = await http.post(Uri.parse(apiUrl), body: body);
      final jsonResponse = jsonDecode(response.body);

      if (jsonResponse["error"] == false) {
        // ------------------------------
        // READ SUMMARY COUNTS
        // ------------------------------
        totalAgents = jsonResponse["total_records"] ?? 0;
        approvedAgents = jsonResponse["approved_count"] ?? 0;
        disapprovedAgents = jsonResponse["disapproved_count"] ?? 0;

        // ------------------------------
        // READ LIST DATA
        // ------------------------------
        List<dynamic> data = jsonResponse["data"] ?? [];

        approvalList = data.map((item) {
          return {
            "uid": safeString(item["uid"]),
            "name": safeString(item["name"]),
            "mobile": safeString(item["mobile"]),
            "status": safeString(item["status"]),
            "is_approval": safeString(item["is_approval"]),
          };
        }).toList();

        filteredList = List.from(approvalList);

        statusList = filteredList
            .map((e) => (e['status'] ?? "pending").toLowerCase())
            .toList();
      }
    } catch (e) {
      print("❌ FETCH ERROR: $e");
    }

    setState(() => _isLoading = false);
  }

  // ----------------------------
  // UPDATE Approval Status
  // ----------------------------
  Future<void> _updateApprovalStatus(int index, String action) async {
    final item = filteredList[index];

    String newStatus = action == "approved" ? "approved" : "disapproved";
    String isApproval = action == "approved" ? "0" : "1";

    final Map<String, String> body = {
      'type': typeUpdate,
      'cid': _cid ?? "",
      'lt': _lt ?? "",
      'ln': _ln ?? "",
      'device_id': _deviceId ?? "",
      'uid': item['uid'] ?? "", // employee uid
      'status': newStatus,
      'is_approval': isApproval,
    };

    try {
      final response = await http.post(Uri.parse(apiUrl), body: body);
      final jsonResp = jsonDecode(response.body);

      if (jsonResp["error"] == false) {
        setState(() {
          statusList[index] = newStatus;
        });

        // REFRESH latest record summary + list
        Future.delayed(const Duration(milliseconds: 500), () {
          _fetchAttendanceData();
        });
      }
    } catch (e) {
      print("❌ UPDATE ERROR: $e");
    }
  }

  // ----------------------------
  // SEARCH
  // ----------------------------
  void _filterSearch(String query) {
    query = query.toLowerCase();

    filteredList = approvalList.where((item) {
      return item['name']!.toLowerCase().contains(query) ||
          item['mobile']!.toLowerCase().contains(query);
    }).toList();

    statusList = filteredList
        .map((e) => (e['status'] ?? 'pending').toLowerCase())
        .toList();

    setState(() {});
  }

  // ----------------------------
  // UI
  // ----------------------------
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text("Attendance Approve",
              style: TextStyle(color: Color(0xff1A237E))),
          iconTheme: const IconThemeData(color: Color(0xff1A237E)),
          backgroundColor: Colors.white,
          elevation: 1,
          actions: [
            IconButton(
                onPressed: _fetchAttendanceData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A237E)))
          ],
        ),

        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const SizedBox(height: 10),

                  // -----------------------------------
                  // SUMMARY TOP CARDS
                  // -----------------------------------
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _summaryBox("TOTAL", totalAgents, Colors.indigo),
                      _summaryBox("APPROVED", approvedAgents, Colors.green),
                      _summaryBox("DENIED", disapprovedAgents, Colors.red),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Search box
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: searchController,
                      onChanged: _filterSearch,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: "Search Name / Mobile",
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // --------------------------
                  // LIST
                  // --------------------------
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) {
                        final item = filteredList[index];
                        final status = statusList[index];

                        return Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: status == "approved"
                                ? Colors.green.withOpacity(.1)
                                : status == "disapproved"
                                    ? Colors.red.withOpacity(.1)
                                    : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Row(
                            children: [
                              // Name + mobile
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item["name"] ?? "",
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                    Text(item["mobile"] ?? "",
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        )),
                                  ],
                                ),
                              ),

                              // Status buttons
                              Row(
                                children: [
                                  status == "approved"
                                      ? const Icon(Icons.check_circle,
                                          color: Colors.green, size: 28)
                                      : _actionButton("Approve",
                                          Colors.indigo, () {
                                          _updateApprovalStatus(
                                              index, "approved");
                                        }),

                                  const SizedBox(width: 10),

                                  status == "disapproved"
                                      ? const Icon(Icons.cancel,
                                          color: Colors.red, size: 28)
                                      : _actionButton("Deny", Colors.red, () {
                                          _updateApprovalStatus(
                                              index, "disapproved");
                                        }),
                                ],
                              )
                            ],
                          ),
                        );
                      },
                    ),
                  )
                ],
              ),
      ),
    );
  }

  // ----------------------------
  // Summary Top Box
  // ----------------------------
  Widget _summaryBox(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      width: 110,
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color),
      ),
      child: Column(
        children: [
          Text(count.toString(),
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                fontSize: 14,
                color: color.withOpacity(0.8),
                fontWeight: FontWeight.w600,
              )),
        ],
      ),
    );
  }

  // ----------------------------
  // Action Button
  // ----------------------------
  Widget _actionButton(String label, Color color, Function onTap) {
    return GestureDetector(
      onTap: () => onTap(),
      child: Container(
        width: 70,
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}
