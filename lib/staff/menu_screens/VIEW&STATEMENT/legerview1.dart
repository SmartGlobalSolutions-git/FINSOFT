import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LedgerView1 extends StatefulWidget {
  final String chitId;
  final String subscriberName;
  final String groupName;
  final String date;

  const LedgerView1({
    super.key,
    required this.chitId,
    required this.subscriberName,
    required this.groupName,
    required this.date,
  });

  @override
  State<LedgerView1> createState() => _LedgerView1State();
}

class _LedgerView1State extends State<LedgerView1> {
  Map<String, dynamic>? ledgerData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLedgerData();
  }

  /// Fetch ledger data from API
  Future<void> fetchLedgerData() async {
    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      String lt = prefs.getString("lt") ?? "static_lt_value";
      String ln = prefs.getString("ln") ?? "static_ln_value";
      String deviceId = prefs.getString("device_id") ?? "static_device_id";
      String token = prefs.getString("token") ?? "static_token";
      String cid = prefs.getString("cid") ?? "static_cid";

      // New API endpoint
      const url = "https://microfinsoft.com/wapp/api/mobile/";

      // Updated request with new parameters
      final response = await http.post(
        Uri.parse(url),
        body: {
          "lt": lt,
          "ln": ln,
          "device_id": deviceId,
          "cid": cid,
          "type": "107", // Changed from "60" to "107"
          "token": token,
          "loan_id": widget.chitId, // Using chitId as loan_id
          "loan_name": widget.subscriberName, // Using subscriberName as loan_name
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        print("data:$jsonResponse");

        // Updated to match new response structure
        if (jsonResponse["status"] == true && jsonResponse["header"] != null) {
          // Transform the new response structure to match existing UI expectations
          // The UI expects data in ledgerData["customer_info"] and ledgerData["transactions"]
          setState(() {
            ledgerData = {
              "customer_info": {
                "sub_name": jsonResponse["header"]["loan_name"] ?? "",
                "group_info": jsonResponse["header"]["loan_type"] ?? "",
                "cd_date": jsonResponse["header"]["from_date"] ?? "",
                "td_date": jsonResponse["header"]["to_date"] ?? "",
                "ticket_no": jsonResponse["header"]["loan_id"] ?? "",
                "chit_id": jsonResponse["header"]["loan_id"] ?? "",
              },
              "transactions": jsonResponse["transactions"] ?? [],
              "summary": {
                "total_collection": jsonResponse["transactions"]?.last["total"]?.toString() ?? "0",
              }
            };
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
      print("Error fetching ledger data: $e");
      setState(() => isLoading = false);
    }
  }

  /// Table Cell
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

  /// Info Row
  Widget _buildInfoRow(double width, String label1, String value1,
      String label2, String value2) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: width * 0.01),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: width * 0.18,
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
                    value1,
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.04,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold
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
                  width: width * 0.16,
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
                    value2,
                    style: GoogleFonts.nunito(
                      fontSize: width * 0.04,
                      color: Colors.orange,
                         fontWeight: FontWeight.bold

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

  /// Generate PDF - Updated for new data structure
  Future<File> _generatePdf() async {
    final pdf = pw.Document();
    final transactions = ledgerData?["transactions"] ?? [];
    final summary = ledgerData?["summary"] ?? {};
    final totalCollection = summary["total_collection"]?.toString() ?? "0";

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
              pw.Text(
                  "Name: ${ledgerData?["customer_info"]["sub_name"] ?? ""} | Loan Type: ${ledgerData?["customer_info"]["group_info"] ?? ""}"),
              pw.Text(
                  "From Date: ${ledgerData?["customer_info"]["cd_date"] ?? ""} | To Date: ${ledgerData?["customer_info"]["td_date"] ?? ""}"),
              pw.Text(
                  "Loan ID: ${ledgerData?["customer_info"]["ticket_no"] ?? ""}"),
              pw.SizedBox(height: 10),
              pw.Table.fromTextArray(
                headers: [
                  "Sno",
                  "Date",
                  "Type",
                //  "Debit",
                  "Credit",
                  "Total",
                ],
                data: [
                  for (var tx in transactions)
                    [
                      tx["sno"]?.toString() ?? "",
                      tx["date"]?.toString() ?? "",
                      tx["type"]?.toString() ?? "",
                     // tx["debit"]?.toString() ?? "",
                      tx["credit"]?.toString() ?? "",
                      tx["total"]?.toString() ?? "",
                    ]
                ],
                headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, fontSize: 10),
                cellStyle: pw.TextStyle(fontSize: 10),
                border: pw.TableBorder.all(),
              ),
              pw.SizedBox(height: 15),
              pw.Text("Total: $totalCollection",
                  style: pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold)),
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

    final totalCollection =
        ledgerData?["summary"]?["total_collection"]?.toString() ?? "0";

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
          "Ledger View",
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
              ? const Center(
                  child: Text("No ledger data found for this subscriber"))
              : Padding(
                  padding: EdgeInsets.all(width * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer Info Box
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
                              ledgerData!["customer_info"]["sub_name"]
                                      ?.toString() ??
                                  "",
                              "From Date:",
                              ledgerData!["customer_info"]["cd_date"] ?? "",
                            ),
                            _buildInfoRow(
                              width,
                              "Loan ID:",
                              ledgerData!["customer_info"]["ticket_no"]
                                      ?.toString() ??
                                  "",
                              "To Date:",
                              ledgerData!["customer_info"]["td_date"] ?? "",
                            ),
                            _buildInfoRow(
                              width,
                              "Loan Type:",
                              ledgerData!["customer_info"]["group_info"] ?? "",
                              "",
                              "",
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: height * 0.02),

                      // Transactions Table
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: 850,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: Table(
                                border: TableBorder.all(
                                    color: Colors.black54, width: 1),
                                columnWidths: const {
                                  0: FixedColumnWidth(50),
                                  1: FixedColumnWidth(90),
                                  2: FixedColumnWidth(120),
                                  3: FixedColumnWidth(120),
                                  4: FixedColumnWidth(120),
                                  5: FixedColumnWidth(120),
                                },
                                children: [
                                  TableRow(
                                    decoration: const BoxDecoration(
                                        color: Color(0xff1A237E)),
                                    children: [
                                      _buildCell(width, "S.No",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Date",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Type",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      // _buildCell(width, "Debit",
                                      //     weight: FontWeight.bold,
                                      //     color: Colors.white),
                                      _buildCell(width, "Receipt No",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Credit",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                      _buildCell(width, "Total",
                                          weight: FontWeight.bold,
                                          color: Colors.white),
                                    ],
                                  ),
                                  if ((ledgerData!["transactions"] ?? [])
                                      .isEmpty)
                                    TableRow(
                                      children: List.generate(
                                          6, (index) => _buildCell(width, "")),
                                    ),
                                  for (var tx
                                      in ledgerData!["transactions"] ?? [])
                                    TableRow(
                                      children: [
                                        _buildCell(
                                            width, tx["sno"]?.toString() ?? ""),
                                        _buildCell(
                                            width, tx["date"]?.toString() ?? ""),
                                        _buildCell(width,
                                            tx["type"]?.toString() ?? ""),
                                        // _buildCell(width,
                                        //     tx["debit"]?.toString() ?? ""),
                                         _buildCell(width,
                                            tx["receipt_no"]?.toString() ?? ""),
                                        _buildCell(width,
                                            tx["credit"]?.toString() ?? ""),
                                        _buildCell(
                                            width, tx["total"]?.toString() ?? ""),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: height * 0.02),

                      // Total Collection
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          "Total : $totalCollection",
                          style: GoogleFonts.nunito(
                            fontSize: width * 0.045,
                            fontWeight: FontWeight.bold,
                            color: Colors.black
                          ),
                        ),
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