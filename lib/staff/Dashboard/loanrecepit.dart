import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Loan_report_2 extends StatefulWidget {
  const Loan_report_2({super.key});

  @override
  State<Loan_report_2> createState() => _Loan_report_2State();
}

class _Loan_report_2State extends State<Loan_report_2> {
  final Color primaryColor = const Color(0xFF1A237E);
  final List<Map<String, String>> chitList = [
    {
      "id": "53",
      "date": "05/09/2025",
      "time": "12.13 am",
      "receipt": "1189",
      "payType": "Cash",
      "amount": "200"
    },
    {
      "id": "54",
      "date": "05/09/2025",
      "time": "12.30 am",
      "receipt": "1190",
      "payType": "Cash",
      "amount": "20"
    },

  ];

  @override
  Widget build(BuildContext context) {
    int totalAmount =
    chitList.fold(0, (sum, item) => sum + int.parse(item["amount"]!));

    int chequeCount =
        chitList.where((e) => e["payType"] == "Cheque").toList().length;
    int cashCount =
        chitList.where((e) => e["payType"] == "Cash").toList().length;

    int chequeAmt = chitList
        .where((e) => e["payType"] == "Cheque")
        .fold(0, (sum, item) => sum + int.parse(item["amount"]!));
    int cashAmt = chitList
        .where((e) => e["payType"] == "Cash")
        .fold(0, (sum, item) => sum + int.parse(item["amount"]!));

    final Size size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    double fontSize(double value) => value * (screenWidth / 400);

    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () {},
            icon: Icon(Icons.arrow_back, color: primaryColor),
          ),
          title: Text(
            "Loan Report",
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w600,
              fontSize: fontSize(18),
              color: primaryColor,
            ),
          ),
        ),
        body: Padding(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: screenWidth * 0.35,
                    height: 45,
                    padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.04),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black54),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "DATE",
                      style: GoogleFonts.nunito(
                        fontSize: fontSize(14),
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.03),
                  Text(
                    "TOTAL : $totalAmount",
                    style: GoogleFonts.nunito(
                      fontSize: fontSize(15),
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Expanded(
                child: ListView.builder(
                  itemCount: chitList.length,
                  itemBuilder: (context, index) {
                    final item = chitList[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.all(screenWidth * 0.04),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black26),
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 3,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // id badge + time
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: screenWidth * 0.04,
                                  vertical: screenWidth * 0.015,
                                ),
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  item["id"]!,
                                  style: GoogleFonts.nunito(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: fontSize(13),
                                  ),
                                ),
                              ),
                              Text(
                                item["time"]!,
                                style: GoogleFonts.nunito(
                                  fontSize: fontSize(12),
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // details
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _detailColumn("Date", item["date"]!, fontSize),
                              _detailColumn(
                                  "Receipt", item["receipt"]!, fontSize),
                              _detailColumn(
                                  "Pay Type", item["payType"]!, fontSize),
                              _detailColumn(
                                  "Amount", item["amount"]!, fontSize),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "CHEQUE : $chequeCount      CHEQUE AMT : $chequeAmt",
                style: GoogleFonts.nunito(fontSize: fontSize(14)),
              ),
              Text(
                "CASH : $cashCount      CASH AMT : $cashAmt",
                style: GoogleFonts.nunito(fontSize: fontSize(14)),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.symmetric(
                            vertical: screenWidth * 0.04),
                      ),
                      onPressed: () {},
                      child: Text(
                        "GET REPORT",
                        style: GoogleFonts.nunito(
                          fontSize: fontSize(14),
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.04),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: EdgeInsets.symmetric(
                            vertical: screenWidth * 0.04),
                      ),
                      onPressed: () {},
                      child: Text(
                        "GET PRINT",
                        style: GoogleFonts.nunito(
                          fontSize: fontSize(14),
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
  Widget _detailColumn(
      String label, String value, double Function(double) fontSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.nunito(
            color: const Color(0xFF1A237E),
            fontWeight: FontWeight.w600,
            fontSize: fontSize(13),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.nunito(
            color: Colors.black87,
            fontSize: fontSize(12),
          ),
        ),
      ],
    );
  }
}


