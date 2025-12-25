// import 'dart:convert';
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:microfinsoft_flutter/models/dashboard_models.dart';
// import 'package:microfinsoft_flutter/staff/menu_screens/HOME/staffdashboard.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:device_info_plus/device_info_plus.dart';
// import 'package:geolocator/geolocator.dart';


// class DashboardApiService {
//   // -------------------------
//   // COMPANY SWITCH API
//   // -------------------------
//   Future<List<CompanyModel>> fetchCompanies({
//     required String uid,
//     required String cid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//   }) async {
//     try {
//       final body = {
//         "type": "112",
//         "uid": uid,
//         "cid": cid,
//         "device_id": deviceId,
//         "lt": lt,
//         "ln": ln,
//       };

//       debugPrint("🔄 COMPANY SWITCH API 112 CALL ===> $body");

//       final response = await http.post(
//         Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
//         body: body,
//       );

//       final data = jsonDecode(response.body);
//       debugPrint("🔄 COMPANY SWITCH RESPONSE ===> $data");

//       if (data["error"] == false && data["company_map"] != null) {
//         final List list = data["company_map"];
//         return list.map((e) => CompanyModel.fromJson(e)).toList();
//       } else {
//         return [];
//       }
//     } catch (e) {
//       debugPrint("Company API Error: $e");
//       return [];
//     }
//   }

//   // -------------------------
//   // DASHBOARD OVERALL DATA (type:109)
//   // -------------------------
//   Future<DashboardData> fetchDashboardData({
//     required String cid,
//     required String uid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//   }) async {
//     try {
//       final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

//       final now = DateTime.now();
//       final todayDate =
//           "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

//       final body = {
//         "type": "109",
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "cid": cid,
//         "uid": uid,
//         "date": todayDate,
//       };

//       debugPrint("DASHBOARD OVERALL API CALL ===> $body");

//       final response = await http.post(
//         url,
//         body: body,
//         headers: {
//           'Content-Type': 'application/x-www-form-urlencoded',
//         },
//       ).timeout(const Duration(seconds: 30));

//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         debugPrint("DASHBOARD OVERALL RESPONSE ===> $data");

//         return _parseDashboardData(data);
//       } else {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }
//     } catch (e) {
//       debugPrint("Error loading dashboard data: $e");
//       return DashboardData.withDefaults();
//     }
//   }

//   DashboardData _parseDashboardData(Map<String, dynamic> data) {
//     if (data["status"] == true) {
//       final chitReceipt = data["chit_receipt"] ?? {};
//       final loanReceipt = data["loan_receipt"] ?? {};
//       final enrollData = data["enroll_data"] ?? {};
//       final totalReceipt = data["total_receipt"] ?? {};

//       return DashboardData(
//         chitReceiptCount: _safeParseInt(chitReceipt["total_member"]),
//         chitTotalAmount: _safeParseInt(chitReceipt["total_amount"]),
//         loanReceiptCount: _safeParseInt(loanReceipt["total_member"]),
//         loanTotalAmount: _safeParseInt(loanReceipt["total_amount"]),
//         enrollmentCount: _safeParseInt(enrollData["total_member"]),
//         enrollmentTotalAmount: _safeParseInt(enrollData["total_amount"]),
//         totalReceiptCount: _safeParseInt(totalReceipt["total_member"]),
//         totalReceiptAmount: _safeParseInt(totalReceipt["total_amount"]),
//       );
//     } else {
//       final chitReceipt = data["chit_receipt"] ?? {};
//       final loanReceipt = data["loan_receipt"] ?? {};
//       final enrollData = data["enroll_data"] ?? {};
//       final totalReceipt = data["total_receipt"] ?? {};

//       return DashboardData(
//         chitReceiptCount: _safeParseInt(chitReceipt["total_member"]),
//         chitTotalAmount: _safeParseInt(chitReceipt["total_amount"]),
//         loanReceiptCount: _safeParseInt(loanReceipt["total_member"]),
//         loanTotalAmount: _safeParseInt(loanReceipt["total_amount"]),
//         enrollmentCount: _safeParseInt(enrollData["total_member"]),
//         enrollmentTotalAmount: _safeParseInt(enrollData["total_amount"]),
//         totalReceiptCount: _safeParseInt(totalReceipt["total_member"]),
//         totalReceiptAmount: _safeParseInt(totalReceipt["total_amount"]),
//       );
//     }
//   }

//   int _safeParseInt(dynamic value) {
//     if (value == null) return 0;
//     if (value is int) return value;
//     if (value is String) {
//       return int.tryParse(value) ?? 0;
//     }
//     if (value is double) return value.toInt();
//     return 0;
//   }

//   // -------------------------
//   // BUSINESS REPORT API (type:115)
//   // -------------------------
//   Future<BusinessReportData> fetchBusinessReport({
//     required String cid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//     required String ledId,
//   }) async {
//     try {
//       final body = {
//         "type": "115",
//         "cid": cid,
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "led_id": ledId,
//       };

//       debugPrint("📊 BUSINESS REPORT API 115 CALL ===> $body");

