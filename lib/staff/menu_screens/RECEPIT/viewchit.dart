// lib/staff/menu_screens/CHIT/viewchit_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------- MODEL ----------------------
class ChitCollection {
  final int id;
  final String date;
  final String name;
  final String mobile;
  final String address;
  final String grpName;
  final String grpNo;
  final int chitId;
  final String chqDate;
  final double amount;
  final String balance;
  final String remarks;
  final String route;
  final String agent;
  final int payAcc;
  final int pType;
  final String rType;
  final String colType;
  final String time;
  final int uid;
  final String ticketQty;
  final String ticketExt;
  final String ticketNo;
  final String pbalamt;

  ChitCollection({
    required this.id,
    required this.date,
    required this.name,
    required this.mobile,
    required this.address,
    required this.grpName,
    required this.grpNo,
    required this.chitId,
    required this.chqDate,
    required this.amount,
    required this.balance,
    required this.remarks,
    required this.route,
    required this.agent,
    required this.payAcc,
    required this.pType,
    required this.rType,
    required this.colType,
    required this.time,
    required this.uid,
    required this.ticketQty,
    required this.ticketExt,
    required this.ticketNo,
    required this.pbalamt,
  });

  factory ChitCollection.fromJson(Map<String, dynamic> json) {
    return ChitCollection(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      date: json['date']?.toString() ?? '',
      name: (json['name']?.toString() ?? '').trim().isEmpty ? 'N/A' : json['name'].toString(),
      mobile: (json['mobile']?.toString() ?? '').trim().isEmpty ? 'N/A' : json['mobile'].toString(),
      address: (json['address']?.toString() ?? '').trim().isEmpty ? 'N/A' : json['address'].toString(),
      grpName: json['grp_name']?.toString() ?? 'N/A',
      grpNo: json['grp_no']?.toString() ?? '',
      chitId: json['chit_id'] is int ? json['chit_id'] : int.tryParse(json['chit_id'].toString()) ?? 0,
      chqDate: json['chq_date']?.toString() ?? '',
      amount: (json['amount'] is double
          ? json['amount']
          : json['amount'] is int
              ? (json['amount'] as int).toDouble()
              : double.tryParse(json['amount'].toString()) ?? 0.0),
      balance: json['balance']?.toString() ?? 'N/A',
      remarks: json['remarks']?.toString() ?? '',
      route: json['route']?.toString() ?? '',
      agent: json['agent']?.toString() ?? '',
      payAcc: json['pay_acc'] is int ? json['pay_acc'] : int.tryParse(json['pay_acc'].toString()) ?? 0,
      pType: json['p_type'] is int ? json['p_type'] : int.tryParse(json['p_type'].toString()) ?? 0,
      rType: json['r_type']?.toString() ?? '',
      colType: json['col_type']?.toString() ?? '',
      time: json['time']?.toString() ?? '',
      uid: json['uid'] is int ? json['uid'] : int.tryParse(json['uid'].toString()) ?? 0,

      // ✅ Ticket fields with null-safe handling
      ticketQty: json['ticket_qty'] == null
          ? '0'
          : json['ticket_qty'].toString().trim().isEmpty
              ? '0'
              : json['ticket_qty'].toString(),
      ticketExt: json['ticket_ext'] == null
          ? 'N/A'
          : json['ticket_ext'].toString().trim().isEmpty
              ? 'N/A'
              : json['ticket_ext'].toString(),
      ticketNo: json['ticket_no'] == null
          ? 'N/A'
          : json['ticket_no'].toString().trim().isEmpty
              ? 'N/A'
              : json['ticket_no'].toString(),

      // ✅ Optional field
      pbalamt: json['p_bal_amt']?.toString() ?? 'N/A',
    );
  }
}

// ---------------------- PAYMENT TYPE MODEL ----------------------
class PaymentType {
  final int id;
  final String name;

  PaymentType({required this.id, required this.name});

  factory PaymentType.fromJson(Map<String, dynamic> json) {
    return PaymentType(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      name: json['name']?.toString() ?? 'N/A',
    );
  }
}

// ---------------------- MAIN SCREEN ----------------------
class ViewchitScreen extends StatefulWidget {
  const ViewchitScreen({super.key});

