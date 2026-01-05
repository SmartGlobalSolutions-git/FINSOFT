import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/businessloan8_requireddocument.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BusinessAdditionalRemarksScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from ALL previous screens
  final String name;
  final String msmeNumber;
  final String contact;
  final String email;
  final String businessName;
  final String businessAddress;
  final String typeOfCollateralId;
  final String typeOfCollateralName;
  final String yearInBusiness;
  final String loanAmount;
  final String dateOfDisbursement;
  final String repaymentMode;
  final String loanAccountNumber;
  final String sanctionedAmount;
  final String interestRate;
  final String emiAmount;
  final String loanTenure;
  final String purposeOfLoan;
  final String documentsAttached;
  final String loanUtilizedPercentage;
  final String salesChange;
  final String monthlyIncome;
  final String monthlyOperatingExpenses;
  final String netMonthlyProfit;
  final String numberOfEmployees;
  final String turnover;
  final String currentEmiDate;
  final String emiIssue;
  final String emiIssueDetails;
  final String emiRegular;
  final String collateralValue;
  final String collateralChange;
  final String businessCollateralId;
  final String businessCollateralName;
  final String guarantorName;
  final String insuranceValid;

  const BusinessAdditionalRemarksScreen({
    super.key,
    this.leadId,
    this.customerMobile,
    this.customerName,
    this.customerId,
    this.cid,
    this.uid,
    this.deviceId,
    this.ln,
    this.lt,
    required this.name,
    required this.msmeNumber,
    required this.contact,
    required this.email,
    required this.businessName,
    required this.businessAddress,
    required this.typeOfCollateralId,
    required this.typeOfCollateralName,
    required this.yearInBusiness,
    required this.loanAmount,
    required this.dateOfDisbursement,
    required this.repaymentMode,
    required this.loanAccountNumber,
    required this.sanctionedAmount,
    required this.interestRate,
    required this.emiAmount,
    required this.loanTenure,
    required this.purposeOfLoan,
    required this.documentsAttached,
    required this.loanUtilizedPercentage,
    required this.salesChange,
    required this.monthlyIncome,
    required this.monthlyOperatingExpenses,
    required this.netMonthlyProfit,
    required this.numberOfEmployees,
    required this.turnover,
    required this.currentEmiDate,
    required this.emiIssue,
    required this.emiIssueDetails,
    required this.emiRegular,
    required this.collateralValue,
    required this.collateralChange,
    required this.businessCollateralId,
    required this.businessCollateralName,
    required this.guarantorName,
    required this.insuranceValid,
  });

  @override
  State<BusinessAdditionalRemarksScreen> createState() =>
      _BusinessAdditionalRemarksScreenState();
}

