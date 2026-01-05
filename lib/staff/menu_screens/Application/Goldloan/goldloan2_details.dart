import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';

class GoldLoanDetailsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;

  final String goldTypeId;
  final String goldTypeName;
  final String noOfItems;
  final String grossWeight;
  final String stoneWeight;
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
    required this.stoneWeight,
  });

  @override
  State<GoldLoanDetailsScreen> createState() => _GoldLoanDetailsScreenState();
}

class _GoldLoanDetailsScreenState extends State<GoldLoanDetailsScreen> {
  String interestType = "Monthly";

  final TextEditingController marketValueController = TextEditingController();
  final TextEditingController eligibleLoanController = TextEditingController();
  final TextEditingController requestedLoanController = TextEditingController();
  final TextEditingController loanTenureController = TextEditingController();
  final TextEditingController interestRateController = TextEditingController();
  final TextEditingController processingFeeController = TextEditingController();

  // ---------------- API SUBMIT ----------------
  Future<void> submitGoldLoanData() async {
    if (marketValueController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter market value')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text("Submitting...")
          ],
        ),
      ),
    );

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');

      final response = await http.post(
        url,
        body: {
          'cid': widget.cid!,
          'type': '155',
          'ln': widget.ln!,
          'lt': widget.lt!,
          'device_id': widget.deviceId!,
          'uid': widget.uid!,
          'lead_id': widget.leadId ?? '',
          'mobile': widget.customerMobile ?? '',

          'gold_type': widget.goldTypeId,
          'no_of_items': widget.noOfItems,
          'gross_weight': widget.grossWeight,
          'stone_weight': widget.stoneWeight,

          'net_weight': widget.netWeight,
          'gold_purity': widget.purityId,
          'hallmark': widget.hallmark == "Yes" ? "1" : "0",

          'market_value_per_g': marketValueController.text,
          'eligible_loan_amt': eligibleLoanController.text,
          'requested_loan_amt': requestedLoanController.text,
          'loan_tensure_months': loanTenureController.text,
          'interest_rate': interestRateController.text,
          'interest_type': interestType == "Monthly" ? "1" : "2",
          'processing_fee': processingFeeController.text,
          'date': DateTime.now().toIso8601String().split('T').first,
        },
      );

      Navigator.pop(context); // close loader

      if (response.statusCode == 200 &&
          !response.body.trim().startsWith('<')) {
        final data = json.decode(response.body);
        print(data);

        if (data['status'] == true || data['error'] == false) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gold loan submitted successfully'),
              backgroundColor: Colors.green,
            ),
          );

              Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const VerificationScreen(),
            ),
          );
          return;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['error_msg'] ?? 'Submission failed'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        throw Exception("Server error");
      }
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ---------------- UI (UNCHANGED) ----------------
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFDCCCF2);

    Widget label(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.006)),
        child: Text(
          text,
          style: TextStyle(
            fontSize: sp(0.034),
            
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    InputDecoration inputDecoration() {
      return InputDecoration(
        isDense: true,
        contentPadding:
            EdgeInsets.symmetric(horizontal: w(0.04), vertical: h(0.016)),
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
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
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
        padding: EdgeInsets.fromLTRB(w(0.055), h(0.02), w(0.055), h(0.12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding:
                  EdgeInsets.symmetric(vertical: h(0.014), horizontal: w(0.04)),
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

            label("Loan Tenure (Months):"),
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

            label("Processing Fee:"),
            TextField(
              controller: processingFeeController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
          ],
        ),
      ),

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
            onPressed: submitGoldLoanData,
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
}
