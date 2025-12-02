// lib/models/printer_service.dart
// UNIVERSAL PRINTER SERVICE — ZCS (text) + Bluetooth ESC/POS
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

// ZCS wrapper (platform channel implemented separately)
import 'package:microfinsoft_flutter/models/service/zcs_printer.dart';

/// -----------------------------
/// Number to words (Indian)
/// -----------------------------
String _convertToWords(String amount) {
  try {
    final cleaned = amount.trim().replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(cleaned) ?? 0;

    if (value == 0) return "Zero Rupees Only";

    const units = [
      "",
      "One",
      "Two",
      "Three",
      "Four",
      "Five",
      "Six",
      "Seven",
      "Eight",
      "Nine",
      "Ten",
      "Eleven",
      "Twelve",
      "Thirteen",
      "Fourteen",
      "Fifteen",
      "Sixteen",
      "Seventeen",
      "Eighteen",
      "Nineteen"
    ];

    const tens = [
      "",
      "",
      "Twenty",
      "Thirty",
      "Forty",
      "Fifty",
      "Sixty",
      "Seventy",
      "Eighty",
      "Ninety"
    ];

    String convert(int n) {
      if (n < 20) return units[n];
      if (n < 100) return "${tens[n ~/ 10]} ${units[n % 10]}".trim();
      if (n < 1000) return "${units[n ~/ 100]} Hundred ${convert(n % 100)}".trim();
      if (n < 100000) return "${convert(n ~/ 1000)} Thousand ${convert(n % 1000)}".trim();
      if (n < 10000000) return "${convert(n ~/ 100000)} Lakh ${convert(n % 100000)}".trim();
      return "${convert(n ~/ 10000000)} Crore ${convert(n % 10000000)}".trim();
    }

    final result = convert(value).trim();
    return "$result Rupees Only";
  } catch (_) {
    return "Invalid Amount";
  }
}

/// -----------------------------
/// Printer Service
/// -----------------------------
class PrinterService {
  PrinterService._();
  static final PrinterService instance = PrinterService._();

  String? _mac;
  bool _isConnected = false;

  // ZCS detection flag (should be set via detectZcsPrinter())
  static bool isZcsPrinter = false;

  // default paper size for ESC/POS generator
  PaperSize paperSize = PaperSize.mm58;
  String? lastBluetoothName;

  // --------- detect ZCS (call once at app startup) ----------
  static Future<void> detectZcsPrinter() async {
    try {
      final ok = await ZcsPrinter.isAvailable();
      isZcsPrinter = ok;
      if (ok) {
        PrinterService.instance.paperSize = PaperSize.mm80;
      }
    } catch (_) {
      isZcsPrinter = false;
    }
  }

  // --------- bluetooth helpers ----------
  void setMac(String mac) => _mac = mac;
  void autoDetectPaperSize(String? name) {
    if (isZcsPrinter) {
      paperSize = PaperSize.mm80;
      return;
    }
    if (name == null) {
      paperSize = PaperSize.mm58;
      return;
    }
    final m = name.toLowerCase();
    if (m.contains("80") || m.contains("3") || m.contains("pos")) {
      paperSize = PaperSize.mm80;
    } else {
      paperSize = PaperSize.mm58;
    }
  }

