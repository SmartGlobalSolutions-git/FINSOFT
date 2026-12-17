import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:microfinsoft_flutter/staff/menu_screens/HOME/attendance.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/chitrecepitscreen1.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/loanrecepitscreen1.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:microfinsoft_flutter/main.dart';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:microfinsoft_flutter/staff/drawer_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class CompanyModel {
  final String cid;
  final String uid;
  final String ledId;
  final String defAcc;
  final String companyName;

  CompanyModel({
    required this.cid,
    required this.uid,
    required this.ledId,
    required this.defAcc,
    required this.companyName,
  });

  factory CompanyModel.fromJson(Map<String, dynamic> json) {
    return CompanyModel(
      cid: json['cid'].toString(),
      uid: json['uid'].toString(),
      ledId: json['led_id'].toString(),
      defAcc: json['def_acc'].toString(),
      companyName: json['company_name'].toString(),
    );
  }
}

class Dashboard extends StatefulWidget {
  final String token;
  final String name;
  final String uid;
  final dynamic userData;
  final String mobile;
  final String cid;

  const Dashboard({
    super.key,
    required this.token,
    required this.name,
    required this.uid,
    required this.userData,
    required this.mobile,
    required this.cid,
  });

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  // -------------------------
  // Styling / storage / state
  // -------------------------
  final Color primaryColor = const Color(0xff1A237E);
  final storage = const FlutterSecureStorage();

  late String userName;
  late String userId;
  late String userToken;
  late String userMobile;
  late String userCid;

  String deviceId = '';
  String lt = '12345';
  String ln = '12345';
  String ledId = '';

  bool _isChecking = false;
  bool _dialogShown = false;
  bool _attendanceApprovalRequired = false;
  bool _showApprovalPopup = false;
  bool _redirectingToAttendance = false;
  String uid = "";

  // Track if we're already showing waiting for approval popup
  bool _showingWaitingForApproval = false;

  // Track if we're already showing attendance approval popup
  bool _showingAttendanceApproval = false;

  // State variables for overall dashboard data
  int _chitReceiptCount = 0;
  int _chitTotalAmount = 0;
  int _loanReceiptCount = 0;
  int _loanTotalAmount = 0;
  int _enrollmentCount = 0;
  int _enrollmentTotalAmount = 0;
  int _totalReceiptCount = 0;
  int _totalReceiptAmount = 0;

  bool _isLoadingDashboardData = false;
  String _dashboardError = '';

  // Business Report Data
  List<dynamic> _businessReportData = [];
  bool _isLoadingBusinessReport = false;
  String _businessReportError = '';

  // Branch Report Data
  List<dynamic> _branchReportData = [];
  bool _isLoadingBranchReport = false;
  String _branchReportError = '';

  // UI overlay state
  bool showProfileMenu = false;

  // -------------------------
  // COMPANY SWITCH STATE
  // -------------------------
  bool _isLoadingCompanies = false;
  bool _isSwitchingCompany = false;
  List<CompanyModel> _companies = [];
  String activeCompanyName = "";
  CompanyModel? _selectedCompany;

  // State variable to control Business Report button visibility
  bool _showBusinessReportButton = true;

  // Role-based visibility
  bool _showBusinessReports = false;
  bool _showCollectionReports = false;
  int _userRoleId = 0;

  // Timer for periodic token checks (30 seconds)
  Timer? _tokenCheckTimer;

  @override
  void initState() {
    super.initState();

    userName = widget.name;
    userId = widget.uid;
    userToken = widget.token;
    userMobile = widget.mobile;
    userCid = widget.cid;

    _loadUID();
    _saveUserData();
    _getLocation();

    _getDeviceId().then((_) async {
      await _restoreLastCompany();
      await _checkUserRole();
      await _fetchCompanies();
      _loadDashboardData();
      _loadBusinessReportData();
      _loadBranchReportData();

      _checkPendingApproval();

      // Start token monitoring immediately
      _startTokenMonitor();

      // Perform version check update
      _checkVersionUpdate();
    });
  }

  @override
  void dispose() {
    _tokenCheckTimer?.cancel();
    _isChecking = false;
    super.dispose();
  }

  Future<void> _checkUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      debugPrint("🔍 STARTING ROLE CHECK...");

      final roleIdFromPrefs = prefs.getInt('role') ?? 0;
      if (roleIdFromPrefs > 0) {
        _userRoleId = roleIdFromPrefs;
        debugPrint("✅ Role from SharedPreferences: $_userRoleId");
      } else {
        if (widget.userData != null) {
          if (widget.userData['user'] != null &&
              widget.userData['user'] is Map) {
            final roleFromUserObj = widget.userData['user']['role'];
            if (roleFromUserObj != null) {
              _userRoleId = int.tryParse(roleFromUserObj.toString()) ?? 0;
              debugPrint("✅ Role from widget.userData['user']: $_userRoleId");
            }
          }

          if (_userRoleId == 0) {
            final roleDirect = widget.userData['role'];
            if (roleDirect != null) {
              _userRoleId = int.tryParse(roleDirect.toString()) ?? 0;
              debugPrint("✅ Role from widget.userData direct: $_userRoleId");
            }
          }

          if (_userRoleId == 0) {
            final roleIdField = widget.userData['role_id'];
            if (roleIdField != null) {
              _userRoleId = int.tryParse(roleIdField.toString()) ?? 0;
              debugPrint(
                "✅ Role from widget.userData['role_id']: $_userRoleId",
              );
            }
          }
        }
      }

      if (_userRoleId > 0 && roleIdFromPrefs == 0) {
        await prefs.setInt('role', _userRoleId);
        debugPrint("💾 Role stored in SharedPreferences: $_userRoleId");
      }

      if (_userRoleId == 0) {
        _userRoleId = 0;
        debugPrint("⚠️ No role found, defaulting to: $_userRoleId");
      }

      debugPrint(
        "🔍 COMPLETE USER DATA STRUCTURE KEYS: ${widget.userData?.keys.toList() ?? 'null'}",
      );
      if (widget.userData?['user'] != null && widget.userData?['user'] is Map) {
        debugPrint(
          "🔍 USER OBJECT KEYS: ${(widget.userData?['user'] as Map).keys.toList()}",
        );
      }

      setState(() {
        if (_userRoleId == 1) {
          _showBusinessReports = true;
          _showCollectionReports = false;
        } else if (_userRoleId == 2) {
          _showBusinessReports = false;
          _showCollectionReports = false;
        } else {
          _showBusinessReports = false;
          _showCollectionReports = true;
        }
      });