//       final response = await http.post(
//         Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
//         body: body,
//       );

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("📊 BUSINESS REPORT RESPONSE ===> ${data['data']?.length ?? 0} agents");

//       if (data["error"] == false) {
//         return BusinessReportData(
//           data: data["data"] ?? [],
//           overallTotal: data["overall_total"] ?? 0,
//           error: "",
//           success: true,
//         );
//       } else {
//         return BusinessReportData(
//           data: [],
//           overallTotal: 0,
//           error: data["message"] ?? "Failed to fetch business report",
//           success: false,
//         );
//       }
//     } catch (e) {
//       debugPrint("❌ Business Report API error: $e");
//       return BusinessReportData(
//         data: [],
//         overallTotal: 0,
//         error: e.toString(),
//         success: false,
//       );
//     }
//   }

//   // -------------------------
//   // BRANCH REPORT API (type:111)
//   // -------------------------
//   Future<BranchReportData> fetchBranchReport({
//     required String cid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//   }) async {
//     try {
//       final body = {
//         "type": "111",
//         "cid": cid,
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//       };

//       debugPrint("🏢 BRANCH REPORT API 111 CALL ===> $body");

//       final response = await http.post(
//         Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
//         body: body,
//       );

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("🏢 BRANCH REPORT RESPONSE ===> $data");

//       if (data["success"] == true || data["error"] == false) {
//         final branchData = data["data"] ?? [];
//         debugPrint("✅ Branch report data loaded: ${branchData.length} branches");
        
//         return BranchReportData(
//           data: branchData,
//           cid: cid,
//           error: "",
//           success: true,
//         );
//       } else {
//         return BranchReportData(
//           data: [],
//           cid: cid,
//           error: data["message"] ?? "Failed to fetch branch report",
//           success: false,
//         );
//       }
//     } catch (e) {
//       debugPrint("❌ Branch Report API error: $e");
//       return BranchReportData(
//         data: [],
//         cid: cid,
//         error: e.toString(),
//         success: false,
//       );
//     }
//   }

//   // -------------------------
//   // TOKEN CHECK API (type:4)
//   // -------------------------
//   Future<TokenStatus> checkTokenStatus({
//     required String token,
//     required String uid,
//     required String cid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//   }) async {
//     try {
//       final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

//       final body = {
//         "type": "4",
//         "token": token,
//         "device_id": deviceId,
//         "lt": lt,
//         "ln": ln,
//         "cid": cid,
//         "uid": uid,
//       };

//       debugPrint("🔄 TOKEN CHECK API CALL ===> $body");

//       final response = await http.post(url, body: body).timeout(const Duration(seconds: 30));
      
//       if (response.statusCode != 200) {
//         return TokenStatus(
//           error: "HTTP ${response.statusCode}",
//           isActive: false,
//           message: "HTTP Error",
//         );
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("🔄 TOKEN CHECK RESPONSE ===> $data");

//       final bool hasError = data["error"] == true;
//       final String status = (data["status"] ?? "").toString().toLowerCase();
//       final String errorMsg = (data["error_msg"] ?? "").toString();

//       debugPrint("📊 Token Check Result - Error: $hasError, Status: $status, ErrorMsg: $errorMsg");

//       return TokenStatus(
//         error: errorMsg,
//         isActive: status == "active",
//         message: data["message"] ?? "",
//         requiresAttendance: errorMsg.toLowerCase().contains("attendance") && 
//                           errorMsg.toLowerCase().contains("approval"),
//       );
//     } catch (e) {
//       debugPrint("❌ Token check error: $e");
//       return TokenStatus(
//         error: e.toString(),
//         isActive: false,
//         message: "Network error",
//       );
//     }
//   }

//   // -------------------------
//   // COMPANY SWITCH API
//   // -------------------------
//   Future<CompanySwitchResponse> switchCompany({
//     required String newCid,
//     required String uid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//   }) async {
//     try {
//       final body = {
//         "type": "112",
//         "cid": newCid,
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "uid": uid,
//       };

//       debugPrint("🔄 COMPANY SWITCH API CALL ===> $body");

//       final response = await http.post(
//         Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
//         body: body,
//       );

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("🔄 COMPANY SWITCH RESPONSE ===> $data");

//       if (data["error"] == false) {
//         final companyMap = data["company_map"] as List?;
//         if (companyMap != null && companyMap.isNotEmpty) {
//           final targetCompany = companyMap.firstWhere(
//             (company) => company["cid"]?.toString() == newCid,
//             orElse: () => companyMap.first,
//           );

//           final comData = targetCompany["com_data"] ?? {};
//           final userData = targetCompany["user"] ?? {};

//           return CompanySwitchResponse(
//             success: true,
//             comData: comData,
//             userData: userData,
//             message: "Company switched successfully",
//           );
//         } else {
//           return CompanySwitchResponse(
//             success: false,
//             message: "No company data found in response",
//           );
//         }
//       } else {
//         return CompanySwitchResponse(
//           success: false,
//           message: data["error_msg"] ?? "Failed to switch company",
//         );
//       }
//     } catch (e) {
//       debugPrint("❌ Company switch API error: $e");
//       return CompanySwitchResponse(
//         success: false,
//         message: e.toString(),
//       );
//     }
//   }

