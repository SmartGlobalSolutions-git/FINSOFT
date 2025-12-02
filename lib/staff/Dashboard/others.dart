import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class OtherBranchReceipt extends StatefulWidget {
  const OtherBranchReceipt({super.key});

  @override
  State<OtherBranchReceipt> createState() => _OtherBranchReceiptState();
}

class _OtherBranchReceiptState extends State<OtherBranchReceipt> {
  String? selectedBranch;
  String? selectedPay;
  late String todayDate;

  @override
  void initState() {
    super.initState();
    todayDate = DateFormat('dd-MM-yyyy').format(DateTime.now());
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.nunito(),
      contentPadding: const EdgeInsets.symmetric(
          vertical: 10, horizontal: 12), // reduced height
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true, // ✅ Prevents overflow with keyboard
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Other Branch Receipt",
          style: GoogleFonts.nunito(
            fontSize: width * 0.055,
            fontWeight: FontWeight.w600,
            color: const Color(0xff1A237E),
          ),
        ),
      ),
      body: SingleChildScrollView( // ✅ Scrollable form
        padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date
            Text(
              todayDate,
              style: GoogleFonts.nunito(
                fontSize: width * 0.045,
                fontWeight: FontWeight.w700,
                color: const Color(0xff1A237E),
              ),
            ),
            const SizedBox(height: 12),

            // Branch Dropdown
            DropdownButtonFormField<String>(
              decoration: _inputDecoration("Branch"),
              items: ["Branch A", "Branch B", "Branch C"]
                  .map((branch) =>
                  DropdownMenuItem(value: branch, child: Text(branch)))
                  .toList(),
              onChanged: (val) => setState(() => selectedBranch = val),
            ),
            const SizedBox(height: 12),

            // CI Number
            TextField(decoration: _inputDecoration("CI Number")),
            const SizedBox(height: 12),

            // Name
            TextField(decoration: _inputDecoration("Name")),
            const SizedBox(height: 12),

            // Mobile Number
            TextField(
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration("Mobile Number"),
            ),
            const SizedBox(height: 12),

            // Balance
            TextField(
              keyboardType: TextInputType.number,
              decoration: _inputDecoration("Balance"),
            ),
            const SizedBox(height: 12),

            // Pay Dropdown
            DropdownButtonFormField<String>(
              decoration: _inputDecoration("Pay"),
              items: ["Cash", "Online", "Cheque"]
                  .map((pay) =>
                  DropdownMenuItem(value: pay, child: Text(pay)))
                  .toList(),
              onChanged: (val) => setState(() => selectedPay = val),
            ),
            const SizedBox(height: 12),

            // Amount
            TextField(
              keyboardType: TextInputType.number,
              decoration: _inputDecoration("Amount"),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(height: height * 0.2),
            Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 130, // custom width
                height: 40, // custom height
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  onPressed: () {},
                  child: Text(
                    "Next",
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 16,
                    ),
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
