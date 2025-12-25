import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan3_funds.dart';

class BusinessLoanDetailsScreen extends StatefulWidget {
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
  final String name;
  final String msmeNumber;
  final String contact;
  final String email;
  final String businessName;
  final String businessAddress;
  final String typeOfCollateralId;
  final String typeOfCollateralName;
  final String yearInBusiness;

  const BusinessLoanDetailsScreen({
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
  });

  @override
  State<BusinessLoanDetailsScreen> createState() =>
      _BusinessLoanDetailsScreenState();
}

class _BusinessLoanDetailsScreenState
    extends State<BusinessLoanDetailsScreen> {
  // Controllers for text fields
  final TextEditingController loanAmountController = TextEditingController();
  final TextEditingController dateOfDisbursementController = TextEditingController();
  final TextEditingController repaymentModeController = TextEditingController();
  final TextEditingController loanAccountNumberController = TextEditingController();
  final TextEditingController sanctionedAmountController = TextEditingController();
  final TextEditingController interestRateController = TextEditingController();
  final TextEditingController emiAmountController = TextEditingController();
  final TextEditingController loanTenureController = TextEditingController();

  void navigateToNextScreen() {
    // Validate required fields
    if (loanAmountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter loan amount')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessUtilizationOfFundsScreen(
          // Pass all data
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          customerName: widget.customerName,
          customerId: widget.customerId,
          cid: widget.cid,
          uid: widget.uid,
          deviceId: widget.deviceId,
          ln: widget.ln,
          lt: widget.lt,
          // Pass beneficiary data
          name: widget.name,
          msmeNumber: widget.msmeNumber,
          contact: widget.contact,
          email: widget.email,
          businessName: widget.businessName,
          businessAddress: widget.businessAddress,
          typeOfCollateralId: widget.typeOfCollateralId,
          typeOfCollateralName: widget.typeOfCollateralName,
          yearInBusiness: widget.yearInBusiness,
          // Pass loan details
          loanAmount: loanAmountController.text,
          dateOfDisbursement: dateOfDisbursementController.text,
          repaymentMode: repaymentModeController.text,
          loanAccountNumber: loanAccountNumberController.text,
          sanctionedAmount: sanctionedAmountController.text,
          interestRate: interestRateController.text,
          emiAmount: emiAmountController.text,
          loanTenure: loanTenureController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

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
    InputDecoration inputDecoration({String? hint}) {
      return InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: sp(0.032),
          color: Colors.grey,
        ),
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
                "Loan Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- FIELDS ----------
            label("Loan amount:"),
            TextField(
              controller: loanAmountController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Date Of Disbursement:"),
            TextField(
              controller: dateOfDisbursementController,
              readOnly: false,
              decoration: inputDecoration(hint: "DD-MM-YY"),
            ),
            SizedBox(height: h(0.012)),

            label("Repayment Mode:"),
            TextField(
              controller: repaymentModeController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Loan Account Number:"),
            TextField(
              controller: loanAccountNumberController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Sanctioned Amount:"),
            TextField(
              controller: sanctionedAmountController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Interest rate:"),
            TextField(
              controller: interestRateController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("EMI Amount:"),
            TextField(
              controller: emiAmountController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Loan Tenure:"),
            TextField(
              controller: loanTenureController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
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
}