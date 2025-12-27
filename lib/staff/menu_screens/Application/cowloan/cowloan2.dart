import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/cowloan/cowloan3.dart';

class LoanDetailScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from previous screen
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

  const LoanDetailScreen({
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
  });

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  String repaymentMode = "Monthly";
  String subsidyApplicable = "Yes";
  
  // Controllers for text fields
  final TextEditingController loanAmountController = TextEditingController();
  final TextEditingController loanTenureController = TextEditingController();
  final TextEditingController applicantContributionController = TextEditingController();
  final TextEditingController subsidyNameController = TextEditingController();
  final TextEditingController expectedEMIController = TextEditingController();

  void navigateToNextScreen() {
    // Validate required fields
    if (loanAmountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter loan amount required')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssessmentQuestionsScreen(
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          customerName: widget.customerName,
          customerId: widget.customerId,
          cid: widget.cid,
          uid: widget.uid,
          deviceId: widget.deviceId,
          ln: widget.ln,
          lt: widget.lt,
          farmName: widget.farmName,
          registrationNo: widget.registrationNo,
          numberOfCows: widget.numberOfCows,
          cowBreed: widget.cowBreed,
          annualIncome: widget.annualIncome,
          farmLocation: widget.farmLocation,
          experience: widget.experience,
          landTypeId: widget.landTypeId,
          landTypeName: widget.landTypeName,
          waterSourceId: widget.waterSourceId,
          waterSourceName: widget.waterSourceName,
          fodderAvailabilityId: widget.fodderAvailabilityId,
          fodderAvailabilityName: widget.fodderAvailabilityName,
          veterinaryFacilityId: widget.veterinaryFacilityId,
          veterinaryFacilityName: widget.veterinaryFacilityName,
          loanAmount: loanAmountController.text,
          loanTenure: loanTenureController.text,
          repaymentMode: repaymentMode,
          applicantContribution: applicantContributionController.text,
          subsidyApplicable: subsidyApplicable,
          subsidyName: subsidyNameController.text,
          expectedEMI: expectedEMIController.text,
        ),
      ),
    );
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

    // ---------- LABEL ----------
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

    // ---------- INPUT DECORATION ----------
    InputDecoration inputDecoration() {
      return InputDecoration(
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
            size: w(0.055),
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
                "Loan Detail",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            label("Loan Amount Required"),
            TextField(
              controller: loanAmountController,
              decoration: inputDecoration(),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.016)),

            label("Loan Tenure"),
            TextField(
              controller: loanTenureController,
              decoration: inputDecoration(),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.02)),

            label("Premium / Repayment mode"),
            Row(
              children: [
                radioOption("Monthly", sp),
                radioOption("Quartely", sp),
                radioOption("Yearly", sp),
              ],
            ),

            SizedBox(height: h(0.02)),

            label("Applicant Contribution (Margin Money)"),
            TextField(
              controller: applicantContributionController,
              decoration: inputDecoration(),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.02)),

            // label("Subsidy Applicable"),
            // Row(
            //   children: [
            //     subsidyRadio("Yes", sp),
            //     subsidyRadio("No", sp),
            //   ],
            // ),

            // SizedBox(height: h(0.016)),

            // label("Subsidy Name"),
            // TextField(
            //   controller: subsidyNameController,
            //   decoration: inputDecoration(),
            // ),
            // SizedBox(height: h(0.016)),

            label("Expected EMI Amount (₹)"),
            TextField(
              controller: expectedEMIController,
              decoration: inputDecoration(),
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
            onPressed: navigateToNextScreen,
            child: Text(
              "SAVE & NEXT",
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

  // ---------- RADIO OPTIONS ----------
  Widget radioOption(String value, double Function(double) sp) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: repaymentMode,
          activeColor: const Color(0xFF7A4AA5),
          onChanged: (val) {
            setState(() {
              repaymentMode = val!;
            });
          },
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: sp(0.033),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget subsidyRadio(String value, double Function(double) sp) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: subsidyApplicable,
          activeColor: const Color(0xFF7A4AA5),
          onChanged: (val) {
            setState(() {
              subsidyApplicable = val!;
            });
          },
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: sp(0.033),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}