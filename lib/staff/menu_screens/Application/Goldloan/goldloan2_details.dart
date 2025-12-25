import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Goldloan/goldloan3_disburesment_details.dart';

class GoldLoanDetailsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from previous screen
  final String goldTypeId;
  final String goldTypeName;
  final String noOfItems;
  final String grossWeight;
  final String netWeight;
  final String purityId;
  final String purityName;
  final String hallmark;

  const GoldLoanDetailsScreen({
    super.key,
    this.leadId,
    this.customerMobile,
    this.cid,
    this.uid,
    this.deviceId,
    this.ln,
    this.lt,
    required this.goldTypeId,
    required this.goldTypeName,
    required this.noOfItems,
    required this.grossWeight,
    required this.netWeight,
    required this.purityId,
    required this.purityName,
    required this.hallmark,
  });

  @override
  State<GoldLoanDetailsScreen> createState() => _GoldLoanDetailsScreenState();
}

class _GoldLoanDetailsScreenState extends State<GoldLoanDetailsScreen> {
  String interestType = "Monthly";

  // Controllers for text fields
  final TextEditingController marketValueController = TextEditingController();
  final TextEditingController eligibleLoanController = TextEditingController();
  final TextEditingController requestedLoanController = TextEditingController();
  final TextEditingController loanTenureController = TextEditingController();
  final TextEditingController interestRateController = TextEditingController();
  final TextEditingController processingFeeController = TextEditingController();

  void navigateToNextScreen() {
    // Validate required fields
    if (marketValueController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter market value per gram')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GoldDisbursementDetailsScreen(
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          cid: widget.cid,
          uid: widget.uid,
          deviceId: widget.deviceId,
          ln: widget.ln,
          lt: widget.lt,
          goldTypeId: widget.goldTypeId,
          goldTypeName: widget.goldTypeName,
          noOfItems: widget.noOfItems,
          grossWeight: widget.grossWeight,
          netWeight: widget.netWeight,
          purityId: widget.purityId,
          purityName: widget.purityName,
          hallmark: widget.hallmark,
          marketValue: marketValueController.text,
          eligibleLoan: eligibleLoanController.text,
          requestedLoan: requestedLoanController.text,
          loanTenure: loanTenureController.text,
          interestRate: interestRateController.text,
          interestType: interestType,
          processingFee: processingFeeController.text,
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

    // ---------- TEXTFIELD DECORATION ----------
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
          "Gold Loan",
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
            label("Market Value Per Gram:"),
            TextField(
              controller: marketValueController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Eligible Loan Amount:"),
            TextField(
              controller: eligibleLoanController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Requested Loan Amount:"),
            TextField(
              controller: requestedLoanController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Loan Tenure (Months) :"),
            TextField(
              controller: loanTenureController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Interest Rate:"),
            TextField(
              controller: interestRateController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.014)),

            label("Interest Type:"),
            Row(
              children: [
                Radio<String>(
                  value: "Monthly",
                  groupValue: interestType,
                  activeColor: purple,
                  onChanged: (v) => setState(() => interestType = v!),
                ),
                const Text("Monthly"),
                SizedBox(width: w(0.12)),
                Radio<String>(
                  value: "Quarterly",
                  groupValue: interestType,
                  activeColor: purple,
                  onChanged: (v) => setState(() => interestType = v!),
                ),
                const Text("Quarterly"),
              ],
            ),
            SizedBox(height: h(0.012)),

            label("Processing Fee:"),
            TextField(
              controller: processingFeeController,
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