  @override
  State<ViewchitScreen> createState() => _ViewchitScreenState();
}

class _ViewchitScreenState extends State<ViewchitScreen> {
  List<ChitCollection> _allCollections = [];
  List<ChitCollection> _filteredCollections = [];
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();
  Map<int, String> _payTypeMap = {};

  static const String chitApiUrl = 'https://chitsoft.in/wapp/api/chit_api/';
  static const String payTypeApiUrl = 'https://chitsoft.in/wapp/api/chit_api/';
  static const String chitType = '96';
  static const String payTypeType = '80';

  @override
  void initState() {
    super.initState();
    _fetchPaymentTypes().then((_) => _fetchChitCollection());
    _searchController.addListener(_filterCollections);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPaymentTypes() async {
    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final response = await http.post(
        Uri.parse(payTypeApiUrl),
        body: {'cid': cid, 'lt': lt, 'ln': ln, 'device_id': deviceId, 'uid': uid, 'type': payTypeType},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        if (jsonResponse['status'] == true) {
          List<dynamic> data = jsonResponse['data'];
          _payTypeMap = {
            for (var item in data)
              (item['id'] is int ? item['id'] : int.tryParse(item['id'].toString()) ?? 0):
                  item['name']?.toString() ?? 'N/A',
          };
        }
      }
    } catch (e) {
      debugPrint("Failed to fetch payment types: $e");
    }
  }

