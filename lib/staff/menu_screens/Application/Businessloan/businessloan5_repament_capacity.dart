import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan6_collateral.dart';

class BusinessRepaymentCapacityScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from all previous screens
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

  const BusinessRepaymentCapacityScreen({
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
  });

  @override
  State<BusinessRepaymentCapacityScreen> createState() =>
      _BusinessRepaymentCapacityScreenState();
}

class _BusinessRepaymentCapacityScreenState
    extends State<BusinessRepaymentCapacityScreen> {
  String emiIssue = "No";
  String emiRegular = "Yes";
  
  // Controllers for text fields
  final TextEditingController currentEmiDateController = TextEditingController();
  final TextEditingController emiIssueDetailsController = TextEditingController();

  void navigateToNextScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessCollateralGuaranteeScreen(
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
          purposeOfLoan: widget.purposeOfLoan,
          documentsAttached: widget.documentsAttached,
          loanUtilizedPercentage: widget.loanUtilizedPercentage,
          salesChange: widget.salesChange,
          monthlyIncome: widget.monthlyIncome,
          monthlyOperatingExpenses: widget.monthlyOperatingExpenses,
          netMonthlyProfit: widget.netMonthlyProfit,
          numberOfEmployees: widget.numberOfEmployees,
          turnover: widget.turnover,
          // Pass repayment data
          currentEmiDate: currentEmiDateController.text,
          emiIssue: emiIssue,
          emiIssueDetails: emiIssueDetailsController.text,
          emiRegular: emiRegular,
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
                "Repayment Capacity",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- DATE ----------
            label("Current EMI Payment Date:"),
            TextField(
              controller: currentEmiDateController,
              readOnly: false,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- EMI ISSUE ----------
            label("Are there any issues in paying EMI?"),
            Wrap(
              spacing: w(0.08),
              children: [
                _radioItem("Yes", emiIssue, (v) {
                  setState(() => emiIssue = v);
                }),
                _radioItem("No", emiIssue, (v) {
                  setState(() => emiIssue = v);
                }),
              ],
            ),

            SizedBox(height: h(0.02)),

            // ---------- DETAILS ----------
            label("If yes, details:"),
            TextField(
              controller: emiIssueDetailsController,
              maxLines: 4,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- EMI REGULAR ----------
            label("EMI Paid Regularly?"),
            Wrap(
              spacing: w(0.08),
              children: [
                _radioItem("Yes", emiRegular, (v) {
                  setState(() => emiRegular = v);
                }),
                _radioItem("No", emiRegular, (v) {
                  setState(() => emiRegular = v);
                }),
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

  // ---------- RADIO ITEM ----------
  Widget _radioItem(
    String value,
    String group,
    Function(String) onChanged,
  ) {
    const purple = Color(0xFF7A4AA5);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: group,
          activeColor: purple,
          onChanged: (v) => onChanged(v!),
        ),
        Text(value),
      ],
    );
  }
}