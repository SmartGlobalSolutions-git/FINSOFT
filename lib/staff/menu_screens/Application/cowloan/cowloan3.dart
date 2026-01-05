import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/Cowloan_requirement_document.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AssessmentQuestionsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from previous screens
  final String farmName;
  final String registrationNo;
  final String numberOfCows;
  final String cowBreed;
  final String annualIncome;
  final String farmLocation;
  final String experience;
  final String landTypeId;
  final String landTypeName;
  final String waterSourceId;
  final String waterSourceName;
  final String fodderAvailabilityId;
  final String fodderAvailabilityName;
  final String veterinaryFacilityId;
  final String veterinaryFacilityName;
  final String loanAmount;
  final String loanTenure;
  final String repaymentMode;
  final String applicantContribution;
  final String subsidyApplicable;
  final String subsidyName;
  final String expectedEMI;

  const AssessmentQuestionsScreen({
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
    required this.farmName,
    required this.registrationNo,
    required this.numberOfCows,
    required this.cowBreed,
    required this.annualIncome,
    required this.farmLocation,
    required this.experience,
    required this.landTypeId,
    required this.landTypeName,
    required this.waterSourceId,
    required this.waterSourceName,
    required this.fodderAvailabilityId,
    required this.fodderAvailabilityName,
    required this.veterinaryFacilityId,
    required this.veterinaryFacilityName,
    required this.loanAmount,
    required this.loanTenure,
    required this.repaymentMode,
    required this.applicantContribution,
    required this.subsidyApplicable,
    required this.subsidyName,
    required this.expectedEMI,
  });

  @override
  State<AssessmentQuestionsScreen> createState() =>
      _AssessmentQuestionsScreenState();
}

class _AssessmentQuestionsScreenState extends State<AssessmentQuestionsScreen> {
  String cowInsurance = "Yes";
  
  // Controllers for text fields
  final TextEditingController milkingCowCountController = TextEditingController();
  final TextEditingController dailyMilkSalesController = TextEditingController();
  final TextEditingController buyerAvailabilityController = TextEditingController();
  final TextEditingController monthlyMaintenanceCostController = TextEditingController();
  final TextEditingController previousLoanController = TextEditingController();
  final TextEditingController collateralDetailsController = TextEditingController();
  final TextEditingController avgMilkPriceController = TextEditingController();
  final TextEditingController monthlyMilkIncomeController = TextEditingController();
  final TextEditingController householdMonthlyExpensesController = TextEditingController();
  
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