      debugPrint("🎯 FINAL - User Role ID: $_userRoleId");
      debugPrint(
        "📊 Report Visibility - Business: $_showBusinessReports, Collection: $_showCollectionReports",
      );
    } catch (e) {
      debugPrint("❌ Error checking user role: $e");
      setState(() {
        _showBusinessReports = false;
        _showCollectionReports = false;
        _userRoleId = 0;
      });
    }
  }

  void _checkPendingApproval() async {
    final prefs = await SharedPreferences.getInstance();
    final hasPendingApproval = prefs.getBool('has_pending_approval') ?? false;

    if (hasPendingApproval && mounted) {
      setState(() {
        _showApprovalPopup = true;
      });
      _showWaitingForApprovalPopup();
    }
  }

  // -------------------------
  // Helper UI methods
  // -------------------------
  void _showBottomSheetSafe(Widget child) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => child,
    );
  }

  void _safeSetShowProfileMenu(bool value) {
    if (!mounted) return;
    setState(() => showProfileMenu = value);
  }

  // -------------------------
  // AUTH / STORAGE / DEVICE
  // -------------------------
  Future<void> _loadUID() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      dynamic savedUid = prefs.get("uid");
      if (savedUid is int) {
        uid = savedUid.toString();
      } else if (savedUid is String) {
        uid = savedUid;
      } else {
        uid = widget.uid;
      }

      dynamic savedLed = prefs.get("led_id");
      if (savedLed is int) {
        ledId = savedLed.toString();
      } else if (savedLed is String) {
        ledId = savedLed;
      } else {
        ledId = "";
      }

      debugPrint("✅ Loaded LED ID: $ledId");
    } catch (e) {
      uid = widget.uid;
      ledId = "";
      debugPrint("❌ Error loading uid/led_id: $e");
    }
  }

  Future<void> _restoreLastCompany() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCidRaw = prefs.get("cid");
    final savedUidRaw = prefs.get("uid");
    final savedCompanyRaw = prefs.get("company_name");

    if (savedCidRaw != null) {
      userCid = savedCidRaw.toString();
    }

    if (savedUidRaw != null) {
      uid = savedUidRaw.toString();
    }

    if (savedCompanyRaw != null) {
      activeCompanyName = savedCompanyRaw.toString();
    }
  }

  Future<void> _saveUserData() async {
    try {
      await storage.write(
        key: "user_data",
        value: jsonEncode({
          "name": userName,
          "cid": userCid,
          "token": userToken,
          "mobile": userMobile,
          "uid": userId,
          "lt": lt,
          "ln": ln,
        }),
      );
    } catch (e) {
      debugPrint("Error saving user data: $e");
    }
  }

  Future<void> _getDeviceId() async {
    try {
      final android = await DeviceInfoPlugin().androidInfo;
      deviceId = android.id ?? "12345";
    } catch (e) {
      deviceId = "12345";
      debugPrint("Error getting device ID: $e");
    }
  }

  Future<void> _getLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        debugPrint("Location service not enabled");
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        debugPrint("Location permission denied forever");
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );

      if (!mounted) return;
      setState(() {
        lt = pos.latitude.toString();
        ln = pos.longitude.toString();
      });
    } catch (e) {
      debugPrint("Error getting location: $e");
    }
  }

  Future<void> _fetchCompanies() async {
    if (_isLoadingCompanies) return;

    setState(() => _isLoadingCompanies = true);

    try {
      final body = {
        "type": "145",
        "uid": uid.isNotEmpty ? uid : userId,
        "cid": userCid,
        "device_id": deviceId,
        "lt": lt,
        "ln": ln,
      };

      debugPrint("🔄 COMPANY SWITCH API 112 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://finsoft.ai.in/wapp/api/mobile/"),
        body: body,
      );

      final data = jsonDecode(response.body);
      debugPrint("🔄 COMPANY SWITCH RESPONSE ===> $data");

      if (data["error"] == false && data["company_map"] != null) {
        final List list = data["company_map"];
        _companies = list.map((e) => CompanyModel.fromJson(e)).toList();

        if (_companies.isNotEmpty) {
          _selectedCompany = _companies.firstWhere(
            (c) => c.cid == userCid,
            orElse: () => _companies.first,
          );

          activeCompanyName = _selectedCompany!.companyName;
        } else {
          activeCompanyName;
        }
      } else {
        activeCompanyName;
        _companies = [];
      }
    } catch (e) {
      debugPrint("Company API Error: $e");
      activeCompanyName;
      _companies = [];
    } finally {
      setState(() => _isLoadingCompanies = false);
    }
  }

  Future<void> _confirmSwitch(CompanyModel company) async {
    if (_isSwitchingCompany) return;

    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Switch Company"),
        content: Text("Switch to ${company.companyName}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Switch"),
          ),
        ],
      ),
    );

    if (yes == true) _switchCompany(company);
  }

  Future<void> _switchCompany(CompanyModel company) async {
    try {
      setState(() => _isSwitchingCompany = true);

      final switchResponse = await _callCompanySwitchAPI(company.cid);

      if (switchResponse['success'] == true) {
        await _updateSharedPreferences(switchResponse, company);

        setState(() {
          userCid = company.cid;
          uid = switchResponse['userData']['uid']?.toString() ?? company.uid;
          ledId =
              switchResponse['userData']['led_id']?.toString() ?? company.ledId;
          activeCompanyName = company.companyName;
          _selectedCompany = company;
          showProfileMenu = false;
        });

        await _loadDashboardData();
        await _loadBusinessReportData();
        await _loadBranchReportData();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Switched to ${company.companyName}")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Failed to switch company: ${switchResponse['message']}",
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("Company switch error: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error switching company: $e")));
    } finally {
      setState(() => _isSwitchingCompany = false);
    }
  }

  Future<Map<String, dynamic>> _callCompanySwitchAPI(String newCid) async {
    try {
      final body = {
        "type": "145",
        "cid": newCid,
        "lt": lt,
        "ln": ln,
        "device_id": deviceId,
        "uid": uid.isNotEmpty ? uid : userId,
      };

      debugPrint("🔄 COMPANY SWITCH API 112 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://finsoft.ai.in/wapp/api/mobile/"),
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint("🔄 COMPANY SWITCH RESPONSE ===> $data");

      if (data["error"] == false) {
        final companyMap = data["company_map"] as List?;
        if (companyMap != null && companyMap.isNotEmpty) {
          final targetCompany = companyMap.firstWhere(
            (company) => company["cid"]?.toString() == newCid,
            orElse: () => companyMap.first,
          );

          final comData = targetCompany["com_data"] ?? {};
          final userData = targetCompany["user"] ?? {};

          return {
            "success": true,
            "comData": comData,
            "userData": userData,
            "message": "Company switched successfully",
          };
        } else {
          return {
            "success": false,
            "message": "No company data found in response",
          };
        }
      } else {
        return {
          "success": false,
          "message": data["error_msg"] ?? "Failed to switch company",
        };
      }
    } catch (e) {
      debugPrint("❌ Company switch API error: $e");
      return {"success": false, "message": e.toString()};
    }
  }

  Future<void> _updateSharedPreferences(
    Map<String, dynamic> switchResponse,
    CompanyModel company,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final comData = switchResponse['comData'] as Map<String, dynamic>;
    final userData = switchResponse['userData'] as Map<String, dynamic>;

    await prefs.setString("cid", company.cid);
    await prefs.setString("uid", userData['uid']?.toString() ?? company.uid);
    await prefs.setString(
      "led_id",
      userData['led_id']?.toString() ?? company.ledId,
    );
    await prefs.setString(
      "def_acc",
      userData['def_acc']?.toString() ?? company.defAcc,
    );
    await prefs.setString("company_name", company.companyName);

    await prefs.setString("com_data", jsonEncode(comData));
    await prefs.setString(
      "company_name",
      comData['name']?.toString() ?? company.companyName,
    );
    await prefs.setString(
      "company_address",
      comData['address']?.toString() ?? '',
    );
    await prefs.setString("company_phone", comData['phone']?.toString() ?? '');
    await prefs.setString("company_logo", comData['logo']?.toString() ?? '');
    await prefs.setString("company_gstin", comData['gstin']?.toString() ?? '');

    final updatedUserData = {
      "token": userToken,
      "username": userName,
      "device_id": deviceId,
      "lt": lt,
      "ln": ln,
      "role": userData['role']?.toString() ?? 'user',
      "com_data": comData,
      ...userData,
    };

    await prefs.setString('user_data', jsonEncode(updatedUserData));
    await prefs.setString('saved_username', userName);
    await prefs.setString('token', userToken);
    await prefs.setString('deviceId', deviceId);
    await prefs.setString('cid', company.cid);
    await prefs.setString('lt', lt);
    await prefs.setString('ln', ln);
    await prefs.setString('role', userData['role']?.toString() ?? 'user');
    await prefs.setInt(
      'uid',
      int.tryParse(userData['uid']?.toString() ?? '0') ?? 0,
    );
    await prefs.setString(
      'led_id',
      userData['led_id']?.toString() ?? company.ledId,
    );

    debugPrint(
      "✅ SharedPreferences updated for company: ${company.companyName}",
    );
  }

  // -------------------------
  // DASHBOARD OVERALL DATA
  // -------------------------
  Future<void> _loadDashboardData() async {
    if (_isLoadingDashboardData) return;

    if (mounted) {
      setState(() {
        _isLoadingDashboardData = true;
        _dashboardError = '';
      });
    }

    try {
      final url = Uri.parse("https://finsoft.ai.in/wapp/api/mobile/");

      final now = DateTime.now();
      final todayDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final String effectiveUid = uid.isNotEmpty ? uid : widget.uid;
      final String effectiveDeviceId = deviceId.isNotEmpty ? deviceId : "12345";

      final body = {
        "type": "139",
        "lt": lt,
        "ln": ln,
        "device_id": effectiveDeviceId,
        "cid": userCid,
        "uid": effectiveUid,
        "date": todayDate,
      };

      debugPrint("DASHBOARD OVERALL API CALL ===> $body");

      final response = await http
          .post(
            url,
            body: body,
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint("DASHBOARD OVERALL RESPONSE ===> $data");

        await _handleDashboardResponse(data);
      } else {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error loading dashboard data: $e");
      if (mounted) {
        setState(() {
          _dashboardError = e.toString();
          _setDefaultValues();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingDashboardData = false;
        });
      }
    }
  }

  // -------------------------
  // BUSINESS REPORT DATA (type:115)
  // -------------------------
  Future<void> _loadBusinessReportData() async {
    if (_isLoadingBusinessReport) return;

    if (mounted) {
      setState(() {
        _isLoadingBusinessReport = true;
        _businessReportError = '';
      });
    }

    try {
      final body = {
        "type": "115",
        "cid": userCid,
        "lt": lt,
        "ln": ln,
        "device_id": deviceId,
        "led_id": ledId,
      };

      debugPrint("📊 BUSINESS REPORT API 115 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint(
        "📊 BUSINESS REPORT RESPONSE ===> ${data['data']?.length ?? 0} agents",
      );

      if (mounted) {
        setState(() {
          _isLoadingBusinessReport = false;
        });
      }

      if (data["error"] == false) {
        setState(() {
          _businessReportData = data["data"] ?? [];
        });
      } else {
        setState(() {
          _businessReportError =
              data["message"] ?? "Failed to fetch business report";
          _businessReportData = [];
        });
      }
    } catch (e) {
      debugPrint("❌ Business Report API error: $e");
      if (mounted) {
        setState(() {
          _isLoadingBusinessReport = false;
          _businessReportError = e.toString();
          _businessReportData = [];
        });
      }
    }
  }

  // -------------------------
  // BRANCH REPORT DATA (type:111)
  // -------------------------
  Future<void> _loadBranchReportData() async {
    if (_isLoadingBranchReport) return;

    if (mounted) {
      setState(() {
        _isLoadingBranchReport = true;
        _branchReportError = '';
      });
    }

    try {
      final body = {
        "type": "111",
        "cid": userCid,
        "lt": lt,
        "ln": ln,
        "device_id": deviceId,
      };

      debugPrint("🏢 BRANCH REPORT API 111 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint("🏢 BRANCH REPORT RESPONSE ===> $data");

      if (mounted) {
        setState(() {
          _isLoadingBranchReport = false;
        });
      }

      if (data["success"] == true || data["error"] == false) {
        final branchData = data["data"] ?? [];
        debugPrint(
          "✅ Branch report data loaded: ${branchData.length} branches",
        );

        setState(() {
          _branchReportData = branchData;
        });
      } else {
        setState(() {
          _branchReportError =
              data["message"] ?? "Failed to fetch branch report";
          _branchReportData = [];
        });
      }
    } catch (e) {
      debugPrint("❌ Branch Report API error: $e");
      if (mounted) {
        setState(() {
          _isLoadingBranchReport = false;
          _branchReportError = e.toString();
          _branchReportData = [];
        });
      }
    }
  }

  Future<void> _handleDashboardResponse(Map<String, dynamic> data) async {
    try {
      if (data["status"] == true) {
        final chitReceipt = data["chit_receipt"] ?? {};
        final loanReceipt = data["loan_receipt"] ?? {};
        final enrollData = data["newloan_enroll"] ?? {};
        final totalReceipt = data["total_receipt"] ?? {};

        if (mounted) {
          setState(() {
            _chitReceiptCount = _safeParseInt(chitReceipt["total_member"]);
            _chitTotalAmount = _safeParseInt(chitReceipt["total_amount"]);
            _loanReceiptCount = _safeParseInt(loanReceipt["total_member"]);
            _loanTotalAmount = _safeParseInt(loanReceipt["total_amount"]);
            _enrollmentCount = _safeParseInt(enrollData["total_member"]);
            _enrollmentTotalAmount = _safeParseInt(enrollData["total_amount"]);
            _totalReceiptCount = _safeParseInt(totalReceipt["total_member"]);
            _totalReceiptAmount = _safeParseInt(totalReceipt["total_amount"]);
          });
        }

        debugPrint("Dashboard data loaded successfully");
      } else {
        final chitReceipt = data["chit_receipt"] ?? {};
        final loanReceipt = data["loan_receipt"] ?? {};
        final enrollData = data["enroll_data"] ?? {};
        final totalReceipt = data["total_receipt"] ?? {};

        if (mounted) {
          setState(() {
            _chitReceiptCount = _safeParseInt(chitReceipt["total_member"]);
            _chitTotalAmount = _safeParseInt(chitReceipt["total_amount"]);
            _loanReceiptCount = _safeParseInt(loanReceipt["total_member"]);
            _loanTotalAmount = _safeParseInt(loanReceipt["total_amount"]);
            _enrollmentCount = _safeParseInt(enrollData["total_member"]);
            _enrollmentTotalAmount = _safeParseInt(enrollData["total_amount"]);
            _totalReceiptCount = _safeParseInt(totalReceipt["total_member"]);
            _totalReceiptAmount = _safeParseInt(totalReceipt["total_amount"]);
          });
        }

        final errorMsg =
            data["error_msg"] ?? data["message"] ?? "Unknown error";
        debugPrint(
          "Dashboard API status false, but using data anyway: $errorMsg",
        );
      }
    } catch (e) {
      debugPrint("Error handling dashboard response: $e");
      if (mounted) {
        setState(() {
          _dashboardError = "Data parsing error: $e";
          _setDefaultValues();
        });
      }
    }
  }

  int _safeParseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    if (value is double) return value.toInt();
    return 0;
  }

  void _setDefaultValues() {
    if (mounted) {
      setState(() {
        _chitReceiptCount = 0;
        _chitTotalAmount = 0;
        _loanReceiptCount = 0;
        _loanTotalAmount = 0;
        _enrollmentCount = 0;
        _enrollmentTotalAmount = 0;
        _totalReceiptCount = 0;
        _totalReceiptAmount = 0;
      });
    }
  }

  void _refreshDashboard() {
    if (mounted) {
      setState(() {
        _showBusinessReportButton = true;
      });
    }
    _loadDashboardData();
    _loadBusinessReportData();
    _loadBranchReportData();
    _checkVersionUpdate();
  }

  Future<void> _checkVersionUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersionCode = packageInfo.buildNumber.isEmpty 
          ? packageInfo.version 
          : packageInfo.buildNumber;

      final url = Uri.parse("https://finsoft.ai.in/wapp/api/mobile/");

      final String effectiveUid = uid.isNotEmpty ? uid : widget.uid;
      final String effectiveDeviceId = deviceId.isNotEmpty ? deviceId : "12345";
      final String effectiveCid = userCid.isNotEmpty ? userCid : widget.cid;

      final body = {
        "type": "187",
        "lt": lt,
        "ln": ln,
        "device_id": effectiveDeviceId,
        "cid": effectiveCid,
        "uid": effectiveUid,
        "version": currentVersionCode,
      };

      debugPrint("🔄 VERSION CHECK API (TYPE 187) CALL ===> $body");

      final response = await http
          .post(url, body: body)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        debugPrint("❌ VERSION CHECK HTTP ERROR: ${response.statusCode}");
        return;
      }

      final data = jsonDecode(response.body);
      debugPrint("🔄 VERSION CHECK RESPONSE ===> $data");

      if (data["error"] == false && data["update_required"] == true) {
        final downloadUrl = data["download_url"] ?? "https://play.google.com/store/apps/details?id=com.finsoft.app";
        final message = data["message"] ?? "Need to update app";
        final latestVersion = data["latest_version"]?.toString() ?? "";
        
        _showUpdateDialog(message, downloadUrl, latestVersion);
      }
    } catch (e) {
      debugPrint("❌ Version check error: $e");
    }
  }

  void _showUpdateDialog(String message, String downloadUrl, String latestVersion) {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dCtx) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xff1A237E),
                      Color(0xff3f51b5),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xff1A237E).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  size: 48,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                "Update Required",
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xff1A237E),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              if (latestVersion.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  "Latest Version: $latestVersion",
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xff1A237E),
                        Color(0xff3f51b5),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xff1A237E).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        final Uri url = Uri.parse(downloadUrl);
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url, mode: LaunchMode.externalApplication);
                        } else {
                          await launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                      } catch (e) {
                        debugPrint("Could not launch download URL: $e");
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "Update Now",
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------
  // TOKEN MONITOR (TYPE 4)
  // -------------------------
  void _startTokenMonitor() {
    if (_isChecking) return;

    // Stop any existing timer
    _tokenCheckTimer?.cancel();

    _isChecking = true;

    // Initial check
    _checkTokenStatus();

    // Set up periodic checks every 30 seconds
    _tokenCheckTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted && _isChecking) {
        _checkTokenStatus();
      } else {
        timer.cancel();
      }
    });
  }

  void _stopTokenMonitor() {
    _isChecking = false;
    _tokenCheckTimer?.cancel();
  }

  Future<void> _checkTokenStatus() async {
    try {
      // Check if token is empty
      if (userToken.isEmpty) {
        debugPrint("⚠️ WARNING: Token is empty, trying to reload");
        await _reloadTokenFromStorage();

        if (userToken.isEmpty) {
          debugPrint("❌ Token still empty, skipping check");
          return;
        }
      }

      final url = Uri.parse("https://finsoft.ai.in/wapp/api/mobile/");

      final String effectiveUid = uid.isNotEmpty ? uid : widget.uid;
      final String effectiveDeviceId = deviceId.isNotEmpty ? deviceId : "12345";

      final body = {
        "type": "109",
        "token": userToken,
        "device_id": effectiveDeviceId,
        "lt": lt,
        "ln": ln,
        "cid": userCid,
        "uid": effectiveUid,
      };

      debugPrint("🔄 TOKEN CHECK API (TYPE 4) CALL ===> $body");

      final response = await http
          .post(url, body: body)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");
        return;
      }

      final data = jsonDecode(response.body);
      debugPrint("🔄 TOKEN CHECK RESPONSE ===> $data");

      final bool hasError = data["error"] == true;
      final String status = (data["status"] ?? "").toString().toLowerCase();
      final String errorMsg = (data["error_msg"] ?? "").toString();

      debugPrint(
        "📊 Token Check Result - Error: $hasError, Status: $status, ErrorMsg: $errorMsg",
      );

      // Handle the response based on requirements
      if (status == "active") {
        // Token is active - clear any pending approval flags and close dialogs
        debugPrint("✅ Token is ACTIVE");

        // Only clear dialogs if we have pending approval
        final prefs = await SharedPreferences.getInstance();
        final hasPendingApproval =
            prefs.getBool('has_pending_approval') ?? false;

        if (hasPendingApproval) {
          _clearAllDialogsAndStates();
          await prefs.remove('has_pending_approval');
        }

        // IMPORTANT: Reset the state
        if (mounted) {
          setState(() {
            _showBusinessReportButton = true;
          });
        }

        return;
      }

      // Check for attendance approval required
      if (errorMsg.toLowerCase().contains("attendance") &&
          errorMsg.toLowerCase().contains("approval")) {
        debugPrint("🔔 ATTENDANCE APPROVAL REQUIRED DETECTED");

        // Check if we already have pending approval
        final prefs = await SharedPreferences.getInstance();
        final hasPendingApproval =
            prefs.getBool('has_pending_approval') ?? false;

        if (hasPendingApproval) {
          // User has already submitted attendance - show waiting for approval popup
          // Only show if not already showing
          if (!_showingWaitingForApproval &&
              !_showingAttendanceApproval &&
              mounted) {
            _stopTokenMonitor();
            _showingWaitingForApproval = true;
            _showWaitingForApprovalPopup();
          }
        } else {
          // User hasn't submitted attendance yet - show attendance approval popup
          if (!_showingAttendanceApproval &&
              !_showingWaitingForApproval &&
              mounted) {
            _stopTokenMonitor();
            _showingAttendanceApproval = true;
            _showAttendanceApprovalPopup(errorMsg);
          }
        }
        return;
      }

      // Handle session expired or other inactive status
      if (status == "inactive" || hasError == true) {
        debugPrint("❌ TOKEN INACTIVE/SESSION EXPIRED");

        _stopTokenMonitor();

        if (!_dialogShown &&
            mounted &&
            !_showingAttendanceApproval &&
            !_showingWaitingForApproval) {
          _showExpiredDialog(
            errorMsg.isNotEmpty ? errorMsg : "Your session has expired.",
          );
        }
        return;
      }
    } catch (e) {
      debugPrint("❌ Token check error: $e");
    }
  }

  Future<void> _reloadTokenFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('token');

      if (savedToken != null && savedToken.isNotEmpty) {
        setState(() {
          userToken = savedToken;
        });
        debugPrint("✅ Token reloaded from storage");
      } else {
        debugPrint("⚠️ No token found in storage");
      }
    } catch (e) {
      debugPrint("❌ Error reloading token: $e");
    }
  }

  void _showAttendanceApprovalPopup(String message) {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    _dialogShown = true;

    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dCtx) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: Text(
            "Attendance Approval Required",
            style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer, size: 48, color: Colors.orange),
              SizedBox(height: 16),
              Text(
                "Please Complete Attendance",
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                message,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _dialogShown = false;
                _showingAttendanceApproval = false;
                Navigator.of(dCtx, rootNavigator: true).pop();
                _handleLogout();
              },
              child: Text(
                "Logout",
                style: GoogleFonts.nunito(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                _dialogShown = false;
                _showingAttendanceApproval = false;
                Navigator.of(dCtx, rootNavigator: true).pop();

                // Mark that we have pending approval
                _markPendingApproval();

                // Navigate to attendance screen
                _navigateToAttendanceScreen();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1A237E),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Text(
                "Go to Attendance",
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showWaitingForApprovalPopup() {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    _dialogShown = true;
    _showingWaitingForApproval = true;

    // Track if refresh is in progress to prevent multiple clicks
    bool isRefreshing = false;

    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dCtx) {
        return WillPopScope(
          onWillPop: () async => false,
          child: StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                title: Text(
                  "Attendance Submitted",
                  style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isRefreshing)
                      const Column(
                        children: [
                          CircularProgressIndicator(color: Colors.orange),
                          SizedBox(height: 16),
                          Text(
                            "Checking status...",
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          Icon(
                            Icons.hourglass_empty,
                            size: 48,
                            color: Colors.orange,
                          ),
                          SizedBox(height: 16),
                          Text(
                            "Wait for Admin Approval",
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Your attendance has been submitted successfully. Please wait for admin approval to continue using the app.",
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                  ],
                ),
                actions: [
                  if (!isRefreshing) ...[
                    TextButton(
                      onPressed: () async {
                        // Set refreshing state
                        setState(() {
                          isRefreshing = true;
                        });

                        // Call token check API directly
                        await _performTokenCheck();

                        // Reset refreshing state after a delay
                        Future.delayed(const Duration(seconds: 1), () {
                          if (mounted) {
                            setState(() {
                              isRefreshing = false;
                            });
                          }
                        });
                      },
                      child: Text(
                        "Refresh",
                        style: GoogleFonts.nunito(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _dialogShown = false;
                        _showingWaitingForApproval = false;
                        Navigator.of(dCtx, rootNavigator: true).pop();
                        _handleLogout();
                      },
                      child: Text(
                        "Logout",
                        style: GoogleFonts.nunito(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  // New method to perform token check without closing dialog
  Future<void> _performTokenCheck() async {
    try {
      final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

      final String effectiveUid = uid.isNotEmpty ? uid : widget.uid;
      final String effectiveDeviceId = deviceId.isNotEmpty ? deviceId : "12345";

      final body = {
        "type": "4",
        "token": userToken,
        "device_id": effectiveDeviceId,
        "lt": lt,
        "ln": ln,
        "cid": userCid,
        "uid": effectiveUid,
      };

      debugPrint("🔄 MANUAL TOKEN CHECK FROM POPUP ===> $body");

      final response = await http
          .post(url, body: body)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");
        return;
      }

      final data = jsonDecode(response.body);
      debugPrint("🔄 MANUAL TOKEN CHECK RESPONSE ===> $data");

      final bool hasError = data["error"] == true;
      final String status = (data["status"] ?? "").toString().toLowerCase();
      final String errorMsg = (data["error_msg"] ?? "").toString();

      debugPrint(
        "📊 Manual Token Check Result - Error: $hasError, Status: $status, ErrorMsg: $errorMsg",
      );

      // If token is active, close the popup and clear states
      if (status == "active") {
        debugPrint("✅ Token is ACTIVE - Closing popup");

        // Clear pending approval flag
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('has_pending_approval');

        // Reset state
        _showingWaitingForApproval = false;
        _dialogShown = false;

        // Close the dialog
        final ctx = navigatorKey.currentContext;
        if (ctx != null && Navigator.of(ctx, rootNavigator: true).canPop()) {
          Navigator.of(ctx, rootNavigator: true).pop();
        }

        // Reset the business report button
        if (mounted) {
          setState(() {
            _showBusinessReportButton = true;
          });
        }
      } else if (errorMsg.toLowerCase().contains("attendance") &&
          errorMsg.toLowerCase().contains("approval")) {
        // Still waiting for approval - popup stays open
        debugPrint("⏳ Still waiting for approval");

        // Check if we need to show a snackbar message
        final ctx = navigatorKey.currentContext;
        if (ctx != null && mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text("Still waiting for admin approval"),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        // Other error - popup stays open but show message
        debugPrint("⚠️ Other error detected");

        final ctx = navigatorKey.currentContext;
        if (ctx != null && mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text("Status: $errorMsg"),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("❌ Manual token check error: $e");

      final ctx = navigatorKey.currentContext;
      if (ctx != null && mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text("Error checking status: $e"),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _restartTokenMonitoring() {
    // Clear any existing timers
    _tokenCheckTimer?.cancel();

    // Reset dialog states
    _showingAttendanceApproval = false;
    _showingWaitingForApproval = false;
    _dialogShown = false;

    // Wait a moment then restart monitoring
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _startTokenMonitor();
      }
    });
  }

  Future<void> _markPendingApproval() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_pending_approval', true);
  }

  void _navigateToAttendanceScreen() {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    debugPrint("🚀 NAVIGATING TO ATTENDANCE SCREEN");

    // Clear dialog states before navigation
    _clearAllDialogsAndStates();

    // Stop token monitoring
    _stopTokenMonitor();

    if (mounted) {
      setState(() {
        _showBusinessReportButton = false;
        _redirectingToAttendance = true;
      });
    }

    // Pass ALL required parameters including the token
    Navigator.of(ctx, rootNavigator: true)
        .pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => Attendance(
              token: userToken,
              uid: uid,
              cid: userCid,
              name: userName,
              mobile: userMobile,
            ),
          ),
          (route) => false,
        )
        .then((value) {
          if (mounted) {
            setState(() {
              _redirectingToAttendance = false;
              _showBusinessReportButton = true;
            });
          }

          // Mark that we have pending approval
          _markPendingApproval();

          // Restart token monitoring after returning from attendance
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              _startTokenMonitor();
            }
          });
        });
  }

  void _clearAllDialogsAndStates() {
    _dialogShown = false;
    _showingAttendanceApproval = false;
    _showingWaitingForApproval = false;

    // Close any open dialogs
    final ctx = navigatorKey.currentContext;
    if (ctx != null && Navigator.of(ctx, rootNavigator: true).canPop()) {
      try {
        Navigator.of(ctx, rootNavigator: true).pop();
      } catch (e) {
        debugPrint("Error closing dialog: $e");
      }
    }
  }

  void _showExpiredDialog(String msg) {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    if (_dialogShown) return;

    _dialogShown = true;

    showDialog(
      context: ctx,
      barrierDismissible: false,
      builder: (dCtx) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: Text(
            "Session Notice",
            style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
          ),
          content: Text(msg, style: GoogleFonts.nunito()),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dCtx, rootNavigator: true).pop();
                _dialogShown = false;

                // Restart token monitoring
                _startTokenMonitor();

                // Manually trigger a token check
                _checkTokenStatus();
              },
              child: Text(
                "Refresh",
                style: GoogleFonts.nunito(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                _stopTokenMonitor();
                _dialogShown = false;
                Navigator.of(dCtx, rootNavigator: true).pop();
                await _logoutAndRedirect();
              },
              child: Text(
                "Logout",
                style: GoogleFonts.nunito(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _closeDialog() {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;

    try {
      if (Navigator.of(ctx, rootNavigator: true).canPop()) {
        Navigator.of(ctx, rootNavigator: true).pop();
      }
    } catch (_) {}

    _dialogShown = false;
    _showingAttendanceApproval = false;
    _showingWaitingForApproval = false;
  }

  Future<void> _logoutAndRedirect() async {
    try {
      _stopTokenMonitor();
      await storage.deleteAll();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (navigatorKey.currentState != null && mounted) {
        navigatorKey.currentState!.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint("Logout error: $e");
    }
  }

  void _handleLogout() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          "Logout",
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Text(
          "Are you sure you want to logout?",
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text("Cancel", style: GoogleFonts.nunito()),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _logoutAndRedirect();
            },
            child: Text(
              "Logout",
              style: GoogleFonts.nunito(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------
  // BUILD UI
  // -------------------------
  @override
  Widget build(BuildContext context) {
    if (_redirectingToAttendance) {
      return Scaffold(
        backgroundColor: const Color(0xff1A237E),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              ),
              const SizedBox(height: 20),
              Text(
                "Redirecting to Attendance...",
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final width = MediaQuery.of(context).size.width;

    return SafeArea(
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: const Color(0xffF3F3F3),
            drawer: DrawerScreen(
              userName: userName,
              userMobile: userMobile,
              userToken: userToken,
              userCid: userCid,
              userId: userId,
            ),
            appBar: AppBar(
              elevation: 0,
              backgroundColor: const Color(0xffE9E9E9),
              leading: Builder(
                builder: (context) => IconButton(
                  icon: const Icon(Icons.menu, color: Color(0xff1A237E)),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
              title: _isLoadingCompanies
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      activeCompanyName.isEmpty
                          ? "Select Company"
                          : activeCompanyName,
                      style: GoogleFonts.nunito(
                        color: const Color(0xffBC5EBE),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh, color: Color(0xff1A237E)),
                  onPressed: _refreshDashboard,
                  tooltip: "Refresh Dashboard",
                ),
                // Only show company switch icon if we have companies
                if (_companies.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 15),
                    child: GestureDetector(
                      onTap: () {
                        _safeSetShowProfileMenu(!showProfileMenu);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Welcome, $userName!",
                            style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xffBC5EBE),
                            ),
                          ),
                          if (_dashboardError.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error,
                                    color: Colors.red,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _dashboardError,
                                      style: GoogleFonts.nunito(
                                        color: Colors.red,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () {
                                      setState(() {
                                        _dashboardError = '';
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      childAspectRatio: 1.5,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      children: [
                        // GestureDetector(
                        //   onTap: () {
                        //     _showBottomSheetSafe(
                        //       ChitDetailsBottomPopup(
                        //         userToken: userToken,
                        //         deviceId: deviceId,
                        //         lt: lt,
                        //         ln: ln,
                        //         cid: userCid,
                        //         uid: uid,
                        //         onDataUpdated: _loadDashboardData,
                        //       ),
                        //     );
                        //   },
                        //   child: _isLoadingDashboardData
                        //       ? _loadingCard("Chit Receipt")
                        //       : gradientCard(
                        //           "Chit Receipt",
                        //           _formatAmount(_chitTotalAmount),
                        //           ["#262EBE", "#262EBE"],
                        //           count: _chitReceiptCount,
                        //           showArrow: true,
                        //         ),
                        // ),
                        GestureDetector(
                          onTap: () {
                            _showBottomSheetSafe(
                              LoanDetailsBottomPopup(
                                userToken: userToken,
                                deviceId: deviceId,
                                lt: lt,
                                ln: ln,
                                cid: userCid,
                                uid: uid,
                                onDataUpdated: _loadDashboardData,
                              ),
                            );
                          },
                          child: _isLoadingDashboardData
                              ? _loadingCard("Loan Receipt")
                              : gradientCard(
                                  "Loan Receipt",
                                  _formatAmount(_loanTotalAmount),
                                  ["#E00F34", "#E00F34"],
                                  count: _loanReceiptCount,
                                  showArrow: true,
                                ),
                        ),
                        GestureDetector(
                          onTap: () {
                            _showBottomSheetSafe(
                              EnrollmentBottomPopup(
                                userToken: userToken,
                                deviceId: deviceId,
                                lt: lt,
                                ln: ln,
                                cid: userCid,
                                uid: uid,
                                ledId: ledId,
                                onDataUpdated: _loadDashboardData,
                              ),
                            );
                          },
                          child: _isLoadingDashboardData
                              ? _loadingCard("Enrollment")
                              : solidCard(
                                  "New Loan",
                                  _formatAmount(_enrollmentTotalAmount),
                                  const Color.fromARGB(255, 79, 151, 233),
                                  count: _enrollmentCount,
                                  showArrow: true,
                                ),
                        ),
                        // _isLoadingDashboardData
                        //     ? _loadingCard("Total Receipt")
                        //     : solidCard(
                        //         "Total Receipt",
                        //         _formatAmount(_totalReceiptAmount),
                        //         const Color(0xff3DA444),
                        //         count: _totalReceiptCount,
                        //         showArrow: false,
                        //       ),
                      ],
                    ),
                    const SizedBox(height: 40),

                    // BUSINESS REPORT SECTION - CONDITIONAL BASED ON ROLE
                    if (_showBusinessReports) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Business Report",
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_showBusinessReportButton)
                              GestureDetector(
                                onTap: () {
                                  _showBottomSheetSafe(
                                    BusinessReportBottomPopup(
                                      userToken: userToken,
                                      deviceId: deviceId,
                                      lt: lt,
                                      ln: ln,
                                      cid: userCid,
                                      uid: uid,
                                      ledId: ledId,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff1A237E),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    "View Details",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // BUSINESS REPORT CHART
                      Builder(
                        builder: (context) {
                          final screenW = MediaQuery.of(context).size.width;
                          final chartWidth = screenW - 40;
                          const chartHeight = 213.0;

                          return GestureDetector(
                            onTap: () {
                              if (_showBusinessReportButton) {
                                _showBottomSheetSafe(
                                  BusinessReportBottomPopup(
                                    userToken: userToken,
                                    deviceId: deviceId,
                                    lt: lt,
                                    ln: ln,
                                    cid: userCid,
                                    uid: uid,
                                    ledId: ledId,
                                  ),
                                );
                              }
                            },
                            child: Container(
                              width: chartWidth,
                              height: chartHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFC0C0C0),
                                  width: 0.5,
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xffBFF3DB),
                                    Color(0xff5FC1AD),
                                    Color(0xff2E8B84),
                                  ],
                                ),
                              ),
                              child: _isLoadingBusinessReport
                                  ? const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                            color: Colors.white,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            "Loading Business Report...",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : _businessReportError.isNotEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.error_outline,
                                            color: Colors.white,
                                            size: 40,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            "Failed to load data",
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(
                                                0.9,
                                              ),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    )
                                  : _businessReportData.isEmpty
                                  ? const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.bar_chart,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            "No Business Data Available",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        12,
                                        14,
                                        6,
                                      ),
                                      child: BusinessReportChart(
                                        data: _businessReportData,
                                        chartHeight: chartHeight,
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 20),
                      // BRANCH REPORT SECTION
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Branch Report",
                              style: GoogleFonts.nunito(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (_branchReportData.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _showBottomSheetSafe(
                                    BranchReportBottomPopup(
                                      userToken: userToken,
                                      deviceId: deviceId,
                                      lt: lt,
                                      ln: ln,
                                      cid: userCid,
                                      uid: uid,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff1A237E),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    "View Details",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // BRANCH REPORT CHART
                      Builder(
                        builder: (context) {
                          final screenW = MediaQuery.of(context).size.width;
                          final chartWidth = screenW - 40;
                          const chartHeight = 213.0;

                          return GestureDetector(
                            onTap: () {
                              if (_branchReportData.isNotEmpty) {
                                _showBottomSheetSafe(
                                  BranchReportBottomPopup(
                                    userToken: userToken,
                                    deviceId: deviceId,
                                    lt: lt,
                                    ln: ln,
                                    cid: userCid,
                                    uid: uid,
                                  ),
                                );
                              }
                            },
                            child: Container(
                              width: chartWidth,
                              height: chartHeight,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFC0C0C0),
                                  width: 0.5,
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xffB8E1FF),
                                    Color(0xff6EB5FF),
                                    Color(0xff1A237E),
                                  ],
                                ),
                              ),
                              child: _isLoadingBranchReport
                                  ? const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          CircularProgressIndicator(
                                            color: Colors.white,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            "Loading Branch Report...",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : _branchReportError.isNotEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.error_outline,
                                            color: Colors.white,
                                            size: 40,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            "Failed to load data",
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(
                                                0.9,
                                              ),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    )
                                  : _branchReportData.isEmpty
                                  ? const Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.business,
                                            size: 40,
                                            color: Colors.white,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            "No Branch Data Available",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        12,
                                        14,
                                        6,
                                      ),
                                      child: BranchReportChart(
                                        data: _branchReportData,
                                        chartHeight: chartHeight,
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 40),
                    ],
                  ],
                ),
              ),
            ),
          ),
          // Company switcher dropdown - only show if we have companies
          if (showProfileMenu && _companies.isNotEmpty) ...[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => _safeSetShowProfileMenu(false),
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              top: kToolbarHeight - 6,
              right: 16,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 240,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _isLoadingCompanies
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: CircularProgressIndicator(),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: _companies.map((c) {
                                final active = c.cid == userCid;
                                return ListTile(
                                  title: Text(
                                    c.companyName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: active
                                          ? Colors.green
                                          : Colors.black,
                                    ),
                                  ),
                                  trailing: active
                                      ? const Icon(
                                          Icons.check,
                                          color: Colors.green,
                                        )
                                      : null,
                                  onTap: () => _confirmSwitch(c),
                                );
                              }).toList(),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (_isSwitchingCompany)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.4),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // -------------------------
  // UI helpers & cards
  // -------------------------
  Widget _profileItem(String name, String subtitle, bool online) {
    return InkWell(
      onTap: () {
        _safeSetShowProfileMenu(false);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        child: Row(
          children: [
            const Icon(Icons.person, color: Color(0xff1A237E), size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            if (online)
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _loadingCard(String title) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xff262EBE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white,
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Loading",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 15, color: Colors.white),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Please wait...",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barRow(String label, double percent) {
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(label, style: const TextStyle(fontSize: 14)),
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: VerticalDottedGridPainter()),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: percent,
                    child: Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: const Color(0xff0F6366),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget gradientCard(
    String title,
    String value,
    List<String> colors, {
    int count = 0,
    bool showArrow = true,
  }) {
    return Container(
      height: 130,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_hexToColor(colors[0]), _hexToColor(colors[1])],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Text(
                  count.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (showArrow)
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: Colors.white,
                ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget solidCard(
    String title,
    String value,
    Color color, {
    int count = 0,
    bool showArrow = true,
  }) {
    return Container(
      height: 130,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Text(
                  count.toString(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (showArrow)
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: Colors.white,
                ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Color _hexToColor(String code) {
    try {
      return Color(int.parse(code.substring(1, 7), radix: 16) + 0xFF000000);
    } catch (e) {
      return const Color(0xff262EBE);
    }
  }

  String _formatAmount(int amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    }
    return amount.toString();
  }
}

// ===============================================================
// BUSINESS REPORT CHART WIDGET
// ===============================================================
class BusinessReportChart extends StatelessWidget {
  final List<dynamic> data;
  final double chartHeight;

  const BusinessReportChart({
    super.key,
    required this.data,
    required this.chartHeight,
  });

  @override
  Widget build(BuildContext context) {
    final filteredAgents = data.where((agent) {
      final total = agent["combined_total"] ?? 0;
      return total > 0;
    }).toList();

    filteredAgents.sort((a, b) {
      final totalA = a["combined_total"] ?? 0;
      final totalB = b["combined_total"] ?? 0;
      return totalB.compareTo(totalA);
    });

    final topAgents = filteredAgents.take(6).toList();

    if (topAgents.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart, size: 40, color: Colors.white),
            SizedBox(height: 8),
            Text(
              "No Business Data Available",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    final maxAmount = topAgents
        .map((agent) => agent["combined_total"] ?? 0)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        const Text(
          "Agent Performance",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: topAgents.map((agent) {
              final agentName = agent["agent_name"]?.toString() ?? "Unknown";
              final amount = agent["combined_total"] ?? 0;
              final percentage = maxAmount > 0 ? (amount / maxAmount) : 0;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          child: FractionallySizedBox(
                            heightFactor: percentage,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xff1A237E),
                                    Color(0xff3F51B5),
                                  ],
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      Text(
                        _formatCompactNumber(amount),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),

                      const SizedBox(height: 4),
                      Text(
                        _abbreviateName(agentName),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        Container(
          height: 1,
          color: Colors.white.withOpacity(0.3),
          margin: const EdgeInsets.only(top: 8),
        ),
      ],
    );
  }

  String _formatCompactNumber(int number) {
    if (number >= 10000000) {
      return '${(number / 10000000).toStringAsFixed(1)}Cr';
    } else if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(1)}L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  String _abbreviateName(String name) {
    if (name.length <= 8) return name;

    final words = name.split(' ');
    if (words.length > 1) {
      return words.map((word) => word.isNotEmpty ? word[0] : '').join();
    }

    return name.length > 6 ? '${name.substring(0, 6)}.' : name;
  }
}

// ===============================================================
// BRANCH REPORT CHART WIDGET
// ===============================================================
class BranchReportChart extends StatelessWidget {
  final List<dynamic> data;
  final double chartHeight;

  const BranchReportChart({
    super.key,
    required this.data,
    required this.chartHeight,
  });

  @override
  Widget build(BuildContext context) {
    final sortedData = List.from(data);
    sortedData.sort((a, b) {
      final amountA = a["total_amount"] ?? 0;
      final amountB = b["total_amount"] ?? 0;
      return amountB.compareTo(amountA);
    });

    final topBranches = sortedData.take(5).toList();

    if (topBranches.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.business, size: 40, color: Colors.white),
            SizedBox(height: 8),
            Text(
              "No Branch Data Available",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    final maxAmount = topBranches
        .map((branch) => branch["total_amount"] ?? 0)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        const Text(
          "Branch Performance",
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: topBranches.map((branch) {
              final branchName =
                  branch["bname"]?.toString() ?? "Branch ${branch["bid"]}";
              final amount = branch["total_amount"] ?? 0;
              final percentage = maxAmount > 0 ? (amount / maxAmount) : 0;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          child: FractionallySizedBox(
                            heightFactor: percentage,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xff4A90E2),
                                    Color(0xff1A237E),
                                  ],
                                ),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 2,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      Text(
                        _formatCompactNumber(amount),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),

                      const SizedBox(height: 4),
                      Text(
                        _abbreviateBranchName(branchName),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        Container(
          height: 1,
          color: Colors.white.withOpacity(0.3),
          margin: const EdgeInsets.only(top: 8),
        ),
      ],
    );
  }

  String _formatCompactNumber(int number) {
    if (number >= 10000000) {
      return '${(number / 10000000).toStringAsFixed(1)}Cr';
    } else if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(1)}L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  String _abbreviateBranchName(String name) {
    if (name.length <= 8) return name;

    final words = name.split(' ');
    if (words.isNotEmpty) {
      final firstWord = words[0];
      if (firstWord.length <= 8) return firstWord;
      return '${firstWord.substring(0, 6)}..';
    }

    return name.length > 8 ? '${name.substring(0, 7)}..' : name;
  }
}

// ===============================================================
// UPDATED ENROLLMENT BOTTOM POPUP WITH DYNAMIC DATE
// ===============================================================
class EnrollmentBottomPopup extends StatefulWidget {
  final String userToken;
  final String deviceId;
  final String lt;
  final String ln;
  final String cid;
  final String uid;
  final String ledId;
  final VoidCallback? onDataUpdated;

  const EnrollmentBottomPopup({
    super.key,
    required this.userToken,
    required this.deviceId,
    required this.lt,
    required this.ln,
    required this.cid,
    required this.uid,
    required this.ledId,
    this.onDataUpdated,
  });

  @override
  State<EnrollmentBottomPopup> createState() => _EnrollmentBottomPopupState();
}

class _EnrollmentBottomPopupState extends State<EnrollmentBottomPopup> {
  late Future<Map<String, dynamic>> _enrollmentFuture;
  bool _isLoading = true;
  String _errorMessage = '';

  String _filterLabel = "Today";
  String _sdate = "";
  String _edate = "";
  String _ledId = "";

  @override
  void initState() {
    super.initState();
    _loadLedIdAndInit();
  }

  Future<void> _loadLedIdAndInit() async {
    try {
      if (widget.ledId.isNotEmpty) {
        _ledId = widget.ledId;
        debugPrint("✅ Enrollment LED ID from Dashboard: $_ledId");
      } else {
        final prefs = await SharedPreferences.getInstance();
        dynamic savedLed = prefs.get("led_id");
        if (savedLed is int) {
          _ledId = savedLed.toString();
        } else if (savedLed is String) {
          _ledId = savedLed;
        } else {
          _ledId = "";
        }
        debugPrint("✅ Enrollment LED ID from SharedPreferences: $_ledId");
      }

      _setTodayFilter();
      setState(() {
        _enrollmentFuture = _fetchEnrollmentData();
      });
    } catch (e) {
      debugPrint("❌ Error loading led_id: $e");
      _ledId = "";
      _setTodayFilter();
      setState(() {
        _enrollmentFuture = _fetchEnrollmentData();
      });
    }
  }

  void _setTodayFilter() {
    final now = DateTime.now();
    final today =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _sdate = today;
    _edate = today;
    _filterLabel = "Today";
    if (mounted) setState(() {});
  }

  void _setDayFilter(int days) {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: days - 1));
    _sdate =
        "${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}";
    _edate =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _filterLabel = "Last $days Days";

    if (mounted) {
      setState(() {
        _enrollmentFuture = _fetchEnrollmentData();
      });
    }
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          const Text(
            "Filter By Date",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(),
          ListTile(
            title: const Text("Today"),
            onTap: () {
              Navigator.pop(context);
              _setTodayFilter();
              setState(() => _enrollmentFuture = _fetchEnrollmentData());
            },
          ),
          ListTile(
            title: const Text("Last 3 Days"),
            onTap: () {
              Navigator.pop(context);
              _setDayFilter(3);
            },
          ),
          ListTile(
            title: const Text("Last 7 Days"),
            onTap: () {
              Navigator.pop(context);
              _setDayFilter(7);
            },
          ),
          ListTile(
            title: const Text("Last 30 Days"),
            onTap: () {
              Navigator.pop(context);
              _setDayFilter(30);
            },
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchEnrollmentData() async {
    debugPrint("\n" + "=" * 50);
    debugPrint("🚀 STARTING ENROLLMENT API 143 CALL");
    debugPrint("✅ FILTER DATE RANGE: $_sdate to $_edate");
    debugPrint("✅ FINAL LED ID BEING SENT: $_ledId");
    debugPrint("=" * 50);

    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = "";
        });
      }

      // Use the dynamic date parameter
      final body = {
        "type": "143",
        "cid": widget.cid,
        "lt": widget.lt,
        "ln": widget.ln,
        "device_id": widget.deviceId,
        "uid": widget.uid,
        "sdate": _sdate, // Start date
        "edate": _edate, // End date
      };

      debugPrint("📦 API 143 REQUEST BODY:");
      debugPrint("   type: 143");
      debugPrint("   cid: ${widget.cid}");
      debugPrint("   lt: ${widget.lt}");
      debugPrint("   ln: ${widget.ln}");
      debugPrint("   device_id: ${widget.deviceId}");
      debugPrint("   uid: ${widget.uid}");
      debugPrint("   sdate: $_sdate");
      debugPrint("   edate: $_edate");

      final response = await http.post(
        Uri.parse("https://finsoft.ai.in/wapp/api/mobile/"),
        body: body,
      );

      if (response.statusCode != 200) {
        debugPrint("❌ HTTP ERROR: ${response.statusCode}");
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final responseBody = response.body;
      debugPrint(
        "✅ RAW RESPONSE BODY LENGTH: ${responseBody.length} characters",
      );

      final data = jsonDecode(responseBody);
      debugPrint("\n📊 PARSED JSON RESPONSE:");
      debugPrint("   status: ${data['status']}");
      debugPrint("   message: ${data['message']}");
      debugPrint("   count: ${data['count']}");
      debugPrint("   total_principal: ${data['total_principal']}");

      if (data.containsKey('data')) {
        final records = data['data'] as List;
        debugPrint("   data_count: ${records.length}");
        if (records.isNotEmpty) {
          debugPrint("   First record: ${records.first}");
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (data["status"] == true) {
        debugPrint("✅ API STATUS: SUCCESS");

        // Process the new response format
        final List<dynamic> records = data["data"] ?? [];

        // Transform the data to match the expected format in the UI
        final List<Map<String, dynamic>> transformedRecords = records.map((
          record,
        ) {
          return {
            "loan_id": record["loan_id"]?.toString() ?? "-",
            "name": record["customer_name"]?.toString() ?? "-",
            "mobile": record["mobile"]?.toString() ?? "-",
            "route": record["route"]?.toString() ?? "-",
            "principal": record["principal"]?.toString() ?? "0",
            "loan_date": record["loan_date"]?.toString() ?? "-",
            "total_principal": record["total_principal"]?.toString() ?? "0",
          };
        }).toList();

        return {
          "success": true,
          "total_amount":
              int.tryParse(data["total_principal"]?.toString() ?? "0") ?? 0,
          "records": transformedRecords,
          "sdate": _sdate,
          "edate": _edate,
          "count": data["count"] ?? 0,
        };
      } else {
        debugPrint("⚠️ API STATUS: NOT SUCCESS");
        return {
          "success": false,
          "total_amount": 0,
          "records": [],
          "error": data["message"] ?? data["error_msg"] ?? "Unknown error",
          "count": 0,
        };
      }
    } catch (e) {
      debugPrint("\n❌ ENROLLMENT API ERROR: $e");

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }

      return {
        "success": false,
        "total_amount": 0,
        "records": [],
        "error": e.toString(),
        "count": 0,
      };
    } finally {
      debugPrint("=" * 50);
      debugPrint("🏁 ENROLLMENT API CALL COMPLETED");
      debugPrint("=" * 50 + "\n");
    }
  }

  void _refreshData() {
    setState(() {
      _enrollmentFuture = _fetchEnrollmentData();
    });
  }

  void _onClose() {
    widget.onDataUpdated?.call();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "New Loan",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xffBC5EBE),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xffBC5EBE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: GestureDetector(
                  onTap: _showFilterSheet,
                  child: const Row(
                    children: [
                      Icon(Icons.filter_list, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        "Filter",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _refreshData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A237E)),
                tooltip: "Refresh",
              ),
              IconButton(
                onPressed: _onClose,
                icon: const Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                _filterLabel,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xffBC5EBE),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xffBC5EBE),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    "Group Name",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "Date",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    "Customer Name",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "Loan ID",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    "Amount",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          if (_isLoading)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Color(0xff1A237E)),
                    const SizedBox(height: 16),
                    Text(
                      "Loading Enrollment Data...",
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Failed to Load Data",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _refreshData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff1A237E),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        "Try Again",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _enrollmentFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A237E),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Data Loading Error",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _refreshData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff1A237E),
                            ),
                            child: const Text(
                              "Retry",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                final List<dynamic> list = data["records"] ?? [];
                final totalAmount = data["total_amount"] ?? 0;

                return Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: list.isEmpty
                            ? const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.inbox_outlined,
                                      size: 64,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 16),
                                    Text(
                                      "No Enrollment Data",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      "No records found for the selected period",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                itemCount: list.length,
                                physics: const BouncingScrollPhysics(),
                                itemBuilder: (context, index) {
                                  final item = list[index];
                                  final date =
                                      item["loan_date"]?.toString() ?? "-";
                                  final formattedDate = _formatDate(date);
                                  final loanId =
                                      item["loan_id"]?.toString() ?? "-";
                                  final name = item["name"]?.toString() ?? "-";
                                  final amount =
                                      item["principal"]?.toString() ?? "0";
                                  // final mobile =
                                  //     item["mobile"]?.toString() ?? "-";
                                  final Group_name =
                                      item["group_name"]?.toString() ?? "-";

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.05),
                                          blurRadius: 2,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        // Group/Route
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            children: [
                                              Text(
                                                "$Group_name",
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xff1A237E),
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 4),
                                              // Text(
                                              //   "Mobile: $mobile",
                                              //   style: const TextStyle(
                                              //     fontSize: 11,
                                              //     color: Colors.grey,
                                              //   ),
                                              //   textAlign: TextAlign.center,
                                              // ),
                                            ],
                                          ),
                                        ),

                                        // Date
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            children: [
                                              Text(
                                                formattedDate['day'] ?? "-",
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xff1A237E),
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                formattedDate['month'] ?? "-",
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Customer Name
                                        Expanded(
                                          flex: 3,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              if (loanId != "-")
                                                Text(
                                                  "Loan ID: $loanId",
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                            ],
                                          ),
                                        ),

                                        // Loan ID
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            loanId,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xff1A237E),
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),

                                        // Amount
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            "₹$amount",
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.green,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 16),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xffBC5EBE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              "Total Amount",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              "$totalAmount/-",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Map<String, String> _formatDate(String date) {
    try {
      final parts = date.split('-');
      if (parts.length == 3) {
        final year = parts[0];
        final month = int.parse(parts[1]);
        final day = parts[2];

        final monthNames = {
          1: 'Jan',
          2: 'Feb',
          3: 'Mar',
          4: 'Apr',
          5: 'May',
          6: 'Jun',
          7: 'Jul',
          8: 'Aug',
          9: 'Sep',
          10: 'Oct',
          11: 'Nov',
          12: 'Dec',
        };

        return {'day': day, 'month': monthNames[month] ?? '-', 'year': year};
      }
    } catch (e) {
      debugPrint("Error formatting date: $e");
    }
    return {'day': '-', 'month': '-', 'year': '-'};
  }
}

// ===============================================================
// CHIT DETAILS BOTTOM POPUP
// ===============================================================
class ChitDetailsBottomPopup extends StatefulWidget {
  final String userToken;
  final String deviceId;
  final String lt;
  final String ln;
  final String cid;
  final String uid;
  final VoidCallback? onDataUpdated;

  const ChitDetailsBottomPopup({
    super.key,
    required this.userToken,
    required this.deviceId,
    required this.lt,
    required this.ln,
    required this.cid,
    required this.uid,
    this.onDataUpdated,
  });

  @override
  State<ChitDetailsBottomPopup> createState() => _ChitDetailsBottomPopupState();
}

class _ChitDetailsBottomPopupState extends State<ChitDetailsBottomPopup> {
  late Future<Map<String, dynamic>> _chitDataFuture;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _chitDataFuture = _fetchChitData();
  }

  Future<Map<String, dynamic>> _fetchChitData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = '';
        });
      }

      final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

      final now = DateTime.now();
      final todayDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final body = {
        "type": "106",
        "lt": widget.lt,
        "ln": widget.ln,
        "device_id": widget.deviceId,
        "cid": widget.cid,
        "uid": widget.uid,
        "date": todayDate,
      };

      debugPrint("CHIT RECEIPT API CALL ===> $body");

      final response = await http.post(url, body: body);

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint("CHIT RECEIPT RESPONSE ===> $data");

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (data["status"] == true) {
        final int totalAmount = (data["total_amount"] is int)
            ? data["total_amount"]
            : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

        return {
          "success": true,
          "total_amount": totalAmount,
          "data": data["data"] ?? [],
          "message": data["message"] ?? "Data fetched successfully",
        };
      } else {
        final int totalAmount = (data["total_amount"] is int)
            ? data["total_amount"]
            : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

        return {
          "success": true,
          "total_amount": totalAmount,
          "data": data["data"] ?? [],
          "message": data["error_msg"] ?? data["message"] ?? "Data available",
        };
      }
    } catch (e) {
      debugPrint("Chit receipt API error: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
      return {
        "success": false,
        "message": "Network error: $e",
        "total_amount": 0,
        "data": [],
      };
    }
  }

  void _refreshData() {
    if (mounted) {
      setState(() {
        _chitDataFuture = _fetchChitData();
      });
    }
  }

  void _onPopupClosed() {
    if (widget.onDataUpdated != null) {
      widget.onDataUpdated!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Color(0xffF3F3F3),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Chit Details",
                  style: TextStyle(
                    color: Color(0xff1A29C7),
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: _refreshData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A29C7)),
                tooltip: "Refresh",
              ),
              GestureDetector(
                onTap: () {
                  _onPopupClosed();
                  if (Navigator.of(context).canPop()) Navigator.pop(context);
                },
                child: const Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xff1A29C7)),
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Error: $_errorMessage",
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _refreshData,
                      child: const Text("Retry"),
                    ),
                  ],
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _chitDataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A29C7),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Error: ${snapshot.error}",
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _refreshData,
                            child: const Text("Retry"),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                final List<dynamic> chitData = data["data"] ?? [];
                final int totalAmount = data["total_amount"] ?? 0;
                final String message = data["message"] ?? "";

                return Expanded(
                  child: Column(
                    children: [
                      if (message.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            message,
                            style: TextStyle(
                              color: data["success"] == true
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 10,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xff1A237E),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                "Name",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: Text(
                                  "Chit ID",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: Text(
                                  "Amount",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: chitData.isEmpty
                            ? const Center(
                                child: Text(
                                  "No chit data available for today",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                              )
                            : ListView(
                                physics: const BouncingScrollPhysics(),
                                children: [
                                  ...chitData.map(
                                    (item) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                        horizontal: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border(
                                          bottom: BorderSide(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              item["name"]?.toString() ?? "N/A",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                item["chit_id"]?.toString() ??
                                                    "N/A",
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                "${item["amount"]?.toString() ?? "0"}/-",
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xff1A29C7),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                      horizontal: 10,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.vertical(
                                        bottom: Radius.circular(8),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Total Amount",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 18,
                                            color: Color(0xff1A29C7),
                                          ),
                                        ),
                                        Text(
                                          "$totalAmount/-",
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xff1A29C7),
                                            fontSize: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffF8981D),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => recipt1(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text(
                            "New  Chit Recepit",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

// ===============================================================
// LOAN DETAILS POPUP
// ===============================================================
class LoanDetailsBottomPopup extends StatefulWidget {
  final String userToken;
  final String deviceId;
  final String lt;
  final String ln;
  final String cid;
  final String uid;
  final VoidCallback? onDataUpdated;

  const LoanDetailsBottomPopup({
    super.key,
    required this.userToken,
    required this.deviceId,
    required this.lt,
    required this.ln,
    required this.cid,
    required this.uid,
    this.onDataUpdated,
  });

  @override
  State<LoanDetailsBottomPopup> createState() => _LoanDetailsBottomPopupState();
}

class _LoanDetailsBottomPopupState extends State<LoanDetailsBottomPopup> {
  late Future<Map<String, dynamic>> _loanDataFuture;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loanDataFuture = _fetchLoanData();
  }

  Future<Map<String, dynamic>> _fetchLoanData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = '';
        });
      }

      final url = Uri.parse("https://finsoft.ai.in/wapp/api/mobile/");

      final now = DateTime.now();
      final todayDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final body = {
        "type": "138",
        "lt": widget.lt,
        "ln": widget.ln,
        "device_id": widget.deviceId,
        "cid": widget.cid,
        "uid": widget.uid,
        "date": todayDate,
      };

      debugPrint("LOAN RECEIPT API CALL ===> $body");

      final response = await http.post(url, body: body);

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint("LOAN RECEIPT RESPONSE ===> $data");

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (data["status"] == true) {
        final int totalAmount = (data["total_amount"] is int)
            ? data["total_amount"]
            : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

        return {
          "success": true,
          "total_amount": totalAmount,
          "data": data["data"] ?? [],
          "message": data["message"] ?? "Loan data fetched successfully",
        };
      } else {
        final int totalAmount = (data["total_amount"] is int)
            ? data["total_amount"]
            : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

        return {
          "success": true,
          "total_amount": totalAmount,
          "data": data["data"] ?? [],
          "message": data["error_msg"] ?? data["message"] ?? "Data available",
        };
      }
    } catch (e) {
      debugPrint("Loan receipt API error: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
      return {
        "success": false,
        "message": "Network error: $e",
        "total_amount": 0,
        "data": [],
      };
    }
  }

  void _refreshData() {
    if (mounted) {
      setState(() {
        _loanDataFuture = _fetchLoanData();
      });
    }
  }

  void _onPopupClosed() {
    if (widget.onDataUpdated != null) {
      widget.onDataUpdated!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Color(0xffF3F3F3),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Loan Details",
                  style: TextStyle(
                    color: Color(0xff1A29C7),
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: _refreshData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A29C7)),
                tooltip: "Refresh",
              ),
              GestureDetector(
                onTap: () {
                  _onPopupClosed();
                  if (Navigator.of(context).canPop()) Navigator.pop(context);
                },
                child: const Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: Color(0xff1A29C7)),
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Error: $_errorMessage",
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _refreshData,
                      child: const Text("Retry"),
                    ),
                  ],
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _loanDataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A29C7),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Error: ${snapshot.error}",
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            onPressed: _refreshData,
                            child: const Text("Retry"),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                final List<dynamic> loanData = data["data"] ?? [];
                final int totalAmount = data["total_amount"] ?? 0;
                final String message = data["message"] ?? "";

                return Expanded(
                  child: Column(
                    children: [
                      if (message.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            message,
                            style: TextStyle(
                              color: data["success"] == true
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 10,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xffBC5EBE),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                "Name",
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: Text(
                                  "Loan ID",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Center(
                                child: Text(
                                  "Amount",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: loanData.isEmpty
                            ? const Center(
                                child: Text(
                                  "No loan data available for today",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),
                              )
                            : ListView(
                                physics: const BouncingScrollPhysics(),
                                children: [
                                  ...loanData.map(
                                    (item) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 14,
                                        horizontal: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        border: Border(
                                          bottom: BorderSide(
                                            color: Colors.grey.shade300,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              item["name"]?.toString() ?? "N/A",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                item["loan_id"]?.toString() ??
                                                    "N/A",
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Center(
                                              child: Text(
                                                "${item["amount"]?.toString() ?? "0"}/-",
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xff1A29C7),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                      horizontal: 10,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.vertical(
                                        bottom: Radius.circular(8),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          "Total Amount",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 18,
                                            color: Color(0xff1A29C7),
                                          ),
                                        ),
                                        Text(
                                          "$totalAmount/-",
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xff1A29C7),
                                            fontSize: 18,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xffBC5EBE),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => Loanrecepitscreen1(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text(
                            "New Loan Recepit",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

// ===============================================================
// BUSINESS REPORT BOTTOM POPUP
// ===============================================================
class BusinessReportBottomPopup extends StatefulWidget {
  final String userToken;
  final String deviceId;
  final String lt;
  final String ln;
  final String cid;
  final String uid;
  final String ledId;

  const BusinessReportBottomPopup({
    super.key,
    required this.userToken,
    required this.deviceId,
    required this.lt,
    required this.ln,
    required this.cid,
    required this.uid,
    required this.ledId,
  });

  @override
  State<BusinessReportBottomPopup> createState() =>
      _BusinessReportBottomPopupState();
}

class _BusinessReportBottomPopupState extends State<BusinessReportBottomPopup> {
  late Future<Map<String, dynamic>> _businessReportFuture;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _businessReportFuture = _fetchBusinessReportData();
  }

  Future<Map<String, dynamic>> _fetchBusinessReportData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = '';
        });
      }

      // --- compute today's date in yyyy-MM-dd format (device local timezone) ---
      final today = DateTime.now();
      final todayStr = DateFormat('yyyy-MM-dd').format(today);
      debugPrint("📅 Fetching Business Report for date: $todayStr");

      final body = {
        "type": "115",
        "cid": widget.cid,
        "lt": widget.lt,
        "ln": widget.ln,
        "device_id": widget.deviceId,
        "led_id": widget.ledId,
        "date": todayStr,
      };

      debugPrint("📊 BUSINESS REPORT API 115 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint(
        "📊 BUSINESS REPORT RESPONSE ===> ${data['data']?.length ?? 0} agents",
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (data["error"] == false) {
        return {
          "success": true,
          "data": data["data"] ?? [],
          "overall_total": data["overall_total"] ?? 0,
          "message": data["message"] ?? "Business report fetched successfully",
        };
      } else {
        return {
          "success": false,
          "data": [],
          "overall_total": 0,
          "error": data["message"] ?? "Failed to fetch business report",
        };
      }
    } catch (e) {
      debugPrint("❌ Business Report API error: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
      return {
        "success": false,
        "data": [],
        "overall_total": 0,
        "error": e.toString(),
      };
    }
  }

  void _refreshData() {
    setState(() {
      _businessReportFuture = _fetchBusinessReportData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Business Report",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff1A237E),
                  ),
                ),
              ),
              IconButton(
                onPressed: _refreshData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A237E)),
                tooltip: "Refresh",
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Color(0xff1A237E)),
                    const SizedBox(height: 16),
                    Text(
                      "Loading Business Report...",
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Failed to Load Business Report",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _refreshData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff1A237E),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        "Try Again",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _businessReportFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A237E),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Data Loading Error",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _refreshData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff1A237E),
                            ),
                            child: const Text(
                              "Retry",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                final List<dynamic> agents = data["data"] ?? [];
                final overallTotal = data["overall_total"] ?? 0;

                final filteredAgents = agents.where((agent) {
                  final total = agent["combined_total"] ?? 0;
                  return total > 0;
                }).toList();

                filteredAgents.sort((a, b) {
                  final totalA = a["combined_total"] ?? 0;
                  final totalB = b["combined_total"] ?? 0;
                  return totalB.compareTo(totalA);
                });

                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xff1A237E),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              "Overall Business Summary",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "₹${_formatNumber(overallTotal)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${filteredAgents.length} Active Agents",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const Text(
                                "Agent Performance",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff1A237E),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ...filteredAgents
                                  .map((agent) => _buildAgentCard(agent))
                                  .toList(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildAgentCard(Map<String, dynamic> agent) {
    final agentName = agent["agent_name"]?.toString() ?? "Unknown";
    final ledId = agent["led_id"]?.toString() ?? "";
    final chitTotal = agent["chit"]?["total"] ?? 0;
    final loanTotal = agent["loan"]?["total"] ?? 0;
    final combinedTotal = agent["combined_total"] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agentName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff1A237E),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  "ID: $ledId",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildAmountColumn("Chit", chitTotal),
                _buildAmountColumn("Loan", loanTotal),
                _buildAmountColumn("Total", combinedTotal, isTotal: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountColumn(String label, int amount, {bool isTotal = false}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          "₹${_formatNumber(amount)}",
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isTotal ? const Color(0xff1A237E) : Colors.green,
          ),
        ),
      ],
    );
  }

  String _formatNumber(int number) {
    if (number >= 10000000) {
      return '${(number / 10000000).toStringAsFixed(1)}Cr';
    } else if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(1)}L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}

// ===============================================================
// BRANCH REPORT BOTTOM POPUP
// ===============================================================
class BranchReportBottomPopup extends StatefulWidget {
  final String userToken;
  final String deviceId;
  final String lt;
  final String ln;
  final String cid;
  final String uid;

  const BranchReportBottomPopup({
    super.key,
    required this.userToken,
    required this.deviceId,
    required this.lt,
    required this.ln,
    required this.cid,
    required this.uid,
  });

  @override
  State<BranchReportBottomPopup> createState() =>
      _BranchReportBottomPopupState();
}

class _BranchReportBottomPopupState extends State<BranchReportBottomPopup> {
  late Future<Map<String, dynamic>> _branchReportFuture;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _branchReportFuture = _fetchBranchReportData();
  }

  Future<Map<String, dynamic>> _fetchBranchReportData() async {
    try {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = '';
        });
      }

      final body = {
        "type": "111",
        "cid": widget.cid,
        "lt": widget.lt,
        "ln": widget.ln,
        "device_id": widget.deviceId,
      };

      debugPrint("🏢 BRANCH REPORT API 111 CALL ===> $body");

      final response = await http.post(
        Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
        body: body,
      );

      if (response.statusCode != 200) {
        throw Exception("HTTP ${response.statusCode}: ${response.body}");
      }

      final data = jsonDecode(response.body);
      debugPrint("🏢 BRANCH REPORT RESPONSE ===> $data");

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      if (data["success"] == true || data["error"] == false) {
        return {
          "success": true,
          "data": data["data"] ?? [],
          "cid": data["cid"] ?? widget.cid,
          "message": "Branch report fetched successfully",
        };
      } else {
        return {
          "success": false,
          "data": [],
          "cid": widget.cid,
          "error": data["message"] ?? "Failed to fetch branch report",
        };
      }
    } catch (e) {
      debugPrint("❌ Branch Report API error: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
      return {
        "success": false,
        "data": [],
        "cid": widget.cid,
        "error": e.toString(),
      };
    }
  }

  void _refreshData() {
    setState(() {
      _branchReportFuture = _fetchBranchReportData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Branch Report",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff1A237E),
                  ),
                ),
              ),
              IconButton(
                onPressed: _refreshData,
                icon: const Icon(Icons.refresh, color: Color(0xff1A237E)),
                tooltip: "Refresh",
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(color: Color(0xff1A237E)),
                    const SizedBox(height: 16),
                    Text(
                      "Loading Branch Report...",
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Failed to Load Branch Report",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _refreshData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff1A237E),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        "Try Again",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            FutureBuilder<Map<String, dynamic>>(
              future: _branchReportFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xff1A237E),
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: Colors.red,
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Data Loading Error",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _refreshData,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xff1A237E),
                            ),
                            child: const Text(
                              "Retry",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final data = snapshot.data!;
                final List<dynamic> branches = data["data"] ?? [];
                final cid = data["cid"] ?? widget.cid;

                // Sort branches by total_amount in descending order
                final sortedBranches = List.from(branches);
                sortedBranches.sort((a, b) {
                  final amountA = a["total_amount"] ?? 0;
                  final amountB = b["total_amount"] ?? 0;
                  return amountB.compareTo(amountA);
                });

                // Calculate total amount
                final int totalAmount = sortedBranches.fold<int>(
                  0,
                  (sum, branch) => sum + ((branch["total_amount"] ?? 0) as int),
                );

                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xff1A237E),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              "Branch Summary",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "₹${_formatNumber(totalAmount)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "${sortedBranches.length} Branches • CID: $cid",
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              const Text(
                                "Branch Performance",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xff1A237E),
                                ),
                              ),
                              const SizedBox(height: 16),
                              ...sortedBranches
                                  .map((branch) => _buildBranchCard(branch))
                                  .toList(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBranchCard(Map<String, dynamic> branch) {
    final branchId = branch["bid"]?.toString() ?? "N/A";
    final branchName = branch["bname"]?.toString() ?? "Branch $branchId";
    final totalAmount = branch["total_amount"] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          // Branch ID
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xff1A237E),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                branchId,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Branch Name
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branchName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff1A237E),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  "Branch ID: $branchId",
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),

          // Amount
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${_formatNumber(totalAmount)}",
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff1A237E),
                  ),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 2),
                Text(
                  _getAmountInWords(totalAmount),
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                  textAlign: TextAlign.right,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    if (number >= 10000000) {
      return '${(number / 10000000).toStringAsFixed(2)}Cr';
    } else if (number >= 100000) {
      return '${(number / 100000).toStringAsFixed(2)}L';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(2)}K';
    }
    return number.toString();
  }

  String _getAmountInWords(int amount) {
    if (amount >= 10000000) {
      return '${(amount / 10000000).toStringAsFixed(2)} Crore';
    } else if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(2)} Lakh';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(2)} Thousand';
    }
    return '$amount';
  }
}

// ===============================================================
// CHART PAINTERS
// ===============================================================
class VerticalDottedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1;

    final segments = 5;
    for (int i = 0; i <= segments; i++) {
      final x = size.width * (i / segments);
      const dashHeight = 4.0;
      const dashSpace = 4.0;
      double y = 0;
      while (y < size.height) {
        canvas.drawLine(Offset(x, y), Offset(x, y + dashHeight), paint);
        y += dashHeight + dashSpace;
      }
    }

    final baseline = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      baseline,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
