import 'dart:convert';
import 'dart:math';
import 'package:microfinsoft_flutter/staff/menu_screens/ENROLLEMENT/document_upload';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/Verificationstatus.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/verificationlist.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/ENROLLEMENT/create_loanid.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/ENROLLEMENT/enrollmentscreen.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/ENROLLEMENT/newcustomer.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/HOME/attendanceapprove.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/HOME/staffdashboard.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/viewchit.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/viewloan.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/loancollectionreport1.dart';
//import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/rootaudit.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/customerreport.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/loanoverdue.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/groupoutstanding.dart';
//import 'package:microfinsoft_flutter/staff/menu_screens/REPORT/tempidreport1.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/new_lead.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/document_verification.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/verification.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/VIEW&STATEMENT/loanstatement.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/VIEW&STATEMENT/ministatement.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/VIEW&STATEMENT/passbookcheck.dart' hide LedgerView;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';
import 'loginscreen.dart';
import 'menu_screens/BALANCE/Loanbalance.dart';
import 'menu_screens/BALANCE/group_balance.dart';
import 'menu_screens/BALANCE/customerbalance.dart';
import 'menu_screens/ENROLLEMENT/groupassign.dart';
import 'menu_screens/HOME/attendance.dart';
import 'menu_screens/OTHERS/printer_setup.dart';
import 'menu_screens/OTHERS/settings.dart';
import 'menu_screens/RECEPIT/chitrecepitscreen1.dart';
import 'menu_screens/RECEPIT/loanrecepitscreen1.dart';
// import 'menu_screens/REPORT/chitcollectionreport1.dart';
import 'menu_screens/Expenses/expenses.dart';
import 'menu_screens/VIEW&STATEMENT/Loanrepayment.dart';
import 'menu_screens/VIEW&STATEMENT/ledgerview.dart';

class DrawerScreen extends StatefulWidget {
  final String userName;
  final String userMobile;
  final String userToken;
  final String userCid;
  final String userId;

  const DrawerScreen({
    super.key,
    required this.userName,
    required this.userMobile,
    required this.userToken,
    required this.userCid,
    required this.userId,
  });

  @override
  State<DrawerScreen> createState() => _DrawerScreenState();
}

class _DrawerScreenState extends State<DrawerScreen> {
  late double screenWidth; // <--- ADD THIS

  final Color primaryColor = const Color.fromARGB(255, 219, 11, 226);
  final Color secondaryColor = const Color(0xFF3949AB);
  final Color accentColor = const Color(0xFF5C6BC0);
  final Color backgroundColor = const Color(0xFFF5F7FF);
  final _storage = const FlutterSecureStorage();

  String storedToken = '';
  String storedName = '';
  String storedUid = '';
  String storedMobile = '';
  String storedCid = '';
  String deviceId = '';
  String lt = '';
  String ln = '';

  // Track expanded/collapsed state for each section
  final Map<String, bool> _sectionExpanded = {
    'HOME': false, // Keep HOME expanded by default
    'RECEIPT': false,
    'VIEW & STATEMENT': false,
    'BALANCE': false,
    'ENROLLMENT': false,
    'REPORTS': false,
    'OTHERS': false,
  };

  @override
  void initState() {
    super.initState();
    _loadStoredUserData();
    _getDeviceId();
  }

  Future<void> _loadStoredUserData() async {
    try {
      setState(() {
        storedToken = widget.userToken;
        storedName = widget.userName;
        storedUid = widget.userId;
        storedMobile = widget.userMobile;
        storedCid = widget.userCid;
      });

      final userJson = await _storage.read(key: 'user_data');
      if (userJson != null) {
        final user = jsonDecode(userJson);
        setState(() {
          lt = user['lt'] ?? '';
          ln = user['ln'] ?? '';
        });
      }
    } catch (e) {
      debugPrint("Error reading stored user data: $e");
    }
  }

