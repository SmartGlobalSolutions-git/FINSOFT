// lib/models/printer_service.dart
// UNIVERSAL PRINTER SERVICE — ZCS (text) + Bluetooth ESC/POS
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:microfinsoft_flutter/models/Service/zcs_printer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

/// -----------------------------
/// Number to words (Indian)
/// -----------------------------
String _convertToWords(String amount) {
  try {
    amount = amount.trim();
    if (amount.isEmpty) return "Zero Rupees Only";

    double valueDouble =
        double.tryParse(amount.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0;
    int value = valueDouble.floor();

    if (value == 0) return "Zero Rupees Only";

    List<String> units = [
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
      "Nineteen",
    ];

    List<String> tens = [
      "",
      "",
      "Twenty",
      "Thirty",
      "Forty",
      "Fifty",
      "Sixty",
      "Seventy",
      "Eighty",
      "Ninety",
    ];

    String convert(int n) {
      if (n == 0) return "";
      if (n < 20) return units[n];
      if (n < 100) return "${tens[n ~/ 10]} ${units[n % 10]}".trim();
      if (n < 1000)
        return "${units[n ~/ 100]} Hundred ${convert(n % 100)}".trim();
      if (n < 100000)
        return "${convert(n ~/ 1000)} Thousand ${convert(n % 1000)}".trim();
      if (n < 10000000)
        return "${convert(n ~/ 100000)} Lakh ${convert(n % 100000)}".trim();
      return "${convert(n ~/ 10000000)} Crore ${convert(n % 10000000)}".trim();
    }

    String result = convert(value).trim();
    return value == 1 ? "$result Rupee Only" : "$result Rupees Only";
  } catch (e) {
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
      debugPrint("📠 Starting ZCS printer detection...");
      final ok = await ZcsPrinter.isAvailable();
      isZcsPrinter = ok;
      debugPrint("📠 ZCS printer detection result: $ok");
      if (ok) {
        PrinterService.instance.paperSize = PaperSize.mm80;
        debugPrint("📠 Set paper size to 80mm for ZCS printer");
      }
    } catch (e, st) {
      debugPrint("📠 ZCS detection error: $e\n$st");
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
        debugPrint("📠 Connected to Bluetooth printer: $deviceName ($mac)");
      } else {
        _isConnected = false;
        debugPrint("📠 Failed to connect to Bluetooth printer");
      }
      return ok;
    } catch (e) {
      debugPrint("📠 Bluetooth connect error: $e");
      _isConnected = false;
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
      debugPrint("📠 Disconnected from printer");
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
      if (isZcsPrinter) {
        debugPrint("📠 ZCS printer connection status: Always available");
        return true;
      }
      final st = await PrintBluetoothThermal.connectionStatus;
      _isConnected = st ?? false;
      debugPrint("📠 Bluetooth printer connection status: $_isConnected");
      return st ?? false;
    } catch (e) {
      debugPrint("📠 Check connection error: $e");
      return false;
    }
  }

  // --------- safe print with byte filtering ----------
  Future<bool> safePrint(List<int> bytes) async {
    try {
      // 🔹 Filter leading empty bytes but preserve essential commands
      List<int> filteredBytes = [];
      bool foundNonEmpty = false;

      for (int i = 0; i < bytes.length; i++) {
        int byte = bytes[i];
        if (!foundNonEmpty &&
            (byte == 0 || byte == 10 || byte == 13 || byte == 32)) {
          continue; // Skip leading empty bytes
        }
        foundNonEmpty = true;
        filteredBytes.add(byte);
      }

      // Remove trailing empty bytes but preserve cut command
      while (filteredBytes.isNotEmpty &&
          filteredBytes.last != 29 && // GS command
          filteredBytes.last != 27 && // ESC command
          (filteredBytes.last == 0 ||
              filteredBytes.last == 10 ||
              filteredBytes.last == 13 ||
              filteredBytes.last == 32)) {
        filteredBytes.removeLast();
      }

      if (filteredBytes.isEmpty) {
        debugPrint("⚠ Nothing to print (filtered all bytes)");
        return false;
      }

      // If ZCS printer, convert to text and print
      if (isZcsPrinter) {
        try {
          // Convert filtered bytes to text for ZCS printer
          String text = String.fromCharCodes(
            filteredBytes.where((b) => b >= 32 && b <= 126),
          );
          debugPrint(
            "📠 Converting bytes to text for ZCS: ${text.length} chars",
          );
          return await ZcsPrinter.printText(text);
        } catch (e) {
          debugPrint("❌ Error converting bytes to text for ZCS: $e");
          return false;
        }
      }

      // Bluetooth path
      if (!await _ensureConnected()) {
        debugPrint("⚠ Bluetooth printer not connected");
        return false;
      }

      debugPrint(
        "📠 Sending ${filteredBytes.length} bytes to Bluetooth printer",
      );
      final ok = await PrintBluetoothThermal.writeBytes(filteredBytes);
      debugPrint("📠 Bluetooth writeBytes result: $ok");

      await Future.delayed(const Duration(milliseconds: 200));
      await disconnect();
      return ok;
    } catch (e, st) {
      debugPrint("❌ safePrint error: $e\n$st");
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
        name = _clean(com["name"]);
        phone = _clean(com["phone"]);
        addr = _clean(com["address"]);
      }
    } catch (_) {}

    try {
      if (usr is String) usr = json.decode(usr);
      if (usr is Map) {
        agent = _clean(usr["name"]);
      }
    } catch (_) {}

    return {"name": name, "phone": phone, "address": addr, "agent": agent};
  }

  String _clean(dynamic value) {
    if (value == null) return "";

    final v = value.toString().trim();

    if (v.isEmpty ||
        v == "0" ||
        v == "0.0" ||
        v == "00" ||
        v.toLowerCase() == "null" ||
        v.toLowerCase() == "n/a" ||
        v.toLowerCase() == "nan" ||
        v.toLowerCase() == "none" ||
        v.toLowerCase() == "[]" || // Handle empty lists
        v.toLowerCase() == "{}") {
      // Handle empty maps
      return "";
    }

    return v;
  }

  // ---------- helpers for text formatting ----------
  int _cols() => paperSize == PaperSize.mm80 ? 48 : 32;

  String _repeat(String s, int n) => List.filled(n, s).join();
  String _lineSep() => _repeat('-', _cols());

  String _safeTruncate(String? s, int maxLen) {
    if (s == null) return '';
    return s.length <= maxLen ? s : s.substring(0, maxLen);
  }

  // ---------- Smart text alignment ----------
  String _alignBoth(String left, String right, {int maxChars = 32}) {
    // Clean both sides
    left = left.trim();
    right = right.trim();

    // Calculate available space for the right side
    int availableSpace = maxChars - left.length;

    // Ensure minimum spacing
    if (availableSpace < 3) availableSpace = 3;

    // If right text is too long, wrap it to avoid splitting words
    if (right.length > availableSpace) {
      // Wrap the right text without splitting words
      String wrappedRight = _wrapText(right, availableSpace);
      List<String> rightLines = wrappedRight.split('\n');

      // Return first line with proper alignment
      int spaceCount = maxChars - (left.length + rightLines[0].length);
      if (spaceCount < 1) spaceCount = 1;

      String firstLine = "$left${' ' * spaceCount}${rightLines[0]}";

      // If there are more lines, handle them separately
      if (rightLines.length > 1) {
        String remainingLines = rightLines.sublist(1).join('\n');
        return "$firstLine\n$remainingLines";
      }

      return firstLine;
    }

    int spaceCount = maxChars - (left.length + right.length);
    if (spaceCount < 1) spaceCount = 1;

    return "$left${' ' * spaceCount}$right";
  }

  String _alignBothAuto(String left, String right, PaperSize size) {
    int maxChars = (size == PaperSize.mm58) ? 32 : 48;
    return _alignBoth(left, right, maxChars: maxChars);
  }

  // ---------- Smart text wrapping ----------
  String _wrapText(String text, int maxLineLength) {
    if (text.length <= maxLineLength) return text;

    List<String> words = text.split(' ');
    List<String> lines = [];
    String currentLine = '';

    for (String word in words) {
      if ((currentLine + word).length <= maxLineLength) {
        if (currentLine.isEmpty) {
          currentLine = word;
        } else {
          currentLine += ' ' + word;
        }
      } else {
        if (currentLine.isNotEmpty) {
          lines.add(currentLine);
        }
        // If a single word is too long, we have to break it (rare case)
        if (word.length > maxLineLength) {
          // Break the long word with hyphen
          int breakPoint = maxLineLength - 1;
          lines.add(word.substring(0, breakPoint) + '-');
          currentLine = word.substring(breakPoint);
        } else {
          currentLine = word;
        }
      }
    }

    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines.join('\n');
  }

  // ---------- Process aligned text that might have multiple lines ----------
  List<int> _processAlignedText(
    Generator generator,
    String left,
    String right,
    PaperSize size,
  ) {
    List<int> bytes = [];
    int maxChars = (size == PaperSize.mm58) ? 32 : 48;

    String alignedText = _alignBoth(left, right, maxChars: maxChars);
    List<String> lines = alignedText.split('\n');

    for (String line in lines) {
      bytes += generator.text(line);
    }

    return bytes;
  }

  // ---------- Smart text truncation that preserves words ----------
  String _truncateText(
    String text,
    PaperSize size, {
    int maxLength58 = 20,
    int maxLength80 = 30,
  }) {
    int maxLength = (size == PaperSize.mm58) ? maxLength58 : maxLength80;
    if (text.length <= maxLength) return text;

    // Find the last space within maxLength to avoid breaking words
    String truncated = text.substring(0, maxLength);
    int lastSpace = truncated.lastIndexOf(' ');

    if (lastSpace > 0 && lastSpace > maxLength - 10) {
      // If we found a space and it's not too far from the end, truncate there
      return text.substring(0, lastSpace).trim() + '...';
    } else {
      // Otherwise, just truncate and add ellipsis
      return truncated.trim() + '...';
    }
  }

  // ---------- Better line breaking that preserves words ----------
  List<String> _breakTextIntoLines(String text, int maxLineLength) {
    List<String> lines = [];

    if (text.isEmpty) return lines;

    List<String> words = text.split(' ');
    String currentLine = '';

    for (String word in words) {
      // If adding the next word would exceed the line length
      if ((currentLine + ' ' + word).length > maxLineLength) {
        // If currentLine is not empty, add it to lines
        if (currentLine.isNotEmpty) {
          lines.add(currentLine);
          currentLine = word;
        } else {
          // If a single word is longer than maxLineLength, break it with hyphen
          if (word.length > maxLineLength) {
            int breakPoint = maxLineLength - 1;
            lines.add(word.substring(0, breakPoint) + '-');
            currentLine = word.substring(breakPoint);
          } else {
            currentLine = word;
          }
        }
      } else {
        // Add word to current line
        if (currentLine.isEmpty) {
          currentLine = word;
        } else {
          currentLine += ' ' + word;
        }
      }
    }

    // Add the last line if not empty
    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines;
  }

  // ---------- Header printing with proper word wrapping ----------
  List<int> _printHeader(Generator generator, Map<String, String> info) {
    List<int> bytes = [];
    bytes += generator.reset();

    final name = _clean(info['name']);
    final address = _clean(info['address']);
    final phone = _clean(info['phone']);

    bool hasHeader = false;

    if (name.isNotEmpty) {
      // Wrap company name properly to avoid splitting
      String wrappedName = _wrapText(
        name,
        paperSize == PaperSize.mm58 ? 30 : 46,
      );
      List<String> nameLines = wrappedName.split('\n');

      for (String line in nameLines) {
        bytes += generator.text(
          line,
          styles: PosStyles(
            align: PosAlign.center,
            height: PosTextSize.size2,
            bold: true,
          ),
        );
      }
      hasHeader = true;
    }

    if (address.isNotEmpty) {
      // Wrap address properly to avoid splitting
      String wrappedAddress = _wrapText(
        address,
        paperSize == PaperSize.mm58 ? 30 : 46,
      );
      List<String> addressLines = wrappedAddress.split('\n');

      for (String line in addressLines) {
        bytes += generator.text(
          line,
          styles: PosStyles(align: PosAlign.center),
        );
      }
      hasHeader = true;
    }

    if (phone.isNotEmpty) {
      bytes += generator.text(
        "Ph: $phone",
        styles: PosStyles(align: PosAlign.center),
      );
      hasHeader = true;
    }

    if (hasHeader) bytes += generator.hr();
    return bytes;
  }
