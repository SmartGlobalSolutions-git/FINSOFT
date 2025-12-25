import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan5_repament_capacity.dart';

class BusinessStatusScreen extends StatefulWidget {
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

  const BusinessStatusScreen({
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
  });

  @override
  State<BusinessStatusScreen> createState() => _BusinessStatusScreenState();
}

class _BusinessStatusScreenState extends State<BusinessStatusScreen> {
  String salesChange = "Increase";
  
  // Controllers for text fields
  final TextEditingController monthlyIncomeController = TextEditingController();
  final TextEditingController monthlyOperatingExpensesController = TextEditingController();
  final TextEditingController netMonthlyProfitController = TextEditingController();
  final TextEditingController numberOfEmployeesController = TextEditingController();
  final TextEditingController turnoverController = TextEditingController();

  void navigateToNextScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessRepaymentCapacityScreen(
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
          // Pass status data
          salesChange: salesChange,
          monthlyIncome: monthlyIncomeController.text,
          monthlyOperatingExpenses: monthlyOperatingExpensesController.text,
          netMonthlyProfit: netMonthlyProfitController.text,
          numberOfEmployees: numberOfEmployeesController.text,
          turnover: turnoverController.text,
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
                "Business Status",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- RADIO QUESTION ----------
            label(
              "Has there been any change in sales / income after availing the loan?",
            ),

            Wrap(
              spacing: w(0.04),
              runSpacing: h(0.008),
              children: [
                _radioItem("Increase"),
                _radioItem("Decrease"),
                _radioItem("No change"),
              ],
            ),

            SizedBox(height: h(0.02)),

            // ---------- FIELDS ----------
            label("Monthly Income:"),
            TextField(
              controller: monthlyIncomeController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Monthly Operating Expenses (₹):"),
            TextField(
              controller: monthlyOperatingExpensesController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Net Monthly Profit (₹) :"),
            TextField(
              controller: netMonthlyProfitController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Number of Employees:"),
            TextField(
              controller: numberOfEmployeesController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Turn Over:"),
            TextField(
              controller: turnoverController,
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

  // ---------- RADIO ITEM ----------
  Widget _radioItem(String value) {
    const purple = Color(0xFF7A4AA5);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: salesChange,
          activeColor: purple,
          onChanged: (v) {
            setState(() => salesChange = v!);
          },
        ),
        Text(value),
      ],
    );
  }
}