//   // -------------------------
//   // ENROLLMENT DATA API (type:108)
//   // -------------------------
//   Future<EnrollmentData> fetchEnrollmentData({
//     required String cid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//     required String ledId,
//     required String date,
//   }) async {
//     try {
//       final body = {
//         "type": "108",
//         "cid": cid,
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "led_id": ledId,
//         "date": date,
//       };

//       debugPrint("📦 ENROLLMENT API 108 CALL ===> $body");

//       final response = await http.post(
//         Uri.parse("https://chitsoft.in/wapp/api/chit_api/"),
//         body: body,
//       );

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final responseBody = response.body;
//       final data = jsonDecode(responseBody);

//       if (data["status"] == "success" || data["error"] == false) {
//         return EnrollmentData(
//           success: true,
//           totalAmount: int.tryParse(data["total_amount"].toString()) ?? 0,
//           records: data["records"] ?? [],
//           sdate: data["sdate"] ?? date,
//           edate: data["edate"] ?? date,
//           error: "",
//         );
//       } else {
//         return EnrollmentData(
//           success: false,
//           totalAmount: 0,
//           records: [],
//           sdate: date,
//           edate: date,
//           error: data["error_msg"] ?? "Unknown error",
//         );
//       }
//     } catch (e) {
//       debugPrint("❌ ENROLLMENT API ERROR: $e");
//       return EnrollmentData(
//         success: false,
//         totalAmount: 0,
//         records: [],
//         sdate: date,
//         edate: date,
//         error: e.toString(),
//       );
//     }
//   }

//   // -------------------------
//   // CHIT DETAILS API (type:106)
//   // -------------------------
//   Future<ChitDetailsData> fetchChitDetails({
//     required String cid,
//     required String uid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//     required String date,
//   }) async {
//     try {
//       final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

//       final body = {
//         "type": "106",
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "cid": cid,
//         "uid": uid,
//         "date": date,
//       };

//       debugPrint("CHIT RECEIPT API CALL ===> $body");

//       final response = await http.post(url, body: body);

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("CHIT RECEIPT RESPONSE ===> $data");

//       if (data["status"] == true) {
//         final int totalAmount = (data["total_amount"] is int)
//             ? data["total_amount"]
//             : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

//         return ChitDetailsData(
//           success: true,
//           totalAmount: totalAmount,
//           data: data["data"] ?? [],
//           message: data["message"] ?? "Data fetched successfully",
//         );
//       } else {
//         final int totalAmount = (data["total_amount"] is int)
//             ? data["total_amount"]
//             : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

//         return ChitDetailsData(
//           success: true,
//           totalAmount: totalAmount,
//           data: data["data"] ?? [],
//           message: data["error_msg"] ?? data["message"] ?? "Data available",
//         );
//       }
//     } catch (e) {
//       debugPrint("Chit receipt API error: $e");
//       return ChitDetailsData(
//         success: false,
//         message: "Network error: $e",
//         totalAmount: 0,
//         data: [],
//       );
//     }
//   }

//   // -------------------------
//   // LOAN DETAILS API (type:107)
//   // -------------------------
//   Future<LoanDetailsData> fetchLoanDetails({
//     required String cid,
//     required String uid,
//     required String deviceId,
//     required String lt,
//     required String ln,
//     required String date,
//   }) async {
//     try {
//       final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");

//       final body = {
//         "type": "107",
//         "lt": lt,
//         "ln": ln,
//         "device_id": deviceId,
//         "cid": cid,
//         "uid": uid,
//         "date": date,
//       };

//       debugPrint("LOAN RECEIPT API CALL ===> $body");

//       final response = await http.post(url, body: body);

//       if (response.statusCode != 200) {
//         throw Exception("HTTP ${response.statusCode}: ${response.body}");
//       }

//       final data = jsonDecode(response.body);
//       debugPrint("LOAN RECEIPT RESPONSE ===> $data");

//       if (data["status"] == true) {
//         final int totalAmount = (data["total_amount"] is int)
//             ? data["total_amount"]
//             : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

//         return LoanDetailsData(
//           success: true,
//           totalAmount: totalAmount,
//           data: data["data"] ?? [],
//           message: data["message"] ?? "Loan data fetched successfully",
//         );
//       } else {
//         final int totalAmount = (data["total_amount"] is int)
//             ? data["total_amount"]
//             : int.tryParse((data["total_amount"] ?? "0").toString()) ?? 0;

//         return LoanDetailsData(
//           success: true,
//           totalAmount: totalAmount,
//           data: data["data"] ?? [],
//           message: data["error_msg"] ?? data["message"] ?? "Data available",
//         );
//       }
//     } catch (e) {
//       debugPrint("Loan receipt API error: $e");
//       return LoanDetailsData(
//         success: false,
//         message: "Network error: $e",
//         totalAmount: 0,
//         data: [],
//       );
//     }
//   }
// }