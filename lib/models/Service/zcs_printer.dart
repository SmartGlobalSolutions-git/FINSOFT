// lib/models/service/zcs_printer.dart
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';

class ZcsPrinter {
  static const MethodChannel _channel =
      MethodChannel('zcs_printer_channel');

  /// Detect if device is a ZCS/SUNMI/PAX embedded printer
  static Future<bool> isAvailable() async {
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final brand = (info.brand ?? "").toLowerCase();

      const supported = ["zcs", "sunmi", "pax"];
      if (!supported.contains(brand)) return false;

      final res = await _channel.invokeMethod<bool>("isZcsAvailable");
      return res ?? false;
    } catch (e, st) {
      debugPrint("ZcsPrinter.isAvailable error: $e\n$st");
      return false;
    }
  }

  /// Native ZCS/SUNMI/PAX printer **text mode printing**
  ///
  /// It applies:
  /// - Monospace font
  /// - Fixed character width
  /// - Proper encoding (ASCII/UTF-8/GBK)
  /// - No bitmap conversion
  /// - Exactly prints what Dart sends
  ///
  /// Required to prevent misalignment, @$ symbols, etc.
  static Future<bool> printText(String text) async {
    try {
      /// Always enforce plain ASCII compatible characters
      /// Replace non-basic characters to avoid ZCS garbage output
      final safeText = text
          .replaceAll('₹', 'Rs') // ZCS firmware cannot print ₹
          .replaceAll('\t', ' ') // tabs break formatting
          .replaceAll(RegExp(r'[^\x20-\x7E\n]'), ''); // remove invalid chars

      /// Send using method channel
      final res = await _channel.invokeMethod<bool>(
        "printText",
        {
          "text": safeText,
          "encoding": "GBK", // ZCS-compatible encoding
          "charsPerLine": 48, // IMPORTANT for perfect alignment
        },
      );
      return res ?? false;
    } catch (e, st) {
      debugPrint("ZcsPrinter.printText error: $e\n$st");
      return false;
    }
  }
}