    debugPrint('📋 Final Cow Loan API Parameters:');
    debugPrint('cid=$cid, uid=$uid, ln=$ln, lt=$lt, deviceId=$deviceId');
  } catch (e) {
    debugPrint('❌ Error loading SharedPreferences: $e');

    setState(() {
      cid = '21472147';
      ln = '13';
      lt = '278';
      deviceId = '9292';
      uid = '122';
    });
  }
}


  Future<void> submitCowLoanData() async {

    print('🔄 SUBMITTING COW LOAN DATA');
  print('   cid: $cid');
  print('   uid: $uid');
  print('   ln: $ln');
  print('   lt: $lt');
  print('   deviceId: $deviceId');
  print('   leadId: ${widget.leadId}');
  print('   customerId: ${widget.customerId}');
  print('   customerName: ${widget.customerName}');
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
        'type': '149', // Cow Loan Insert API type
        'ln': ln!,
        'lt': lt!,
        'device_id': deviceId!,
        'uid': uid!,
        'lead_id': widget.leadId ?? '1',
        'Cust_id': widget.customerId ?? '95465',
        'C_name': widget.customerName ?? widget.farmName, // Using farm name as customer name
        'f_name': widget.farmName,
        'registration': widget.registrationNo,
        'cow_no': widget.numberOfCows,
        'cow_breed': widget.cowBreed,
        'annual_inc': widget.annualIncome,
        'f_location': widget.farmLocation,
        'exp_farming': widget.experience,
        'l_type': widget.landTypeId, // Using ID
        'water_type': widget.waterSourceId, // Using ID
        'fodder_avb': widget.fodderAvailabilityId, // Using ID
        'veterinary': widget.veterinaryFacilityId, // Using ID
        'loan_amt_req': widget.loanAmount,
        'loan_tenure': widget.loanTenure,
        'pay_mode': _getRepaymentModeValue(widget.repaymentMode),
        'applicant_contribution': widget.applicantContribution,
        'subsidy': widget.subsidyApplicable == "Yes" ? "1" : "0",
        'Subsidy_name': widget.subsidyName,
        'exp_emi': widget.expectedEMI,
        'mk_cow_count': milkingCowCountController.text,
        'd_milk_sales': dailyMilkSalesController.text,
        'buyer_availability': buyerAvailabilityController.text,
        'cow_insur': cowInsurance == "Yes" ? "1" : "0",
        'm_cost': monthlyMaintenanceCostController.text,
        'previous_loan': previousLoanController.text,
        'c_details': collateralDetailsController.text,
        'avg_price': avgMilkPriceController.text,
        'monthly_milk_income': monthlyMilkIncomeController.text,
        'house_monthly_exp': householdMonthlyExpensesController.text,
        'mobile': widget.customerMobile ?? '',
        'date': DateTime.now().toIso8601String().split('T').first,
      };

      print('🔍 Submitting cow loan data: $requestBody');
      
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
            String message = data['message'] ?? 'Cow loan application submitted successfully!';
            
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

  String _getRepaymentModeValue(String mode) {
    switch (mode) {
      case "Monthly": return "1";
      case "Quartely": return "2";
      case "Yearly": return "3";
      default: return "1";
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

    // 🔹 Responsive helpers
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFDCCCF2);

    // ---------- LABEL (BOLD + RESPONSIVE) ----------
    Widget label(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.006)),
        child: Text(
          "$text:",
          style: TextStyle(
            fontSize: sp(0.034),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    // ---------- INPUT DECORATION (RESPONSIVE) ----------
    InputDecoration inputDecoration(String hint) {
      return InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: sp(0.033),
          color: Colors.grey.shade600,
        ),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.017),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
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
          icon: Icon(
            Icons.arrow_back,
            color: Colors.black,
            size: w(0.06),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "DAIRY COW LOAN APPLICATION FORM",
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
          h(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ---------- SECTION HEADER ----------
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
                "Assessments Questions",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- FIELDS ----------
            label("Milking-ready Cow Counts"),
            TextField(
              controller: milkingCowCountController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Daily Milk Sales (litres)"),
            TextField(
              controller: dailyMilkSalesController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Buyer / Cooperative Availability"),
            TextField(
              controller: buyerAvailabilityController,
              decoration: inputDecoration(""),
            ),
            SizedBox(height: h(0.016)),

            label("Cow Insurance"),
            Row(
              children: [
                radioOption("Yes", sp),
                radioOption("No", sp),
              ],
            ),
            SizedBox(height: h(0.016)),

            label("Monthly Maintenance Cost"),
            TextField(
              controller: monthlyMaintenanceCostController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Previous Loan details"),
            TextField(
              controller: previousLoanController,
              decoration: inputDecoration(""),
              //keyboardType: TextInputType.phone,
            ),
            SizedBox(height: h(0.016)),

            label("Collateral details"),
            TextField(
              controller: collateralDetailsController,
              decoration: inputDecoration(""),
            ),
            SizedBox(height: h(0.016)),

            label("Average milk price per litre (₹)"),
            TextField(
              controller: avgMilkPriceController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Monthly milk income (₹)"),
            TextField(
              controller: monthlyMilkIncomeController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Household monthly expenses (₹)"),
            TextField(
              controller: householdMonthlyExpensesController,
              decoration: inputDecoration(""),
              keyboardType: TextInputType.number,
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
            onPressed: submitCowLoanData,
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

  // ---------- RADIO OPTION (RESPONSIVE) ----------
  Widget radioOption(String value, double Function(double) sp) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: cowInsurance,
          activeColor: const Color(0xFF7A4AA5),
          onChanged: (val) {
            setState(() {
              cowInsurance = val!;
            });
          },
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: sp(0.033),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 20),
      ],
    );
  }
}