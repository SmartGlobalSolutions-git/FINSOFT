// // COMPANY MODEL
// class CompanyModel {
//   final String cid;
//   final String uid;
//   final String ledId;
//   final String defAcc;
//   final String companyName;

//   CompanyModel({
//     required this.cid,
//     required this.uid,
//     required this.ledId,
//     required this.defAcc,
//     required this.companyName,
//   });

//   factory CompanyModel.fromJson(Map<String, dynamic> json) {
//     return CompanyModel(
//       cid: json['cid'].toString(),
//       uid: json['uid'].toString(),
//       ledId: json['led_id'].toString(),
//       defAcc: json['def_acc'].toString(),
//       companyName: json['company_name'].toString(),
//     );
//   }
// }

// // DASHBOARD DATA MODEL
// class DashboardData {
//   final int chitReceiptCount;
//   final int chitTotalAmount;
//   final int loanReceiptCount;
//   final int loanTotalAmount;
//   final int enrollmentCount;
//   final int enrollmentTotalAmount;
//   final int totalReceiptCount;
//   final int totalReceiptAmount;

//   DashboardData({
//     required this.chitReceiptCount,
//     required this.chitTotalAmount,
//     required this.loanReceiptCount,
//     required this.loanTotalAmount,
//     required this.enrollmentCount,
//     required this.enrollmentTotalAmount,
//     required this.totalReceiptCount,
//     required this.totalReceiptAmount,
//   });

//   factory DashboardData.withDefaults() {
//     return DashboardData(
//       chitReceiptCount: 0,
//       chitTotalAmount: 0,
//       loanReceiptCount: 0,
//       loanTotalAmount: 0,
//       enrollmentCount: 0,
//       enrollmentTotalAmount: 0,
//       totalReceiptCount: 0,
//       totalReceiptAmount: 0,
//     );
//   }
// }

// // BUSINESS REPORT MODEL
// class BusinessReportData {
//   final List<dynamic> data;
//   final int overallTotal;
//   final String error;
//   final bool success;

//   BusinessReportData({
//     required this.data,
//     required this.overallTotal,
//     required this.error,
//     required this.success,
//   });
// }

// // BRANCH REPORT MODEL
// class BranchReportData {
//   final List<dynamic> data;
//   final String cid;
//   final String error;
//   final bool success;

//   BranchReportData({
//     required this.data,
//     required this.cid,
//     required this.error,
//     required this.success,
//   });
// }

// // TOKEN STATUS MODEL
// class TokenStatus {
//   final String error;
//   final bool isActive;
//   final String message;
//   final bool requiresAttendance;

//   TokenStatus({
//     required this.error,
//     required this.isActive,
//     required this.message,
//     this.requiresAttendance = false,
//   });
// }

// // COMPANY SWITCH RESPONSE MODEL
// class CompanySwitchResponse {
//   final bool success;
//   final Map<String, dynamic>? comData;
//   final Map<String, dynamic>? userData;
//   final String message;

//   CompanySwitchResponse({
//     required this.success,
//     this.comData,
//     this.userData,
//     required this.message,
//   });
// }

// // ENROLLMENT DATA MODEL
// class EnrollmentData {
//   final bool success;
//   final int totalAmount;
//   final List<dynamic> records;
//   final String sdate;
//   final String edate;
//   final String error;

//   EnrollmentData({
//     required this.success,
//     required this.totalAmount,
//     required this.records,
//     required this.sdate,
//     required this.edate,
//     required this.error,
//   });
// }

// // CHIT DETAILS MODEL
// class ChitDetailsData {
//   final bool success;
//   final int totalAmount;
//   final List<dynamic> data;
//   final String message;

//   ChitDetailsData({
//     required this.success,
//     required this.totalAmount,
//     required this.data,
//     required this.message,
//   });
// }

// // LOAN DETAILS MODEL
// class LoanDetailsData {
//   final bool success;
//   final int totalAmount;
//   final List<dynamic> data;
//   final String message;

//   LoanDetailsData({
//     required this.success,
//     required this.totalAmount,
//     required this.data,
//     required this.message,
//   });
// }

// // AGENT PERFORMANCE MODEL
// class AgentPerformance {
//   final String agentName;
//   final String ledId;
//   final int chitTotal;
//   final int loanTotal;
//   final int combinedTotal;

//   AgentPerformance({
//     required this.agentName,
//     required this.ledId,
//     required this.chitTotal,
//     required this.loanTotal,
//     required this.combinedTotal,
//   });
// }

// // BRANCH PERFORMANCE MODEL
// class BranchPerformance {
//   final String branchId;
//   final String branchName;
//   final int totalAmount;

//   BranchPerformance({
//     required this.branchId,
//     required this.branchName,
//     required this.totalAmount,
//   });
// }