  Future<void> _fetchChitCollection() async {
    setState(() {
      _isLoading = true;
      _allCollections = [];
      _filteredCollections = [];
    });

    try {
      final cid = await AuthService.getCid() ?? '';
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final now = DateTime.now();
      final currentDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final response = await http.post(
        Uri.parse(chitApiUrl),
        body: {'cid': cid, 'lt': lt, 'ln': ln, 'device_id': deviceId, 'uid': uid, 'type': chitType, 'date': currentDate},
      );
  debugPrint('Response status: ${response.statusCode}');
debugPrint('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);
        if (jsonResponse['status'] == true) {
          List<dynamic> data = jsonResponse['data'];
          setState(() {
            _allCollections = data.map((item) => ChitCollection.fromJson(item)).toList();
            _filteredCollections = _allCollections;
          });
        } else {
          _showErrorSnackbar('Error: ${jsonResponse['message']}');
        }
      } else {
        _showErrorSnackbar('Server Error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorSnackbar('Failed to fetch data. Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterCollections() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredCollections = _allCollections.where((item) {
        final isMatchByChitId = item.chitId.toString().contains(query);
        final isMatchByName = item.name.toLowerCase().contains(query);
        return isMatchByChitId || isMatchByName;
      }).toList();
    });
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Chit Receipt view",
            style: GoogleFonts.nunito(color: const Color(0xff1A237E), fontSize: width * 0.050)),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Search by Chit ID or Name",
              hintStyle: GoogleFonts.nunito(),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              prefixIcon: const Icon(Icons.search, color: Color(0xff1A237E)),
            ),
          ),
          SizedBox(height: height * 0.02),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xff1A237E)))
                : _filteredCollections.isEmpty
                    ? Center(
                        child: Text("No records found",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(fontSize: width * 0.045, color: Colors.grey[600])),
                      )
                    : ListView.builder(
                        itemCount: _filteredCollections.length,
                        itemBuilder: (context, index) {
                          var item = _filteredCollections[index];
                          return Card(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side: const BorderSide(color: Colors.black, width: 1)),
                            margin: EdgeInsets.only(bottom: height * 0.015),
                            child: Padding(
                              padding: EdgeInsets.all(width * 0.04),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Icon(Icons.person_pin_circle,
                                      color: const Color(0xff1A237E), size: width * 0.05),
                                  const SizedBox(width: 6),
                                  Text("Chit ID: ${item.chitId}",
                                      style: GoogleFonts.nunito(fontSize: width * 0.04, color: Colors.black)),
                                ]),
                                Row(children: [
                                  Icon(Icons.person, color: const Color(0xff1A237E), size: width * 0.05),
                                  const SizedBox(width: 6),
                                  Text("Name: ${item.name}",
                                      style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                ]),
                                Row(children: [
                                  Icon(Icons.calendar_month,
                                      color: const Color(0xff1A237E), size: width * 0.05),
                                  const SizedBox(width: 6),
                                  Text("Date: ${item.date}",
                                      style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                ]),
                                if (item.pbalamt.isNotEmpty && item.pbalamt != "N/A")
                                  Row(children: [
                                    Icon(Icons.account_balance_wallet,
                                        color: const Color(0xff1A237E), size: width * 0.05),
                                    const SizedBox(width: 6),
                                    Text("Prev Balance: ${item.pbalamt}",
                                        style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                  ]),
                                Row(children: [
                                  Icon(Icons.phone_android_rounded,
                                      color: const Color(0xff1A237E), size: width * 0.05),
                                  const SizedBox(width: 6),
                                  Text("Mobile: ${item.mobile}",
                                      style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                ]),
                                Row(children: [
                                  Icon(Icons.location_on,
                                      color: const Color(0xff1A237E), size: width * 0.05),
                                  const SizedBox(width: 6),
                                  Text("Address: ${item.address}",
                                      style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                ]),
                                if (item.ticketNo.isNotEmpty && item.ticketNo != "N/A")
                                  Row(children: [
                                    Icon(Icons.confirmation_number,
                                        color: const Color(0xff1A237E), size: width * 0.05),
                                    const SizedBox(width: 6),
                                    Text("Ticket No: ${item.ticketNo}",
                                        style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                  ]),
                                if (item.ticketQty.isNotEmpty &&
                                    item.ticketQty != "N/A" &&
                                    item.ticketQty != "0")
                                  Row(children: [
                                    Icon(Icons.format_list_numbered,
                                        color: const Color(0xff1A237E), size: width * 0.05),
                                    const SizedBox(width: 6),
                                    Text("Ticket Qty: ${item.ticketQty}",
                                        style: GoogleFonts.nunito(fontSize: width * 0.038)),
                                  ]),
                                SizedBox(height: height * 0.01),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) => ChitCollectionDetailScreen(
                                                  chit: item, payTypeMap: _payTypeMap)));
                                    },
                                    child: Text("View Full Detail »",
                                        style: GoogleFonts.nunito(
                                            color: const Color(0xff1A237E),
                                            decoration: TextDecoration.underline)),
                                  ),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

// ---------------------- DETAIL SCREEN ----------------------
class ChitCollectionDetailScreen extends StatefulWidget {
  final ChitCollection chit;
  final Map<int, String> payTypeMap;
  const ChitCollectionDetailScreen({super.key, required this.chit, required this.payTypeMap});

  @override
  State<ChitCollectionDetailScreen> createState() => _ChitCollectionDetailScreenState();
}

class _ChitCollectionDetailScreenState extends State<ChitCollectionDetailScreen> {
  bool _isPrinting = false;

  Future<void> _printReceipt() async {
    setState(() => _isPrinting = true);

    try {
      bool isConnected = await PrinterService.instance.checkPrinterConnection();
      if (!isConnected) {
        final prefs = await SharedPreferences.getInstance();
        final String? savedMac = prefs.getString("printer_mac");
        if (savedMac != null) {
          isConnected = await PrinterService.instance.connect(savedMac);
        }
        if (!isConnected) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Printer not connected.')));
          return;
        }
      }

      final chitRow = {
        "chit": widget.chit.chitId.toString(),
        "name": widget.chit.name,
        "amt": widget.chit.amount.toString(),
        'p_bal_amt': widget.chit.pbalamt.toString(),
        "ticket_qty": widget.chit.ticketQty,
        "ticket_ext": widget.chit.ticketExt,
        "ticket_no": widget.chit.ticketNo,
      };

      String ticketQty = widget.chit.ticketQty.toString();
      String ticketExt = widget.chit.ticketExt.toString();
      String ticketNo = widget.chit.ticketNo.toString();

      bool printSuccess = await PrinterService.instance.printChitReceipt(
        customerName: widget.chit.name,
        receiptNo: widget.chit.id.toString(),
        chitId: widget.chit.chitId.toString(),
        groupName: widget.chit.grpName,
        ticketExt: ticketExt,
        ticketNo: ticketNo,
        ticketQty: ticketQty,
        payType: widget.payTypeMap[widget.chit.pType] ?? widget.chit.pType.toString(),
        total: widget.chit.amount.toString(),
        balanceAmount: widget.chit.balance.isNotEmpty ? widget.chit.balance : "N/A",
        remarks: widget.chit.remarks.isNotEmpty ? widget.chit.remarks : "N/A",
        chitData: [chitRow],
        agentName: widget.chit.agent,
        isReprint: true,
        pbalamt: widget.chit.pbalamt.toString(),
      );

      if (printSuccess) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Receipt printed successfully')));
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Failed to print receipt')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Printing failed: $e')));
    } finally {
      await PrinterService.instance.disconnect();
      setState(() => _isPrinting = false);
    }
  }

  Widget buildDetailRow(
      IconData icon, String title, String value, double width, double height) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height * 0.007),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: const Color(0xff1A237E), size: width * 0.05),
        SizedBox(width: width * 0.02),
        SizedBox(
          width: width * 0.25,
          child: Text(title,
              style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w600,
                  fontSize: width * 0.038,
                  color: const Color(0xff1A237E))),
        ),
        Expanded(
            child: Text(value,
                style:
                    GoogleFonts.nunito(fontSize: width * 0.038, color: Colors.black87))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
              onPressed: () => Navigator.pop(context)),
          title: Text("Chit Receipt Detail",
              style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E), fontSize: width * 0.050))),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Card(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: Colors.black54, width: 1)),
          child: Padding(
            padding: EdgeInsets.all(width * 0.04),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                buildDetailRow(Icons.person_pin_circle, "Chit ID",
                    widget.chit.chitId.toString(), width, height),
                buildDetailRow(Icons.person, "Name", widget.chit.name, width, height),
                buildDetailRow(Icons.phone_android_rounded, "Mobile",
                    widget.chit.mobile, width, height),
                buildDetailRow(Icons.location_on, "Address", widget.chit.address,
                    width, height),
                buildDetailRow(Icons.groups_rounded, "Group", widget.chit.grpName,
                    width, height),
                if (widget.chit.pbalamt.isNotEmpty && widget.chit.pbalamt != "N/A")
                  buildDetailRow(Icons.account_balance_wallet, "Prev Balance",
                      widget.chit.pbalamt, width, height),
                buildDetailRow(Icons.attach_money, "Amount", '₹${widget.chit.amount}',
                    width, height),
                buildDetailRow(Icons.note, "Remarks", widget.chit.remarks, width, height),
                buildDetailRow(
                    Icons.payment,
                    "Payment Type",
                    widget.payTypeMap[widget.chit.pType] ??
                        widget.chit.pType.toString(),
                    width,
                    height),
                buildDetailRow(Icons.calendar_month, "Date", widget.chit.date, width, height),
                if (widget.chit.ticketNo.isNotEmpty && widget.chit.ticketNo != "N/A")
                  buildDetailRow(Icons.confirmation_number, "Ticket No",
                      widget.chit.ticketNo, width, height),
                if (widget.chit.ticketExt.isNotEmpty && widget.chit.ticketExt != "N/A")
                  buildDetailRow(Icons.receipt_long, "Ticket Ext",
                      widget.chit.ticketExt, width, height),
                if (widget.chit.ticketQty.isNotEmpty &&
                    widget.chit.ticketQty != "N/A" &&
                    widget.chit.ticketQty != "0")
                  buildDetailRow(Icons.format_list_numbered, "Ticket Qty",
                      widget.chit.ticketQty, width, height),
                SizedBox(height: height * 0.03),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  InkWell(
                    onTap: _isPrinting ? null : _printReceipt,
                    child: Container(
                      width: width * 0.6,
                      height: height * 0.06,
                      decoration: BoxDecoration(
                          color: _isPrinting ? Colors.grey : Colors.orange,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xff1A237E))),
                      child: Center(
                        child: Text(_isPrinting ? "Printing..." : "RePrint Receipt",
                            style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: width * 0.035)),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}