  Future<void> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    try {
      if (Theme.of(context).platform == TargetPlatform.android) {
        final androidInfo = await deviceInfo.androidInfo;
        setState(() {
          deviceId = androidInfo.id ?? '';
        });
      } else {
        final iosInfo = await deviceInfo.iosInfo;
        setState(() {
          deviceId = iosInfo.identifierForVendor ?? '';
        });
      }
    } catch (e) {
      debugPrint("Error getting device ID: $e");
    }
  }

  Future<void> _logoutApiCall() async {
    final url = Uri.parse('https://finsoft.ai.in/wapp/api/mobile/');
    try {
      var request = http.MultipartRequest('POST', url);
      request.fields['type'] = '133';
      request.fields['lt'] = lt.isNotEmpty ? lt : '12345';
      request.fields['ln'] = ln.isNotEmpty ? ln : '12345';
      request.fields['device_id'] = deviceId.isNotEmpty ? deviceId : '12345';
      request.fields['token'] = storedToken;
      request.fields['cid'] = storedCid.isNotEmpty ? storedCid : '98387658';

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        if (data['error'] == "false") {
          await _storage.delete(key: 'user_data');
          if (mounted) {
            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }
        } else {
          _showErrorDialog("Logout failed: ${data['error_msg']}");
        }
      } else {
        _showErrorDialog("Server error: ${response.statusCode}");
      }
    } catch (e) {
      _showErrorDialog("Network error: $e");
    }
  }

  void _showErrorDialog(String message) {
    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Error',
            style: GoogleFonts.nunito(
              color: Colors.red[700],
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            message,
            style: GoogleFonts.nunito(
              color: Colors.grey[800],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'OK',
                style: GoogleFonts.nunito(
                  color: primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  double fontSize(double value, double screenWidth) =>
      value * (screenWidth / 390);

  double iconSize(double value, double screenWidth) =>
      value * (screenWidth / 390);

  // Define different colors for each section
  final Map<String, Color> sectionColors = {
    'HOME': const Color(0xFF2196F3), // Blue
    'RECEIPT': const Color(0xFF4CAF50), // Green
    'VIEW & STATEMENT': const Color(0xFF9C27B0), // Purple
    'BALANCE': const Color(0xFFFF9800), // Orange
    'ENROLLMENT': const Color(0xFFE91E63), // Pink
    'REPORTS': const Color(0xFF00BCD4), // Cyan
    'OTHERS': const Color(0xFF795548), // Brown
    
  };

  Color getSectionColor(String section) {
    return sectionColors[section.toUpperCase()] ?? primaryColor;
  }

  // Function to toggle section expansion
  void _toggleSection(String section) {
    setState(() {
      _sectionExpanded[section] = !(_sectionExpanded[section] ?? false);
    });
  }

  Widget menuRow(IconData icon, String label, Widget? page,
      {bool isLogout = false, String section = ''}) {
    final sectionColor = getSectionColor(section);
    
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: fontSize(12, screenWidth),
        vertical: fontSize(3, screenWidth),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (isLogout) {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  content: Padding(
                    padding: EdgeInsets.all(fontSize(10, screenWidth)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.logout_rounded,
                          size: fontSize(48, screenWidth),
                          color: Colors.red[400],
                        ),
                        SizedBox(height: fontSize(16, screenWidth)),
                        Text(
                          "Logout",
                          style: GoogleFonts.nunito(
                            fontSize: fontSize(20, screenWidth),
                            fontWeight: FontWeight.w800,
                            color: Colors.grey[800],
                          ),
                        ),
                        SizedBox(height: fontSize(8, screenWidth)),
                        Text(
                          "Are you sure you want to logout?",
                           textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: fontSize(14, screenWidth),
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(height: fontSize(24, screenWidth)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.grey[600],
                                  side: BorderSide(color: Colors.grey[300]!),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    vertical: fontSize(12, screenWidth),
                                  ),
                                ),
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: Text(
                                  "Cancel",
                                  style: GoogleFonts.nunito(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: fontSize(12, screenWidth)),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red[400],
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    vertical: fontSize(12, screenWidth),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  _logoutApiCall();
                                },
                                child: Text(
                                  "Logout",
                                  style: GoogleFonts.nunito(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            } else {
              Navigator.pop(context);
              if (page != null) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => page));
              }
            }
          },
          borderRadius: BorderRadius.circular(12),
          splashColor: sectionColor.withOpacity(0.1),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: fontSize(12, screenWidth),
              horizontal: fontSize(16, screenWidth),
            ),
            child: Row(
              children: [
                Container(
                  width: fontSize(40, screenWidth),
                  height: fontSize(40, screenWidth),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        sectionColor.withOpacity(0.9),
                        sectionColor.withOpacity(0.7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: sectionColor.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: iconSize(22, screenWidth),
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: fontSize(16, screenWidth)),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.nunito(
                      fontSize: fontSize(16, screenWidth),
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                ),
                if (!isLogout)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: fontSize(16, screenWidth),
                    color: Colors.grey[400],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapsibleSection({
  required String title,
  required List<Widget> menuItems,
}) {
  final sectionColor = getSectionColor(title);
  final isExpanded = _sectionExpanded[title] ?? false;

  return Container(
  margin: EdgeInsets.only(
    top: fontSize(12, screenWidth),
    bottom: fontSize(6, screenWidth),
  ),
  decoration: BoxDecoration(
    border: Border(
      left: BorderSide(
        color: isExpanded ? sectionColor : Colors.transparent,
        width: 4,
      ),
    ),
  ),
  child: Column(
    children: [
      GestureDetector(
        onTap: () => _toggleSection(title),
        child: Container(
          color: Colors.white,
          padding: EdgeInsets.symmetric(
            vertical: fontSize(10, screenWidth),
            horizontal: fontSize(18, screenWidth),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: GoogleFonts.nunito(
                    fontSize: fontSize(14, screenWidth),
                    fontWeight: FontWeight.w800,
                    color: Colors.grey[800],
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Icon(
                isExpanded ? Icons.expand_less : Icons.expand_more,
                color: Colors.grey[600],
                size: fontSize(22, screenWidth),
              ),
            ],
          ),
        ),
      ),

      // MENU ROWS
      AnimatedSwitcher(
        duration: Duration(milliseconds: 250),
        child: isExpanded
            ? Column(
                children: [
                  SizedBox(height: fontSize(4, screenWidth)),
                  ...menuItems,
                  SizedBox(height: fontSize(4, screenWidth)),
                ],
              )
            : SizedBox.shrink(),
      ),
    ],
  ),
);
}


  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    screenWidth = size.width;

    return Drawer(
      width: size.width * 0.84,
      elevation: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(fontSize(20, screenWidth)),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryColor, secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: fontSize(60, screenWidth),
                    height: fontSize(60, screenWidth),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.9),
                          Colors.white.withOpacity(0.7),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.person,
                      color: primaryColor,
                      size: fontSize(30, screenWidth),
                    ),
                  ),
                  SizedBox(width: fontSize(16, screenWidth)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          storedName,
                          style: GoogleFonts.nunito(
                            fontSize: fontSize(18, screenWidth),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: fontSize(6, screenWidth)),
                        Row(
                          children: [
                            Icon(
                              Icons.phone_iphone_rounded,
                              size: fontSize(14, screenWidth),
                              color: Colors.white.withOpacity(0.9),
                            ),
                            SizedBox(width: fontSize(6, screenWidth)),
                            Expanded(
                              child: Text(
                                storedMobile.isNotEmpty 
                                  ? storedMobile
                                  : 'No phone number',
                                style: GoogleFonts.nunito(
                                  fontSize: fontSize(14, screenWidth),
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Menu Items with Collapsible Sections
            Expanded(
              child: Container(
                color: backgroundColor,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HOME Section
                      _buildCollapsibleSection(
                        title: 'HOME',
                        menuItems: [
                          menuRow(Icons.dashboard_outlined, 'Dashboard', Dashboard(
                            token: storedToken,
                            name: storedName,
                            uid: storedUid,
                            userData: null,
                            mobile: storedMobile,
                            cid: storedCid,
                          ), section: 'HOME'),
                          menuRow(Icons.calendar_today_outlined, 'Attendance', Attendance(token: '', uid: '', cid: '', name: '', mobile: '',), section: 'HOME'),
                         // menuRow(Icons.checklist_outlined, 'Attendance Approve', AttendanceApprove(), section: 'HOME'),
                        ],
                      ),

                      // RECEIPT Section
                      _buildCollapsibleSection(
                        title: 'RECEIPT',
                        menuItems: [
                          menuRow(Icons.account_balance_wallet_outlined, 'Loan Receipt',
                              const Loanrecepitscreen1(), section: 'RECEIPT'),
                          menuRow(Icons.receipt_long_outlined, 'View Loan Receipt', const ViewLoanScreen(), section: 'RECEIPT'),
                        ],
                      ),

                      // VIEW & STATEMENT Section
                      _buildCollapsibleSection(
                        title: 'VIEW & STATEMENT',
                        menuItems: [
                          menuRow(Icons.account_balance_outlined, 'Ledger View', const LedgerView(), section: 'VIEW & STATEMENT'),
                          menuRow(Icons.text_snippet_outlined, 'Loan Re-Payment Schedule', const extractreport(), section: 'VIEW & STATEMENT'),
                          menuRow(Icons.description_outlined, 'Mini Statement', MiniStatementScreen(), section: 'VIEW & STATEMENT'),
                         // menuRow(Icons.payments_outlined, 'Loan Re-Payment Schedule', passbookcheck(), section: 'VIEW & STATEMENT'),
                          menuRow(Icons.insert_drive_file_outlined, 'Loan Statement', ChitStatementScreen(), section: 'VIEW & STATEMENT'),
                          
                        ],
                      ),

                      // BALANCE Section
                      _buildCollapsibleSection(
                        title: 'BALANCE',
                        menuItems: [
                          menuRow(Icons.people_outline, 'Customer Balance', SubscriberBalance(), section: 'BALANCE'),
                          menuRow(Icons.account_balance_wallet_outlined, 'Loan Balance', ChitBalance(), section: 'BALANCE'),
                          menuRow(Icons.family_restroom_outlined, 'Group Balance', FamilyBalance(), section: 'BALANCE'),
                        ],
                      ),

                      // ENROLLMENT Section
                      _buildCollapsibleSection(
                        title: 'ENROLLMENT',
                        menuItems: [
                          menuRow(Icons.person_add_alt_outlined, 'New Customer', NewSubscriberScreen(), section: 'ENROLLMENT'),
                           menuRow(Icons.qr_code_2_outlined, 'Create Loan ID', CreateTempIDScreen(), section: 'ENROLLMENT'),
                           menuRow(
                            Icons.file_upload_outlined,
                            'Document Upload',
                            const DocumentUploadScreen(),
                            section: 'ENROLLMENT',
                          ),
                          // menuRow(Icons.groups_2_outlined, 'Group Assign', GroupAssignScreen(), section: 'ENROLLMENT'),
                         // menuRow(Icons.assignment_outlined, 'New Loan', EnrollmentHomePage(), section: 'ENROLLMENT'),
                        ],
                      ),
                       _buildCollapsibleSection(
                        title: 'Expenses',
                        menuItems: [
                          menuRow(Icons.currency_exchange_outlined, 'Expenses', ExpenseScreen(), section: 'REPORTS'),
                        
                        ],
                      ),
                      _buildCollapsibleSection(
                        title: 'Verification',
                        menuItems: [
                          menuRow(Icons.currency_exchange_outlined, 'Verification', VerificationloanScreen(), section: 'REPORTS'),
                          menuRow(Icons.currency_exchange_outlined, 'New Lead', ApplicationScreen(), section: 'REPORTS'),
                           menuRow(Icons.document_scanner_outlined, 'Document Verification', DocumentVerification(), section: 'REPORTS'),

                           menuRow(Icons.currency_exchange_outlined, 'Loan Application', VerificationScreen(), section: 'REPORTS'),
                        
                        
                        ],
                      ),

                      // REPORTS Section
                      _buildCollapsibleSection(
                        title: 'REPORTS',
                        menuItems: [
                          menuRow(Icons.show_chart_outlined, 'Loan Collection Report', const LoanCollectionReport(), section: 'REPORTS'),
                          menuRow(Icons.person_search_outlined, 'Customer Report', const SubscriberReportScreen(), section: 'REPORTS'),
                          menuRow(Icons.verified_user_outlined, 'Loan Verification Report', const Verificationlist(), section: 'REPORTS'),
                          menuRow(Icons.verified_user, ' Loan Verification Status ', const Verificationstatus(), section: 'REPORTS'),
                           menuRow(Icons.money_off_csred_outlined, ' Loan overdue Report ', const LoanOverduePage(), section: 'REPORTS'),
                           menuRow(Icons.group_outlined, ' Group Outstanding Report ', const GroupOutstandingPage(), section: 'REPORTS'),
                          //  menuRow(Icons.macro_off_outlined, ' End Due Report  ', const Verificationstatus(), section: 'REPORTS'),
                          
                        //  menuRow(Icons.numbers_outlined, 'Temp ID Report', const TempIDReportScreen(), section: 'REPORTS'),
                          // menuRow(Icons.currency_exchange_outlined, 'Expenses Report', ExpenseScreen(), section: 'REPORTS'),
                          // menuRow(Icons.verified_user_outlined, 'Verification Report', VerificationScreen(), section: 'REPORTS'),
                        //  menuRow(Icons.route_outlined, 'Root Audit', RootauditScreen(), section: 'REPORTS'),
                        ],
                      ),

                      // OTHERS Section
                      _buildCollapsibleSection(
                        title: 'OTHERS',
                        menuItems: [
                        //  menuRow(Icons.settings_outlined, 'Settings', const AppSettingsScreen(), section: 'OTHERS'),
                          menuRow(Icons.print_outlined, 'Printer Setup', PrinterSetupScreen(), section: 'OTHERS'),
                        ],
                      ),
                      
                      SizedBox(height: 50,),

                      // Logout Button (Fixed, not collapsible)
                      Container(
                        margin: EdgeInsets.all(fontSize(16, screenWidth)),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.red[400]!,
                              Colors.red[600]!,
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.red.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: menuRow(
                            Icons.logout_rounded,
                            'Logout',
                            null,
                            isLogout: true,
                            section: 'LOGOUT',
                          ),
                        ),
                      ),

                      SizedBox(height: fontSize(20, screenWidth)),
                      Center(
                        child: Text(
                          'Finsoft v1.0',
                          style: GoogleFonts.nunito(
                            fontSize: fontSize(12, screenWidth),
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      SizedBox(height: fontSize(20, screenWidth)),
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
