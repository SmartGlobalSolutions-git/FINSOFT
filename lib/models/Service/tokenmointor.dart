import 'dart:convert';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/main.dart'; // ✅ navigatorKey defined here
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TokenMonitor {
  static final TokenMonitor _instance = TokenMonitor._internal();
  factory TokenMonitor() => _instance;
  TokenMonitor._internal();

  final _storage = const FlutterSecureStorage();
  bool _isChecking = false;
  bool _sessionInactiveShown = false;

  String token = '';
  String deviceId = '';
  String lt = '';
  String ln = '';
  String cid = '';
  String uid = '';

  final GlobalKey<NavigatorState> _navigatorKey = navigatorKey;

  /// Start monitoring the token
  void startMonitoring({
    required String token,
    required String deviceId,
    required String lt,
    required String ln,
    required String cid,
  }) async {
    this.token = token;
    this.deviceId = deviceId;
    this.lt = lt;
    this.ln = ln;
    this.cid = cid;

    // Load UID from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    uid = prefs.getString('uid') ?? '';

    if (!_isChecking) {
      _isChecking = true;
      _checkTokenPeriodically();
    }
  }

  /// Stop monitoring
  void stopMonitoring() {
    _isChecking = false;
  }

  /// Periodically check token every 3 seconds
  Future<void> _checkTokenPeriodically() async {
    while (_isChecking) {
      await Future.delayed(const Duration(seconds: 3));
      await _checkToken();
    }
  }

  /// Check token status from API
  Future<void> _checkToken() async {
    try {
      final url = Uri.parse("https://chitsoft.in/wapp/api/chit_api/");
      final formData = {
        "type": "4",
        "token": token,
        "device_id": deviceId,
        "lt": lt,
        "ln": ln,
        "cid": cid,
        "uid": uid, // ✅ Added UID to request
      };

      final response = await http.post(url, body: formData);
      if (response.statusCode != 200) {
        debugPrint("Token check failed: HTTP ${response.statusCode}");
        return;
      }

      final data = jsonDecode(response.body);
      final error = data["error"];
      final status = data["status"]?.toString().toLowerCase();
      final errorMsg = data["error_msg"]?.toString().trim() ?? '';

      debugPrint("🔍 Token check response: $data");

      if (error == true && status == "active") {
        // Active token → close any open dialog
        if (_sessionInactiveShown) {
          _sessionInactiveShown = false;
          _closeDialogIfOpen();
        }
      } else if (error == false && status == "inactive") {
        // Inactive token → show session expired dialog
        if (!_sessionInactiveShown) {
          _sessionInactiveShown = true;
          _showSessionExpiredDialog(
            errorMsg.isNotEmpty
                ? errorMsg
                : "Your session has expired or become inactive.",
          );
        }
      }
    } catch (e) {
      debugPrint("Token check error: $e");
    }
  }

  /// Show session expired dialog
  void _showSessionExpiredDialog(String message) {
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) {
      _sessionInactiveShown = false;
      debugPrint("Navigator context not ready for showing session dialog.");
      return;
    }

    showDialog(
      context: ctx,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogCtx) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: const Text(
            "Session Notice",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            message,
            style: const TextStyle(fontSize: 15),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                _isChecking = false;
                _sessionInactiveShown = false;
                try {
                  Navigator.of(dialogCtx, rootNavigator: true).pop();
                } catch (_) {}

                await _logoutAndGoToLogin();
              },
              child: const Text(
                "Logout",
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    ).catchError((e) {
      _sessionInactiveShown = false;
      debugPrint("Failed to show session dialog: $e");
    });
  }

  /// Logout user and navigate to login
  Future<void> _logoutAndGoToLogin() async {
    try {
      _isChecking = false;
      await _storage.deleteAll();
      await AuthService.clearCredentials();

      debugPrint("✅ Session expired — user logged out automatically.");

      final navState = _navigatorKey.currentState;
      if (navState != null) {
        navState.pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      } else {
        debugPrint("Navigator state is null — cannot navigate to LoginScreen.");
      }
    } catch (e) {
      debugPrint("Logout error: $e");
    }
  }

  /// Close any open dialog
  void _closeDialogIfOpen() {
    final ctx = _navigatorKey.currentContext;
    if (ctx == null) return;
    try {
      if (Navigator.of(ctx, rootNavigator: true).canPop()) {
        Navigator.of(ctx, rootNavigator: true).pop();
      }
    } catch (e) {
      debugPrint("Error closing session dialog: $e");
    }
  }
}