class _BusinessAdditionalRemarksScreenState
    extends State<BusinessAdditionalRemarksScreen> {
  String satisfaction = "High";
  
  // Controllers for text fields
  final TextEditingController feedbackController = TextEditingController();
  
  // Variables from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
         cid = prefs.get('cid')?.toString() ?? '2147219947';
      ln  = prefs.get('ln')?.toString() ?? '13';
      lt  = prefs.get('lt')?.toString() ?? '278';
      deviceId = prefs.get('device_id')?.toString() ?? '9292';
      uid = prefs.get('uid')?.toString() ?? '690';
      });
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '122';
      });
    }
  }

  Future<void> submitBusinessLoanData() async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(color: Colors.purple),
            SizedBox(width: 20),
            Text('Submitting data...'),
          ],
        ),
      ),
    );

    try {
      // Prepare the data - Using EXACT parameter names from your example
      final Map<String, String> requestBody = {
        'cid': cid!,
        'type': '165', // Business Loan Insert API type
        'ln': ln!,
        'lt': lt!,
        'device_id': deviceId!,
        'uid': uid!,
        'lead_id': widget.leadId ?? '55',
        'name': widget.name,
        'msme_number': widget.msmeNumber,
        'contact': widget.contact,
        'email': widget.email,
        'business_name': widget.businessName,
        'business_address': widget.businessAddress,
        'type_of_collateral': widget.typeOfCollateralId, // Using ID
        'year_of_business': widget.yearInBusiness,
        'loan_amount': widget.loanAmount,
        'date_of_disbursement': widget.dateOfDisbursement,
        'repayment_mode': widget.repaymentMode,
        'loan_account_number': widget.loanAccountNumber,
        'sanctioned_amount': widget.sanctionedAmount,
        'interest_rate': widget.interestRate,
        'emi_amount': widget.emiAmount,
        'loan_tenure': widget.loanTenure,
        'purpose_of_loan_usage': widget.purposeOfLoan,
        'evidence': widget.documentsAttached,
        'loan_utilized_percentage': widget.loanUtilizedPercentage,
        'business_income_after_loa': widget.salesChange == "Increase" ? "1" : widget.salesChange == "Decrease" ? "2" : "3",
        'monthly_income': widget.monthlyIncome,
        'monthly_operating_expenses': widget.monthlyOperatingExpenses,
        'net_monthly_profit': widget.netMonthlyProfit,
        'number_of_employees': widget.numberOfEmployees,
        'turnover': widget.turnover,
        'current_emi_payment_date': widget.currentEmiDate,
        'any_emi_issue': widget.emiIssue,
        'if_yes_details': widget.emiIssueDetails,
        'emi_paid_regularly': widget.emiRegular,
        'asset_value': widget.collateralValue,
        'any_changes_of_collateral': widget.collateralChange,
        'tye_colltral': widget.businessCollateralId, // Using ID for business collateral
        'guarantor_name': widget.guarantorName,
        'insurance_coverage_value': widget.insuranceValid == "Yes" ? "1" : "0",
        'feedback': feedbackController.text,
        'satisfaction_level': satisfaction == "High" ? "1" : satisfaction == "Medium" ? "2" : "3",
        'date': DateTime.now().toIso8601String().split('T').first,
      
      };

      print('🔍 Submitting business loan data...');
      
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: requestBody,
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'Accept': 'application/json',
        },
      ).timeout(Duration(seconds: 30));

      print('📡 Response Status Code: ${response.statusCode}');
      
      // Dismiss loading dialog
      Navigator.of(context).pop();

      if (response.statusCode == 200) {
        // Check if it's HTML error
        if (response.body.trim().startsWith('<')) {
          print('❌ Server returned HTML error');
          print('📄 Error Details: ${response.body}');
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Server error occurred. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        try {
          final data = json.decode(response.body);
          print('✅ Insert API Response: $data');
          
          if (data['status'] == true) {
            String message = data['message'] ?? 'Business loan application submitted successfully!';
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3),
              ),
            );
            
            // Navigate to document screen
            Future.delayed(Duration(seconds: 1), () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const VerificationScreen(),
                ),
              );
            });
          } else {
            String errorMsg = data['error_msg'] ?? data['message'] ?? 'Failed to submit application';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $errorMsg'),
                backgroundColor: Colors.red,
              ),
            );
          }
        } catch (e) {
          print('❌ JSON Parse Error: $e');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid server response'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        print('❌ HTTP Error: ${response.statusCode}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server error: ${response.statusCode}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      // Dismiss loading dialog
      Navigator.of(context).pop();
      
      print('❌ Error submitting data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Network error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // ---------- RESPONSIVE HELPERS ----------
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFDCCCF2);

    // ---------- LABEL ----------
    Widget label(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.006)),
        child: Text(
          text,
          style: TextStyle(
            fontSize: sp(0.034),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    // ---------- INPUT DECORATION ----------
    InputDecoration inputDecoration() {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.016),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: purple, width: 1.2),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // ---------- APP BAR ----------
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black, size: w(0.055)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Business Loan",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          w(0.055),
          h(0.02),
          w(0.055),
          h(0.12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ---------- HEADER ----------
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: h(0.014),
                horizontal: w(0.04),
              ),
              decoration: BoxDecoration(
                color: purple,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Additional Remarks / Complaints",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- FEEDBACK ----------
            label("Any feedback regarding the loan process or service?"),
            TextField(
              controller: feedbackController,
              maxLines: 5,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- SATISFACTION ----------
            label("Overall Satisfaction Level :"),
            Wrap(
              spacing: w(0.1),
              children: [
                _radioItem("High"),
                _radioItem("Medium"),
                _radioItem("Low"),
              ],
            ),
          ],
        ),
      ),

      // ---------- SAVE BUTTON ----------
      bottomNavigationBar: Padding(
        padding: EdgeInsets.all(w(0.05)),
        child: SizedBox(
          height: h(0.058),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: submitBusinessLoanData,
            child: Text(
              "SAVE",
              style: TextStyle(
                fontSize: sp(0.039),
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- RADIO ITEM ----------
  Widget _radioItem(String value) {
    const purple = Color(0xFF7A4AA5);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: satisfaction,
          activeColor: purple,
          onChanged: (v) {
            setState(() => satisfaction = v!);
          },
        ),
        Text(value),
      ],
    );
  }
}