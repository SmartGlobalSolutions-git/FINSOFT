import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExtractReport1 extends StatefulWidget {
  final String chitId;
  final String groupName;
  final String date;

  const ExtractReport1({
    super.key,
    required this.chitId,
    required this.groupName,
    required this.date,
  });

  @override
  State<ExtractReport1> createState() => _ExtractReport1State();
}

class _ExtractReport1State extends State<ExtractReport1> {
  Map<String, dynamic>? ledgerData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLedgerData();
  }

  Future<void> fetchLedgerData() async {
    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      String lt = prefs.getString("lt") ?? "1234";
      String ln = prefs.getString("ln") ?? "1234";
      String deviceId = prefs.getString("device_id") ?? "1234";
      String token = prefs.getString("token") ?? "";
      String cid = prefs.getString("cid") ?? "";

      const url = "https://chitsoft.in/wapp/api/chit_api/";

      final response = await http.post(
        Uri.parse(url),
        body: {
          "lt": lt,
          "ln": ln,
          "device_id": deviceId,
          "cid": cid,
          "type": "61",
          "token": token,
          "chitid": widget.chitId,
        },
      );

      debugPrint("API Raw Response: ${response.body}");

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse["status"] == true && jsonResponse["data"] != null) {
          setState(() {
            ledgerData = jsonResponse["data"];
            isLoading = false;
          });
        } else {
          setState(() {
            ledgerData = null;
            isLoading = false;
          });
        }
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => isLoading = false);
    }
  }

  Widget _buildCell(double width, String text,
      {FontWeight weight = FontWeight.normal, Color color = Colors.black}) {
    return Padding(
      padding: EdgeInsets.all(width * 0.015),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(
          fontSize: width * 0.03,
          fontWeight: weight,
          color: color,
        ),
      ),
    );
  }

  Widget _buildInfoRow(
      double width, String label1, dynamic value1, String label2, dynamic value2) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: width * 0.01),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: width * 0.25,
                  child: Text(
                    label1,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold,
                      fontSize: width * 0.035,
                      color: const Color(0xff1A237E),
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    value1?.toString() ?? "-",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.03,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: width * 0.04),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: width * 0.25,
                  child: Text(
                    label2,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold,
                      fontSize: width * 0.035,
                      color: const Color(0xff1A237E),
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    value2?.toString() ?? "-",
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.03,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<File> _generatePdf() async {
    final pdf = pw.Document();
    final transactions = ledgerData?["transactions"] ?? [];

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text("Ledger Report",
                  style: pw.TextStyle(
                      fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 15),
              pw.Text("Name: ${ledgerData?["customer"]?["name"] ?? ""}"),
              pw.Text("Group: ${ledgerData?["customer"]?["gname"] ?? ""}"),
              pw.Text("CD: ${ledgerData?["customer"]?["cd_date"] ?? ""}"),
              pw.Text("TD: ${ledgerData?["customer"]?["td_date"] ?? ""}"),
              pw.SizedBox(height: 10),
              pw.Table.fromTextArray(
                headers: [
                  "Name",
                  "Group No",
                  "CD",
                  "TD",
                  "Dividend",
                  "Collection",
                  "Total",
                  "Balance"
                ],
                data: transactions.isEmpty
                    ? [
                        List.generate(
                            8, (index) => index == 1 ? "No Records Found" : "-")
                      ]
                    : [
                        for (var tx in transactions)
                          [
                            tx["name"].toString(),
                            tx["grp_id"].toString(),
                            tx["cd_date"].toString(),
                            tx["td_date"].toString(),
                            tx["dividend"].toString(),
                            tx["collection"].toString(),
                            tx["total"].toString(),
                            tx["balance"].toString(),
                          ]
                      ],
                headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 10),
                cellStyle: pw.TextStyle(fontSize: 10),
                border: pw.TableBorder.all(),
              ),
              pw.SizedBox(height: 15),
              pw.Text(
                "Summary: Dividend = ${ledgerData?["overall_totals"]?["overall_dividend"] ?? 0}, "
                "Final Balance = ${ledgerData?["running_balance"] ?? 0}",
              ),
            ],
          );
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File("${output.path}/ledger_report.pdf");
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  Future<void> _downloadPdf() async {
    final file = await _generatePdf();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("PDF saved at: ${file.path}")),
    );
  }

  Future<void> _sharePdf() async {
    final file = await _generatePdf();
    Share.shareXFiles([XFile(file.path)], text: "Ledger Report");
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    final transactions = (ledgerData?["transactions"] as List?) ?? [];

    debugPrint("Transactions: $transactions");

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Ledger Extract",
          style: GoogleFonts.nunito(
            fontSize: width * 0.05,
            color: const Color(0xff1A237E),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ledgerData == null
              ? const Center(child: Text("No ledger data found"))
              : Padding(
                  padding: EdgeInsets.all(width * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer Info
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(width * 0.04),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            _buildInfoRow(
                              width,
                              "Name:",
                              ledgerData!["customer"]["name"],
                              "Chit Id:",
                              ledgerData!["customer"]["id"],
                            ),
                            _buildInfoRow(
                              width,
                              "Group:",
                              ledgerData!["customer"]["gname"],
                              "Ticket No:",
                              ledgerData!["customer"]["t_no"],
                            ),
                            _buildInfoRow(
                              width,
                              "CD:",
                              ledgerData!["customer"]["cd_date"],
                              "TD:",
                              ledgerData!["customer"]["td_date"],
                            ),
                            _buildInfoRow(
                              width,
                              "Running Balance:",
                              ledgerData!["running_balance"],
                              "Paid Date:",
                              ledgerData!["payment"]["date"],
                            ),
                            _buildInfoRow(
                              width,
                              "Payment Type:",
                              ledgerData!["payment"]["p_type"],
                              "Paid Amount:",
                              ledgerData!["payment"]["amt"],
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: height * 0.02),

                      // Transactions Table (UI)
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: 900,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: Table(
                                border:
                                    TableBorder.all(color: Colors.black54, width: 1),
                                columnWidths: const {
                                  0: FixedColumnWidth(100),
                                  1: FixedColumnWidth(100),
                                  2: FixedColumnWidth(100),
                                  3: FixedColumnWidth(100),
                                  4: FixedColumnWidth(100),
                                  5: FixedColumnWidth(100),
                                  6: FixedColumnWidth(100),
                                  7: FixedColumnWidth(100),
                                },
                                children: [
                                  // Header Row
                                  TableRow(
                                    decoration:
                                        const BoxDecoration(color: Color(0xff1A237E)),
                                    children: [
                                      _buildCell(width, "S.No",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Date",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Due Amount",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Collection",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Dividend",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Total",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Net Total",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Balance",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                    ],
                                  ),

                                  // Data Rows
                                  if (transactions.isEmpty)
                                    TableRow(
                                      children: List.generate(
                                        8,
                                        (index) => _buildCell(
                                            width, index == 1 ? "No Records Found" : "-"),
                                      ),
                                    )
                                  else
                                    for (var tx in transactions)
                                      TableRow(
                                        children: [
                                          _buildCell(
                                              width, tx["sno"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["date"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["due_amount"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["collection"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["dividend"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["total"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["net_total"]?.toString() ?? "-"),
                                          _buildCell(
                                              width, tx["balance"]?.toString() ?? "-"),
                                        ],
                                      ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: height * 0.02),

                      // Summary Info
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildInfoRow(
                            width,
                            "LDR:",
                            ledgerData!["st_date"]?["ldr_date"],
                            "PassBook Verify Date:",
                            ledgerData!["f_date"]?["f_date"],
                          ),
                        ],
                      ),

                      SizedBox(height: height * 0.02),

                      // Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                  horizontal: width * 0.07,
                                  vertical: height * 0.018),
                              side: const BorderSide(color: Colors.black),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: _downloadPdf,
                            child: Text(
                              "Download",
                              style: GoogleFonts.nunito(
                                fontSize: width * 0.04,
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              padding: EdgeInsets.symmetric(
                                  horizontal: width * 0.07,
                                  vertical: height * 0.018),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: _sharePdf,
                            child: Text(
                              "Share PDF",
                              style: GoogleFonts.nunito(
                                fontSize: width * 0.04,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: height * 0.02),
                    ],
                  ),
                ),
    );
  }
}
