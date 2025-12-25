import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan4_status.dart';

class BusinessUtilizationOfFundsScreen extends StatefulWidget {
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

  const BusinessUtilizationOfFundsScreen({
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
  });

  @override
  State<BusinessUtilizationOfFundsScreen> createState() =>
      _BusinessUtilizationOfFundsScreenState();
}

class _BusinessUtilizationOfFundsScreenState
    extends State<BusinessUtilizationOfFundsScreen> {
  String documentsAttached = "Yes";
  
  // Controllers for text fields
  final TextEditingController purposeOfLoanController = TextEditingController();
  final TextEditingController loanUtilizedPercentageController = TextEditingController();

  void navigateToNextScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessStatusScreen(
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
          // Pass all previous data
          name: widget.name,
          msmeNumber: widget.msmeNumber,
          contact: widget.contact,
          email: widget.email,
          businessName: widget.businessName,
          businessAddress: widget.businessAddress,
          typeOfCollateralId: widget.typeOfCollateralId,
          typeOfCollateralName: widget.typeOfCollateralName,
          yearInBusiness: widget.yearInBusiness,
          loanAmount: widget.loanAmount,
          dateOfDisbursement: widget.dateOfDisbursement,
          repaymentMode: widget.repaymentMode,
          loanAccountNumber: widget.loanAccountNumber,
          sanctionedAmount: widget.sanctionedAmount,
          interestRate: widget.interestRate,
          emiAmount: widget.emiAmount,
          loanTenure: widget.loanTenure,
          // Pass funds data
          purposeOfLoan: purposeOfLoanController.text,
          documentsAttached: documentsAttached,
          loanUtilizedPercentage: loanUtilizedPercentageController.text,
        ),
      ),
    );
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
                "Utilization of Funds",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- MULTILINE FIELD ----------
            label(
              "For which business / activity was the loan amount utilized?:",
            ),
            TextField(
              controller: purposeOfLoanController,
              maxLines: 4,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- RADIO ----------
            label(
              "Are supporting documents (receipts, invoices) attached?",
            ),
            Row(
              children: [
                Radio<String>(
                  value: "Yes",
                  groupValue: documentsAttached,
                  activeColor: purple,
                  onChanged: (v) {
                    setState(() {
                      documentsAttached = v!;
                    });
                  },
                ),
                const Text("Yes"),
                SizedBox(width: w(0.15)),
                Radio<String>(
                  value: "No",
                  groupValue: documentsAttached,
                  activeColor: purple,
                  onChanged: (v) {
                    setState(() {
                      documentsAttached = v!;
                    });
                  },
                ),
                const Text("No"),
              ],
            ),

            SizedBox(height: h(0.02)),

            // ---------- PERCENTAGE ----------
            label("Percentage Of Loan Utilized:"),
            TextField(
              controller: loanUtilizedPercentageController,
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