  Future<bool> connect(String mac, {String? deviceName}) async {
    try {
      final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
      if (ok) {
        _isConnected = true;
        _mac = mac;
        autoDetectPaperSize(deviceName);
        lastBluetoothName = deviceName;
      } else {
        _isConnected = false;
      }
      return ok;
    } catch (e) {
      debugPrint("connect error: $e");
      _isConnected = false;
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (_) {}
    _isConnected = false;
  }

  Future<bool> _ensureConnected() async {
    if (_isConnected) return true;
    final prefs = await SharedPreferences.getInstance();
    _mac ??= prefs.getString("printer_mac");
    final name = prefs.getString("printer_name");
    if (_mac == null) return false;
    return await connect(_mac!, deviceName: name);
  }

  Future<bool> checkPrinterConnection() async {
    try {
      if (isZcsPrinter) return true;
      final st = await PrintBluetoothThermal.connectionStatus;
      _isConnected = st ?? false;
      return st ?? false;
    } catch (_) {
      return false;
    }
  }

  // --------- company info ----------
  Future<Map<String, String>> _getCompany() async {
    final prefs = await SharedPreferences.getInstance();
    dynamic com = prefs.get("com_data");
    dynamic usr = prefs.get("user_data");

    String name = "", phone = "", addr = "", agent = "";

    try {
      if (com is String) com = json.decode(com);
      if (com is Map) {
        name = (com["name"] ?? "").toString();
        phone = (com["phone"] ?? "").toString();
        addr = (com["address"] ?? "").toString();
      }
    } catch (_) {}

    try {
      if (usr is String) usr = json.decode(usr);
      if (usr is Map) {
        agent = (usr["name"] ?? "").toString();
      }
    } catch (_) {}

    return {"name": name, "phone": phone, "address": addr, "agent": agent};
  }

  // ---------- helpers for text formatting ----------
  int _cols() => paperSize == PaperSize.mm80 ? 48 : 32;

  String _repeat(String s, int n) => List.filled(n, s).join();
  String _lineSep() => _repeat('-', _cols());

  String _safeTruncate(String? s, int maxLen) {
    if (s == null) return '';
    return s.length <= maxLen ? s : s.substring(0, maxLen);
  }

  String _safePadRight(String? s, int w) {
    final str = s ?? '';
    if (str.length >= w) return _safeTruncate(str, w);
    return str + _repeat(' ', w - str.length);
  }

  String _safePadLeft(String? s, int w) {
    final str = s ?? '';
    if (str.length >= w) return _safeTruncate(str, w);
    return _repeat(' ', w - str.length) + str;
  }

  /// Wrap words into lines <= width, never split words unless a single word > width
  List<String> _wrap(String? txt, int width) {
    if (txt == null || txt.trim().isEmpty) return [];
    final words = txt.trim().split(RegExp(r'\s+'));
    final out = <String>[];
    String cur = '';

    for (final w in words) {
      final test = cur.isEmpty ? w : "$cur $w";
      if (test.length <= width) {
        cur = test;
      } else {
        if (cur.isNotEmpty) out.add(cur);
        cur = w.length > width ? _safeTruncate(w, width) : w;
      }
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  String _centerText(String s, int cols) {
    final cut = _safeTruncate(s, cols);
    final pad = ((cols - cut.length) / 2).floor();
    return "${' ' * pad}$cut";
  }

  String _alignLeftRight(String? left, String? right, int cols) {
    final L = (left ?? '').trim();
    final R = (right ?? '').trim();
    final space = cols - L.length - R.length;
    if (space <= 0) {
      // Not enough room — truncate right side safely
      final allowedRight = (cols - L.length - 1).clamp(0, cols);
      final r = allowedRight > 0 ? _safeTruncate(R, allowedRight) : '';
      return "$L ${r}";
    }
    return L + (' ' * space) + R;
  }

  // ---------- Build ESC/POS bytes helper ----------
  Map<String, dynamic> _buildEsc(Generator gen, List<int> esc, List<String> txt) {
    List<int> bytes = [];
    bytes += gen.reset();
    bytes += esc;
    bytes += gen.feed(3);
    try {
      bytes += gen.cut();
    } catch (_) {}
    return {"bytes": bytes, "text": txt.join("\n")};
  }

  // ---------- Build text-only receipt for ZCS (48 chars) ----------
  /// ZCS printers: must be pure text. We'll return a single string (with \n) to send to ZCS.
  String _buildZcsTextReceipt({
    required Map<String, String> company,
    required bool isReprint,
    required String date,
    required String time,
    required String receiptNo,
    required String customer,
    required String chitId,
    required String groupName,
    required String ticketNo,
    required String ticketQty,
    required String payMode,
    required String pbal,
    required String amount,
    required String amountWords,
    required String balance,
    required String remarks,
    required String agentName,
  }) {
    final cols = 48; // fixed 48 for ZCS text mode
    final lines = <String>[];

    // ===== FIXED HEADER: ALWAYS PRINT EXACT FORMAT REQUESTED BY USER =====
    // This overrides stored company/address/phone and prints the exact header:
    //     LOGANATHAN CHITS PRIVATE LIMITED
    //          Trichy Main Road, Vaiyampatti
    //            Tiruchirappalli - 621315
    //                 Ph: 8248614329
    // ------------------------------------------------
    //              DUPLICATE RECEIPT
    // ------------------------------------------------

    lines.add(_centerText("LOGANATHAN CHITS PRIVATE LIMITED", cols));
    lines.add(_centerText("Trichy Main Road, Vaiyampatti", cols));
    lines.add(_centerText("Tiruchirappalli - 621315", cols));
    lines.add(_centerText("Ph: 8248614329", cols));
    lines.add(_lineSep());
    lines.add(_centerText(isReprint ? "DUPLICATE RECEIPT" : "CHIT RECEIPT", cols));
    lines.add(_lineSep());

    // date/time on one line
    lines.add(_alignLeftRight(date, time, cols));
    lines.add('');

    // main rows: left label and right value
    lines.add(_alignLeftRight("Receipt No", receiptNo, cols));
    lines.add(_alignLeftRight("Customer", customer, cols));
    lines.add(_alignLeftRight("Chit ID", chitId, cols));
    lines.add(_alignLeftRight("Group Name", groupName, cols));
    if ((ticketNo).trim().isNotEmpty) lines.add(_alignLeftRight("Ticket No", ticketNo, cols));
    if ((ticketQty).trim().isNotEmpty) lines.add(_alignLeftRight("Ticket Qty", ticketQty, cols));
    lines.add(_alignLeftRight("Pay Mode", payMode, cols));
    lines.add(_alignLeftRight("Prev Bal", pbal.isEmpty ? "0" : pbal, cols));
    lines.add(_alignLeftRight("Amount", "Rs $amount", cols));

    // amount in words (wrap and center parentheses)
    final awText = amountWords;
    final awWrapped = _wrap(awText, cols - 4);
    for (final w in awWrapped) {
      lines.add(_centerText("(${w.trim()})", cols));
    }

    lines.add(_lineSep());
    lines.add(_alignLeftRight("Balance", "Rs $balance", cols));
    lines.add(_lineSep());

    if ((remarks).trim().isNotEmpty) {
      final remarkLines = _wrap(remarks, cols - 10);
      final first = remarkLines.isEmpty ? "" : remarkLines.first;
      lines.add(_alignLeftRight("Remarks", first, cols));
      for (var i = 1; i < remarkLines.length; i++) {
        lines.add(_safePadRight(remarkLines[i], cols));
      }
      lines.add(_lineSep());
    }

    lines.add(_centerText("THANK YOU", cols));
    if ((agentName).trim().isNotEmpty) {
      lines.add(_centerText("AGENT : $agentName", cols));
    }

    // End of receipt: small gap
    lines.add('');
    return lines.join('\n') + '\n';
  }

  // ---------- unifiedPrint: ZCS -> text; Bluetooth -> ESC bytes ----------
  Future<bool> unifiedPrint({
    required String textVersion, // only used for zcs if passed
    required List<int> escBytes,
    bool forceBluetooth = false,
  }) async {
    try {
      // If device is ZCS and not forced to Bluetooth: send text only
      if (isZcsPrinter && !forceBluetooth) {
        final txt = textVersion;
        final ok = await ZcsPrinter.printText(txt);
        if (!ok) debugPrint("ZCS printText returned false");
        return ok;
      }

      // Bluetooth path
      if (!await _ensureConnected()) return false;

      final ok = await PrintBluetoothThermal.writeBytes(escBytes);
      await Future.delayed(const Duration(milliseconds: 200));
      await disconnect();
      return ok;
    } catch (e) {
      debugPrint("unifiedPrint error: $e");
      return false;
    }
  }

  // ---------- High-level printing methods (chit, loan, collection) ----------

  // CHIT RECEIPT: builds both esc bytes and zcs text and prints accordingly
  Future<bool> printChitReceipt({
    required String customerName,
    required String receiptNo,
    required String chitId,
    required String groupName,
    required String ticketExt,
    required String ticketNo,
    required String ticketQty,
    required String payType,
    required String total,
    required String balanceAmount,
    required String remarks,
    required String pbalamt,
    required List<Map<String, String>> chitData,
    required String agentName,
    required bool isReprint,
  }) async {
    try {
      final info = await _getCompany();
      final profile = await CapabilityProfile.load();
      final gen = Generator(paperSize, profile);

      // Build ESC/POS content (for Bluetooth)
      final cols = _cols();
      List<int> esc = [];
      List<String> txt = [];

      void addCenterEsc(String s, {bool bold = false, int h = 1}) {
        final cut = _safeTruncate(s, cols);
        final pad = ((cols - cut.length) / 2).floor();
        txt.add("${' ' * pad}$cut");
        esc += gen.text(cut,
            styles: PosStyles(
                align: PosAlign.center, bold: bold, height: h == 2 ? PosTextSize.size2 : PosTextSize.size1));
      }

      void addLeftEsc(String s, {bool bold = false}) {
        final cut = _safeTruncate(s, cols);
        txt.add(_safePadRight(cut, cols));
        esc += gen.text(cut, styles: PosStyles(align: PosAlign.left, bold: bold));
      }

      void kvEsc(String k, String v) {
        const w = 14;
        final key = _safeTruncate(k.padRight(w), w);
        final val = v;
        final line = "$key: $val";
        final out = _safeTruncate(line, cols);
        txt.add(_safePadRight(out, cols));
        esc += gen.text(out);
      }

      // ESC/POS header: use stored info for ESC format (we keep ESC header dynamic)
      if ((info["name"] ?? '').isNotEmpty) addCenterEsc(info["name"]!, bold: true, h: 2);
      if ((info["address"] ?? '').isNotEmpty) addCenterEsc(info["address"]!);
      if ((info["phone"] ?? '').isNotEmpty) addCenterEsc("Ph: ${info["phone"]}");

      addLeftEsc(_lineSep());
      addCenterEsc(isReprint ? "DUPLICATE RECEIPT" : "CHIT RECEIPT", bold: true);

      final d = DateFormat("dd/MM/yyyy").format(DateTime.now());
      final t = DateFormat("HH:mm:ss").format(DateTime.now());
      addLeftEsc("$d   $t");

      kvEsc("Receipt No", receiptNo);
      kvEsc("Customer", customerName);
      kvEsc("Chit ID", chitId);

      final grp = ticketExt.isEmpty ? groupName : "$groupName - $ticketExt";
      kvEsc("Group Name", grp);

      if (ticketNo.isNotEmpty) kvEsc("Ticket No", ticketNo);
      if (ticketQty.isNotEmpty) kvEsc("Ticket Qty", ticketQty);

      kvEsc("Pay Mode", payType);
      kvEsc("Prev Bal", pbalamt.isEmpty ? "0" : pbalamt);
      kvEsc("Amount", "Rs $total");

      final words = _convertToWords(total).toUpperCase();
      final wrapLines = _wrap(words, cols - 4);
      for (final w in wrapLines) addCenterEsc("(${w.trim()})");

      addLeftEsc(_lineSep());
      kvEsc("Balance", "Rs $balanceAmount");
      addLeftEsc(_lineSep());

      if (remarks.isNotEmpty) kvEsc("Remarks", remarks);

      addCenterEsc("THANK YOU");
      final ag = agentName.isNotEmpty ? agentName : (info["agent"] ?? '');
      if (ag.isNotEmpty) addCenterEsc("AGENT : $ag");

      final builtEsc = _buildEsc(gen, esc, txt);

      // Build ZCS text version (48 columns) - uses the FIXED header enforced above
      final zcsText = _buildZcsTextReceipt(
        company: info,
        isReprint: isReprint,
        date: d,
        time: t,
        receiptNo: receiptNo,
        customer: customerName,
        chitId: chitId,
        groupName: grp,
        ticketNo: ticketNo,
        ticketQty: ticketQty,
        payMode: payType,
        pbal: pbalamt,
        amount: total,
        amountWords: _convertToWords(total).toUpperCase(),
        balance: balanceAmount,
        remarks: remarks,
        agentName: ag,
      );

      return await unifiedPrint(
  textVersion: zcsText,
  escBytes: isZcsPrinter ? [] : builtEsc["bytes"],
);

    } catch (e, st) {
      debugPrint("printChitReceipt error: $e\n$st");
      return false;
    }
  }

  // LOAN RECEIPT (same pattern)
  Future<bool> printLoanReceipt({
    required String customerName,
    required String receiptNo,
    required String loanId,
    required String groupName,
    required String ticketExt,
    required String payType,
    required String total,
    required String balanceAmount,
    required String remarks,
    required List<Map<String, String>> loanData,
  }) async {
    try {
      final info = await _getCompany();
      final profile = await CapabilityProfile.load();
      final gen = Generator(paperSize, profile);

      final cols = _cols();
      List<int> esc = [];
      List<String> txt = [];

      void addCenterEsc(String s, {bool bold = false}) {
        final cut = _safeTruncate(s, cols);
        final pad = ((cols - cut.length) / 2).floor();
        txt.add("${' ' * pad}$cut");
        esc += gen.text(cut, styles: PosStyles(align: PosAlign.center, bold: bold));
      }

      void addLeftEsc(String s) {
        final cut = _safeTruncate(s, cols);
        txt.add(_safePadRight(cut, cols));
        esc += gen.text(cut);
      }

      void kvEsc(String k, String v) {
        const w = 14;
        final key = _safeTruncate(k.padRight(w), w);
        final line = "$key: ${v}";
        final out = _safeTruncate(line, cols);
        txt.add(_safePadRight(out, cols));
        esc += gen.text(out);
      }

      if ((info["name"] ?? '').isNotEmpty) addCenterEsc(info["name"]!, bold: true);
      if ((info["address"] ?? '').isNotEmpty) addCenterEsc(info["address"]!);
      if ((info["phone"] ?? '').isNotEmpty) addCenterEsc("Ph: ${info["phone"]}");

      addLeftEsc(_lineSep());
      addCenterEsc("LOAN RECEIPT", bold: true);

      final d = DateFormat("dd/MM/yyyy").format(DateTime.now());
      final t = DateFormat("HH:mm:ss").format(DateTime.now());
      addCenterEsc("$d   $t");

      kvEsc("Receipt No", receiptNo);
      kvEsc("Customer", customerName);
      kvEsc("Loan ID", loanId);
      kvEsc("Pay Mode", payType);
      kvEsc("Amount", "Rs $total");

      final words = _convertToWords(total).toUpperCase();
      final wrapLines = _wrap(words, cols - 4);
      for (final w in wrapLines) addCenterEsc("(${w.trim()})");

      addLeftEsc(_lineSep());
      kvEsc("Balance", "Rs $balanceAmount");

      if (remarks.isNotEmpty) kvEsc("Remarks", remarks);

      addCenterEsc("THANK YOU");
      if ((info['agent'] ?? '').isNotEmpty) addCenterEsc("AGENT : ${info['agent']}");

      final builtEsc = _buildEsc(gen, esc, txt);

      // Build ZCS text for loan receipt (header still fixed)
      final zcsText = _buildZcsTextReceipt(
        company: info,
        isReprint: false,
        date: d,
        time: t,
        receiptNo: receiptNo,
        customer: customerName,
        chitId: loanId,
        groupName: groupName,
        ticketNo: ticketExt,
        ticketQty: '',
        payMode: payType,
        pbal: '',
        amount: total,
        amountWords: _convertToWords(total).toUpperCase(),
        balance: balanceAmount,
        remarks: remarks,
        agentName: info['agent'] ?? '',
      );return await unifiedPrint(
  textVersion: zcsText,
  escBytes: isZcsPrinter ? [] : builtEsc["bytes"],
);

    } catch (e, st) {
      debugPrint("printLoanReceipt error: $e\n$st");
      return false;
    }
  }

  // Collection report: will build ESC and ZCS text too
  Future<bool> printCombinedCollectionReport({
    required String reportType,
    required String date,
    required String totalAmount,
    required String totalReceipts,
    required String payTypeSummary,
    required String chequeCount,
    required String cashCount,
    required String chequeAmount,
    required String cashAmount,
    required List<Map<String, String>> collectionData,
    required String agentName,
  }) async {
    try {
      final info = await _getCompany();
      final profile = await CapabilityProfile.load();
      final gen = Generator(paperSize, profile);
      final cols = _cols();

      // ESC/POS build (simple)
      List<int> esc = [];
      List<String> txt = [];

      void addCenterEsc(String s, {bool bold = false}) {
        final cut = _safeTruncate(s, cols);
        final pad = ((cols - cut.length) / 2).floor();
        txt.add("${' ' * pad}$cut");
        esc += gen.text(cut, styles: PosStyles(align: PosAlign.center, bold: bold));
      }

      void addLeftEsc(String s) {
        final cut = _safeTruncate(s, cols);
        txt.add(_safePadRight(cut, cols));
        esc += gen.text(cut);
      }

      if ((info["name"] ?? '').isNotEmpty) addCenterEsc(info["name"]!, bold: true);
      if ((info["address"] ?? '').isNotEmpty) addCenterEsc(info["address"]!);
      if ((info["phone"] ?? '').isNotEmpty) addCenterEsc("Ph: ${info["phone"]}");

      addLeftEsc(_lineSep());
      addCenterEsc("$reportType", bold: true);
      addLeftEsc(date);

      // header built safely according to cols
      final header = cols == 32 ? "RCPT  NAME        AMT" : "RCPT    NAME                AMT";
      addLeftEsc(_safeTruncate(header, cols));
      addLeftEsc(_lineSep());

      for (final row in collectionData) {
        final r = _safePadRight((row["receipt"] ?? '').toString(), 6);
        final nameWidth = cols == 32 ? 18 : (cols - 6 - 6); // dynamic
        final n = (row["name"] ?? '').toString();
        final nameField = n.length > nameWidth ? _safeTruncate(n, nameWidth) : _safePadRight(n, nameWidth);
        final amt = _safePadLeft((row["amount"] ?? '').toString(), 6);
        final line = _safeTruncate((r + nameField + amt), cols);
        addLeftEsc(line);
      }

      addLeftEsc(_lineSep());
      addLeftEsc("Total Receipts : $totalReceipts");
      addLeftEsc("Total Amount   : Rs $totalAmount");

      if ((payTypeSummary ?? '').isNotEmpty) {
        addLeftEsc(_lineSep());
        addCenterEsc("PAYMENT SUMMARY", bold: true);
        if ((cashCount ?? '').isNotEmpty) addLeftEsc("Cash ($cashCount): Rs $cashAmount");
        if ((chequeCount ?? '').isNotEmpty) addLeftEsc("Cheque ($chequeCount): Rs $chequeAmount");
      }

      addCenterEsc("THANK YOU");
      final ag = agentName.isNotEmpty ? agentName : (info["agent"] ?? '');
      if (ag.isNotEmpty) addCenterEsc("AGENT : $ag");

      final builtEsc = _buildEsc(gen, esc, txt);

      // Build ZCS text version for collection report (48 cols) — header fixed
      final colsZcs = 48;
      final zLines = <String>[];

      // Fixed header for collection report as well
      zLines.add(_centerText("LOGANATHAN CHITS PRIVATE LIMITED", colsZcs));
      zLines.add(_centerText("Trichy Main Road, Vaiyampatti", colsZcs));
      zLines.add(_centerText("Tiruchirappalli - 621315", colsZcs));
      zLines.add(_centerText("Ph: 8248614329", colsZcs));
      zLines.add(_lineSep());

      zLines.add(_centerText("$reportType COLLECTION REPORT", colsZcs));
      zLines.add(_centerText(date, colsZcs));
      zLines.add(_lineSep());

      // header line (safe widths)
      final rWidth = 6;
      final aWidth = 8;
      final nameWidth = colsZcs - rWidth - aWidth;
      zLines.add(_safePadRight("RCPT", rWidth) + _safePadRight("NAME", nameWidth) + _safePadLeft("AMT", aWidth));

      for (final row in collectionData) {
        final r = _safePadRight((row["receipt"] ?? '').toString(), rWidth).substring(0, rWidth);
        final n = _safePadRight((row["name"] ?? '').toString(), nameWidth).substring(0, nameWidth);
        final a = _safePadLeft((row["amount"] ?? '').toString(), aWidth).substring(0, aWidth);
        zLines.add("$r$n$a");
      }

      zLines.add(_lineSep());
      zLines.add("Total Receipts : $totalReceipts");
      zLines.add("Total Amount   : Rs $totalAmount");
      zLines.add(_lineSep());
      zLines.add(_centerText("PAYMENT SUMMARY", colsZcs));
      if ((cashCount ?? '').isNotEmpty) zLines.add("Cash ($cashCount): Rs $cashAmount");
      if ((chequeCount ?? '').isNotEmpty) zLines.add("Cheque ($chequeCount): Rs $chequeAmount");
      zLines.add('');
      if (ag.isNotEmpty) zLines.add(_centerText("AGENT : $ag", colsZcs));

      final zcsText = zLines.join('\n') + '\n';

      // print appropriate format
      return await unifiedPrint(
  textVersion: zcsText,
  escBytes: isZcsPrinter ? [] : builtEsc["bytes"],
);

    } catch (e, st) {
      debugPrint("printCombinedCollectionReport error: $e\n$st");
      return false;
    }
  }

  // ---------- small debug helpers ----------
  Future<void> debugStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    debugPrint("Company Data: ${prefs.get("com_data")}");
    debugPrint("User Data: ${prefs.get("user_data")}");
  }
}