void addCenteredWrappedText(
  List<String> lines,
  String text,
  int cols,
) {
  final wrapped = _breakTextIntoLines(text, cols);

  for (final line in wrapped) {
    lines.add(_centerText(line.trim(), cols));
  }
}

  // ---------- Build ZCS header (dynamic from company data) ----------
  List<String> _buildZcsHeader(Map<String, String> company) {
  final cols = 48;
  final lines = <String>[];

  final name = company['name'] ?? '';
  final address = company['address'] ?? '';
  final phone = company['phone'] ?? '';

  if (name.isNotEmpty) {
    addCenteredWrappedText(lines, name.toUpperCase(), cols);
  }

  if (address.isNotEmpty) {
    final addressLines = _breakTextIntoLines(address, cols);
    for (final line in addressLines) {
      lines.add(_centerText(line, cols));
    }
  }

  if (phone.isNotEmpty) {
    lines.add(_centerText("Ph: $phone", cols));
  }

  // 🔍 DEBUG VISUAL CHECK
  debugPrint("========== ZCS HEADER DEBUG ==========");
  for (final l in lines) {
    debugPrint("|$l| (${l.length})");
  }
  debugPrint("=====================================");

  return lines;
}

List<String> centerWrapped(String text, int cols) {
  final int wrapWidth = cols - 12; // visual sweet spot

  final wrapped = _breakTextIntoLines(text, wrapWidth);

  return wrapped.map((l) => _centerText(l.trim(), cols)).toList();
}


  // ---------- Build universal print bytes ----------
  List<int> _buildUniversalPrintBytes(
    Generator generator,
    List<int> contentBytes,
  ) {
    List<int> bytes = [];

    // Reset printer
    bytes += generator.reset();

    // Add main receipt content
    bytes += contentBytes;

    // 🔹 Remove any trailing blank bytes (avoid double spacing)
    while (bytes.isNotEmpty &&
        (bytes.last == 0 ||
            bytes.last == 10 ||
            bytes.last == 13 ||
            bytes.last == 32)) {
      bytes.removeLast();
    }

    // 🔹 Add 2-3 line feeds for a clean bottom margin before cutting
    bytes += generator.feed(3);

    // 🔹 Then cut immediately (GS V 0)
    bytes += [29, 86, 0];

    return bytes;
  }

  // ---------- unifiedPrint: Handles both ZCS and Bluetooth ----------
  Future<bool> unifiedPrint({
    required String textVersion,
    required List<int> escBytes,
    bool forceBluetooth = false,
  }) async {
    try {
      debugPrint(
        "📠 unifiedPrint called - isZcsPrinter: $isZcsPrinter, forceBluetooth: $forceBluetooth",
      );

      // If device is ZCS and not forced to Bluetooth: send text only
      if (isZcsPrinter && !forceBluetooth) {
        debugPrint("📠 Using ZCS printer mode");
        debugPrint(
          "📠 Text to print (${textVersion.length} chars):\n$textVersion",
        );

        final ok = await ZcsPrinter.printText(textVersion);
        debugPrint("📠 ZCS printText result: $ok");

        if (!ok) {
          debugPrint("⚠ ZCS printText returned false");
          // Try Bluetooth fallback if ZCS fails
          forceBluetooth = true;
        } else {
          return ok;
        }
      }

      // Bluetooth path (only if not ZCS or forced)
      debugPrint("📠 Using Bluetooth printer mode");
      return await safePrint(escBytes);
    } catch (e, st) {
      debugPrint("❌ unifiedPrint error: $e\n$st");
      return false;
    }
  }

  // ------------------ 🔹 Chit Receipt - UNIVERSAL -------------------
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
      debugPrint("📠 Starting chit receipt print...");
      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> contentBytes = [];

      final date = DateFormat('dd/MM/yyyy').format(DateTime.now());
      final time = DateFormat('HH:mm:ss').format(DateTime.now());
      final info = await _getCompany();
      final amountInWords = _convertToWords(total);

      String cleanRemarks =
          (remarks.trim().isEmpty ||
              remarks.toLowerCase().contains("default payment received") ||
              remarks.toLowerCase().contains("n/a") ||
              remarks.toLowerCase().contains("null"))
          ? ""
          : remarks.trim();

      String cleanExt = _clean(ticketExt);
      String cleanTicket = _clean(ticketNo);
      String cleanTicketQty = _clean(ticketQty);

      String groupDisplay = cleanExt.isEmpty
          ? groupName
          : "$groupName - $cleanExt";

      // Smart truncation for all printer sizes with word preservation
      customerName = _truncateText(
        customerName,
        paperSize,
        maxLength58: 16,
        maxLength80: 22,
      );
      groupDisplay = _truncateText(
        groupDisplay,
        paperSize,
        maxLength58: 16,
        maxLength80: 22,
      );
      cleanRemarks = _truncateText(
        cleanRemarks,
        paperSize,
        maxLength58: 15,
        maxLength80: 20,
      );

      // Build ESC/POS content
      contentBytes += _printHeader(generator, info);
      contentBytes += generator.text(
        isReprint ? "DUPLICATE RECEIPT" : "CHIT RECEIPT",
        styles: PosStyles(align: PosAlign.center, bold: true),
      );
      contentBytes += generator.hr();

      contentBytes += generator.text(_alignBothAuto(date, time, paperSize));
      contentBytes += generator.hr();

      // Use text processing that prevents word splitting
      contentBytes += _processAlignedText(
        generator,
        "RECEIPT NO :",
        receiptNo,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "CUST NAME  :",
        customerName,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "CHIT ID    :",
        chitId,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "GROUP NAME :",
        groupDisplay,
        paperSize,
      );

      if (cleanTicket.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "TICKET NO  :",
          cleanTicket,
          paperSize,
        );
      }
      if (cleanTicketQty.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "TICKET QTY :",
          cleanTicketQty,
          paperSize,
        );
      }

      contentBytes += _processAlignedText(
        generator,
        "PAY MODE   :",
        payType,
        paperSize,
      );

      // Handle empty previous balance
      String displayPbal = pbalamt.isEmpty || pbalamt == "0" ? "0" : pbalamt;
      contentBytes += _processAlignedText(
        generator,
        "P_BALANCE  :",
        displayPbal,
        paperSize,
      );

      contentBytes += _processAlignedText(
        generator,
        "RECEIVED AMOUNT :",
        "Rs $total",
        paperSize,
      );

      // Break amount in words into multiple lines if needed
      List<String> amountWordsLines = _breakTextIntoLines(
        amountInWords,
        paperSize == PaperSize.mm58 ? 30 : 45,
      );
      for (String line in amountWordsLines) {
        contentBytes += generator.text(
          line,
          styles: PosStyles(align: PosAlign.center),
        );
      }

      // contentBytes += generator.hr();
      // contentBytes += _processAlignedText(
      //   generator,
      //   "BAL AMT    :",
      //   "Rs $balanceAmount",
      //   paperSize,
      // );
      contentBytes += generator.hr();

      if (cleanRemarks.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "REMARKS :",
          cleanRemarks,
          paperSize,
        );
        contentBytes += generator.hr();
      }

      contentBytes += generator.text(
        "THANK YOU",
        styles: PosStyles(align: PosAlign.center),
      );

      String agentToPrint = agentName.isNotEmpty
          ? agentName
          : info['agent'] ?? "";
      if (agentToPrint.isNotEmpty) {
        contentBytes += generator.text(
          "AGENT : $agentToPrint",
          styles: PosStyles(align: PosAlign.center),
        );
      }

      // Build ZCS text version (48 columns) - DYNAMIC HEADER
      final zcsText = _buildZcsTextReceipt(
        company: info,
        isReprint: isReprint,
        date: date,
        time: time,
        receiptNo: receiptNo,
        customer: customerName,
        chitId: chitId,
        groupName: groupDisplay,
        ticketNo: cleanTicket,
        ticketQty: cleanTicketQty,
        payMode: payType,
        pbal: displayPbal,
        amount: total,
        amountWords: amountInWords.toUpperCase(),
        balance: balanceAmount,
        remarks: cleanRemarks,
        agentName: agentToPrint,
      );

      // Use universal print method
      final bytes = _buildUniversalPrintBytes(generator, contentBytes);
      return await unifiedPrint(textVersion: zcsText, escBytes: bytes);
    } catch (e, st) {
      debugPrint("❌ printChitReceipt error: $e\n$st");
      return false;
    }
  }

  // ---------- Build text-only receipt for ZCS (48 chars) with DYNAMIC HEADER ----------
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

    // ===== DYNAMIC HEADER FROM COMPANY DATA =====
    lines.addAll(_buildZcsHeader(company));
    lines.add(_lineSep());
    lines.add(
      _centerText(isReprint ? "DUPLICATE RECEIPT" : "CHIT RECEIPT", cols),
    );
    lines.add(_lineSep());

    // date/time on one line
    lines.add(_alignBoth(date, time, maxChars: cols));
    lines.add('');

    // main rows: left label and right value
    lines.add(_alignBoth("RECEIPT NO :", receiptNo, maxChars: cols));
    lines.add(_alignBoth("CUST NAME  :", customer, maxChars: cols));
    lines.add(_alignBoth("CHIT ID    :", chitId, maxChars: cols));
    lines.add(_alignBoth("GROUP NAME :", groupName, maxChars: cols));
    if (ticketNo.trim().isNotEmpty)
      lines.add(_alignBoth("TICKET NO  :", ticketNo, maxChars: cols));
    if (ticketQty.trim().isNotEmpty)
      lines.add(_alignBoth("TICKET QTY :", ticketQty, maxChars: cols));
    lines.add(_alignBoth("PAY MODE   :", payMode, maxChars: cols));
    lines.add(
      _alignBoth("P_BALANCE  :", pbal.isEmpty ? "0" : pbal, maxChars: cols),
    );
    lines.add(_alignBoth("RECEIVED AMOUNT :", "Rs $amount", maxChars: cols));

    // amount in words (wrap and center)
    final awWrapped = _breakTextIntoLines(
      "(${amountWords.toUpperCase()})",
      cols - 4,
    );
    for (final w in awWrapped) {
      lines.add(_centerText(w.trim(), cols));
    }

    lines.add(_lineSep());
    // lines.add(_alignBoth("BAL AMT    :", "Rs $balance", maxChars: cols));
    // lines.add(_lineSep());

    if (remarks.trim().isNotEmpty) {
      final remarkLines = _breakTextIntoLines("REMARKS : $remarks", cols);
      for (var line in remarkLines) {
        lines.add(line);
      }
      lines.add(_lineSep());
    }

    lines.add(_centerText("THANK YOU", cols));
    if (agentName.trim().isNotEmpty) {
      lines.add(_centerText("AGENT : $agentName", cols));
    }

    // End of receipt: small gap
    lines.add('');
    return lines.join('\n') + '\n';
  }

  // ------------------ 🔹 Loan Receipt - UNIVERSAL -------------------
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
    bool isReprint = false,
  }) async {
    try {
      debugPrint("📠 Starting loan receipt print... isReprint: $isReprint");
      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> contentBytes = [];

      final date = DateFormat('dd/MM/yyyy').format(DateTime.now());
      final time = DateFormat('HH:mm:ss').format(DateTime.now());
      final info = await _getCompany();
      final amountInWords = _convertToWords(total);

      String cleanRemarks =
          (remarks.trim().isEmpty ||
              remarks.toLowerCase().contains("payment received"))
          ? ""
          : remarks.trim();

      String cleanExt = _clean(ticketExt);
      String groupDisplay = cleanExt.isEmpty
          ? groupName
          : "$groupName - $cleanExt";

      // Smart truncation with word preservation
      customerName = _truncateText(
        customerName,
        paperSize,
        maxLength58: 16,
        maxLength80: 22,
      );
      groupDisplay = _truncateText(
        groupDisplay,
        paperSize,
        maxLength58: 16,
        maxLength80: 22,
      );
      cleanRemarks = _truncateText(
        cleanRemarks,
        paperSize,
        maxLength58: 15,
        maxLength80: 20,
      );

      // Build ESC/POS content
      contentBytes += _printHeader(generator, info);
      contentBytes += generator.text(
        isReprint ? "DUPLICATE LOAN RECEIPT" : "LOAN RECEIPT",
        styles: PosStyles(align: PosAlign.center, bold: true),
      );
      contentBytes += generator.hr();

      contentBytes += generator.text(_alignBothAuto(date, time, paperSize));
      contentBytes += generator.hr();
      contentBytes += _processAlignedText(
        generator,
        "RECEIPT NO :",
        receiptNo,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "CUST NAME  :",
        customerName,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "LOAN ID    :",
        loanId,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "GROUP NAME :",
        groupDisplay,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "PAY MODE   :",
        payType,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "RECEIVED AMOUNT :",
        "Rs $total",
        paperSize,
      );

      // Break amount in words into multiple lines
      List<String> amountWordsLines = _breakTextIntoLines(
        amountInWords,
        paperSize == PaperSize.mm58 ? 30 : 45,
      );
      for (String line in amountWordsLines) {
        contentBytes += generator.text(
          line,
          styles: PosStyles(align: PosAlign.center),
        );
      }

      contentBytes += generator.hr();
      // contentBytes += _processAlignedText(
      //   generator,
      //   "BAL AMT    :",
      //   "Rs $balanceAmount",
      //   paperSize,
      // );
      // contentBytes += generator.hr();

      if (cleanRemarks.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "REMARKS :",
          cleanRemarks,
          paperSize,
        );
        contentBytes += generator.hr();
      }

      contentBytes += generator.text(
        "THANK YOU",
        styles: PosStyles(align: PosAlign.center),
      );

      String agentToPrint = info['agent'] ?? "";
      if (agentToPrint.isNotEmpty) {
        contentBytes += generator.text(
          "AGENT : $agentToPrint",
          styles: PosStyles(align: PosAlign.center),
        );
      }

      // Build ZCS text version for loan receipt with DYNAMIC HEADER
      final zcsText = _buildZcsLoanTextReceipt(
        company: info,
        isReprint: isReprint,
        date: date,
        time: time,
        receiptNo: receiptNo,
        customer: customerName,
        loanId: loanId,
        groupName: groupDisplay,
        payMode: payType,
        amount: total,
        amountWords: amountInWords.toUpperCase(),
        balance: balanceAmount,
        remarks: cleanRemarks,
        agentName: agentToPrint,
      );

      final bytes = _buildUniversalPrintBytes(generator, contentBytes);
      return await unifiedPrint(textVersion: zcsText, escBytes: bytes);
    } catch (e, st) {
      debugPrint("❌ printLoanReceipt error: $e\n$st");
      return false;
    }
  }

  // ---------- Build text-only loan receipt for ZCS ----------
  String _buildZcsLoanTextReceipt({
    required Map<String, String> company,
    required bool isReprint,
    required String date,
    required String time,
    required String receiptNo,
    required String customer,
    required String loanId,
    required String groupName,
    required String payMode,
    required String amount,
    required String amountWords,
    required String balance,
    required String remarks,
    required String agentName,
  }) {
    final cols = 48; // fixed 48 for ZCS text mode
    final lines = <String>[];

    // ===== DYNAMIC HEADER FROM COMPANY DATA =====
    lines.addAll(_buildZcsHeader(company));
    lines.add(_lineSep());
    lines.add(
      _centerText(isReprint ? "DUPLICATE LOAN RECEIPT" : "LOAN RECEIPT", cols),
    );
    lines.add(_lineSep());

    // date/time on one line
    lines.add(_alignBoth(date, time, maxChars: cols));
    lines.add('');

    // main rows
    lines.add(kv("RECEIPT NO", receiptNo));
    lines.add(kv("CUST NAME", customer));
    lines.add(kv("LOAN ID NO", loanId));
    lines.add(kv("GROUP NAME", groupName));
    lines.add(kv("PAY MODE", payMode));
    lines.add(_lineSep());
    lines.add(kv("RECEIVED AMOUNT", "Rs $amount"));
  //  lines.add(kv("BAL AMT", "Rs $balance"));

    // amount in words (wrap and center)
    final awWrapped = _breakTextIntoLines(
      "(${amountWords.toUpperCase()})",
      cols - 4,
    );
    for (final w in awWrapped) {
      lines.add(_centerText(w.trim(), cols));
    }

    lines.add(_lineSep());
    // lines.add(_alignBoth("BAL AMT    :", "Rs $balance", maxChars: cols));
    // lines.add(_lineSep());

    if (remarks.trim().isNotEmpty) {
      final remarkLines = _breakTextIntoLines("REMARKS : $remarks", cols);
      for (var line in remarkLines) {
        lines.add(line);
      }
      lines.add(_lineSep());
    }

    lines.add(_centerText("THANK YOU", cols));
    if (agentName.trim().isNotEmpty) {
      lines.add(_centerText("AGENT : $agentName", cols));
    }

    // End of receipt: small gap
    lines.add('');
    return lines.join('\n') + '\n';
  }

  String kv(String key, String value) {
    //const leftWidth = 18; // fixed
    return key.padRight(40) + ": " + value;
  }

  // ------------------ 🔹 Combined Collection Report - UNIVERSAL -------------------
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
    required List<Map<String, dynamic>> collectionData,
    required String agentName,
  }) async {
    try {
      debugPrint("📠 Starting collection report print...");
      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> contentBytes = [];

      final currentDate = DateFormat('dd/MM/yyyy').format(DateTime.now());
      final currentTime = DateFormat('HH:mm:ss').format(DateTime.now());
      final companyInfo = await _getCompany();

      // Build ESC/POS content
      contentBytes += _printHeader(generator, companyInfo);

      contentBytes += generator.text(
        "$reportType Report",
        styles: PosStyles(align: PosAlign.center, bold: true),
      );

      contentBytes += generator.text(
        "Date: $currentDate  Time: $currentTime",
        styles: PosStyles(align: PosAlign.center),
      );

      contentBytes += generator.hr();

      // Table header
      if (paperSize == PaperSize.mm58) {
        contentBytes += generator.text("RCPT  NAME            AMOUNT");
      } else {
        contentBytes += generator.text(
          "RECEIPT     NAME                   AMOUNT",
        );
      }
      contentBytes += generator.hr();

      // Collection data rows
      for (var item in collectionData) {
        String receipt =
            item["receipt"]?.toString() ?? item["receipt_no"]?.toString() ?? "";
        String name =
            item["name"]?.toString() ??
            item["customer_name"]?.toString() ??
            item["id"]?.toString() ??
            "";
        String amount =
            item["amount"]?.toString() ?? item["total"]?.toString() ?? "0";

        String line;
        if (paperSize == PaperSize.mm58) {
          // 58mm format
          receipt = receipt.length > 5
              ? receipt.substring(0, 5)
              : receipt.padRight(5);
          name = name.length > 15 ? name.substring(0, 15) : name.padRight(15);
          amount = amount.length > 8
              ? amount.substring(0, 8)
              : amount.padLeft(8);
          line = "$receipt $name $amount";
        } else {
          // 80mm format
          receipt = receipt.length > 8
              ? receipt.substring(0, 8)
              : receipt.padRight(8);
          name = name.length > 25 ? name.substring(0, 25) : name.padRight(25);
          amount = amount.length > 10
              ? amount.substring(0, 10)
              : amount.padLeft(10);
          line = "$receipt $name $amount";
        }

        contentBytes += generator.text(line);
      }

      contentBytes += generator.hr();

      contentBytes += _processAlignedText(
        generator,
        "Total Receipts :",
        totalReceipts,
        paperSize,
      );
      contentBytes += _processAlignedText(
        generator,
        "Total Amount   :",
        "Rs $totalAmount",
        paperSize,
      );
      contentBytes += generator.hr();

      // Payment summary
      contentBytes += generator.text(
        "PAYMENT SUMMARY",
        styles: PosStyles(align: PosAlign.center, bold: true),
      );

      if (cashCount.isNotEmpty && cashAmount.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "Cash ($cashCount) :",
          "Rs $cashAmount",
          paperSize,
        );
      }
      if (chequeCount.isNotEmpty && chequeAmount.isNotEmpty) {
        contentBytes += _processAlignedText(
          generator,
          "Cheque ($chequeCount) :",
          "Rs $chequeAmount",
          paperSize,
        );
      }

      contentBytes += generator.hr();
      contentBytes += generator.text(
        "THANK YOU",
        styles: PosStyles(align: PosAlign.center),
      );

      String finalAgent = agentName.trim().isNotEmpty
          ? agentName
          : (companyInfo['agent'] ?? "");
      if (finalAgent.isNotEmpty) {
        contentBytes += generator.text(
          "AGENT : $finalAgent",
          styles: PosStyles(align: PosAlign.center),
        );
      }

      // Build ZCS text version
      final zcsText = _buildZcsCollectionReport(
        company: companyInfo,
        reportType: reportType,
        date: currentDate,
        time: currentTime,
        totalReceipts: totalReceipts,
        totalAmount: totalAmount,
        cashCount: cashCount,
        cashAmount: cashAmount,
        chequeCount: chequeCount,
        chequeAmount: chequeAmount,
        collectionData: collectionData,
        agentName: finalAgent,
      );

      // Use unified print method
      final bytes = _buildUniversalPrintBytes(generator, contentBytes);
      return await unifiedPrint(textVersion: zcsText, escBytes: bytes);
    } catch (e, st) {
      debugPrint("❌ printCombinedCollectionReport error: $e\n$st");
      return false;
    }
  }

  // ---------- Build text-only collection report for ZCS ----------
  String _buildZcsCollectionReport({
    required Map<String, String> company,
    required String reportType,
    required String date,
    required String time,
    required String totalReceipts,
    required String totalAmount,
    required String cashCount,
    required String cashAmount,
    required String chequeCount,
    required String chequeAmount,
    required List<Map<String, dynamic>> collectionData,
    required String agentName,
  }) {
    final cols = 48; // fixed 48 for ZCS text mode
    final lines = <String>[];

    // Header
    lines.addAll(_buildZcsHeader(company));
    lines.add(_lineSep());
    lines.add(_centerText("$reportType Report", cols));
    lines.add(_centerText("Date: $date  Time: $time", cols));
    lines.add(_lineSep());

    // Table header
    lines.add(_alignBoth("RECEIPT  NAME", "AMOUNT", maxChars: cols - 10) );
    lines.add(_lineSep());

    // Collection data
    for (var item in collectionData) {
      String receipt =
          item["receipt"]?.toString() ?? item["receipt_no"]?.toString() ?? "";
      String name =
          item["name"]?.toString() ??
          item["customer_name"]?.toString() ??
          item["id"]?.toString() ??
          "";
      String amount =
          item["amount"]?.toString() ?? item["total"]?.toString() ?? "0";

      // Truncate if needed
      receipt = receipt.length > 6
          ? receipt.substring(0, 6)
          : receipt.padRight(6);
      name = name.length > 20 ? name.substring(0, 20) : name.padRight(20);
      amount = amount.length > 8 ? amount.substring(0, 8) : amount.padLeft(12);

      lines.add("$receipt $name : $amount");
    }

    lines.add(_lineSep());
    lines.add(_alignBoth("Total Receipts :", totalReceipts, maxChars: cols));
    lines.add(
      _alignBoth("Total Amount   :", "Rs $totalAmount", maxChars: cols),
    );
    lines.add(_lineSep());

    // Payment summary
    lines.add(_centerText("PAYMENT SUMMARY", cols));

    if (cashCount.isNotEmpty && cashAmount.isNotEmpty) {
      lines.add(
        _alignBoth("Cash ($cashCount) :", "Rs $cashAmount", maxChars: cols),
      );
    }
    if (chequeCount.isNotEmpty && chequeAmount.isNotEmpty) {
      lines.add(
        _alignBoth(
          "Cheque ($chequeCount) :",
          "Rs $chequeAmount",
          maxChars: cols,
        ),
      );
    }

    lines.add(_lineSep());
    lines.add(_centerText("THANK YOU", cols));

    if (agentName.trim().isNotEmpty) {
      lines.add(_centerText("AGENT : $agentName", cols));
    }

    // End of report
    lines.add('');
    return lines.join('\n') + '\n';
  }

  // Center text helper
  String _centerText(String s, int cols) {
    final cut = _safeTruncate(s, cols);
    final pad = ((cols - cut.length) / 2).floor();
    return "${' ' * pad}$cut";
  }

  // Helper methods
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

  // ---------- Test printing ----------
  Future<bool> testZcsPrint() async {
    try {
      if (!isZcsPrinter) {
        debugPrint("📠 Not a ZCS printer, skipping test");
        return false;
      }

      // Get company info for dynamic header
      final info = await _getCompany();
      final headerLines = _buildZcsHeader(info);

      final simpleText =
          '''
${headerLines.join('\n')}
================================
       TEST PRINT ZCS
================================
Date: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}
Time: ${DateFormat('HH:mm:ss').format(DateTime.now())}
================================
This is a test print from ZCS
Printer should print this text
================================
THANK YOU
================================
''';

      debugPrint("📠 Testing ZCS print...");
      return await ZcsPrinter.printText(simpleText);
    } catch (e) {
      debugPrint("❌ Test print error: $e");
      return false;
    }
  }

  // ---------- small debug helpers ----------
  Future<void> debugStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    debugPrint("Company Data: ${prefs.get("com_data")}");
    debugPrint(" User Data: ${prefs.get("user_data")}");
  }
}
