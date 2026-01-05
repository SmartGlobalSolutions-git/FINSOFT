// lib/staff/loginscreen.dart
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/forgetpaswordscreen1.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/HOME/staffdashboard.dart';
import 'package:microfinsoft_flutter/staff/register.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';

/// SharedPreferences storage helper
class AuthService {
  static Future<void> saveCredentials(
    String u,
    String p,
    String token,
    Map<String, dynamic> userData,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_username', u);
    await prefs.setString('saved_password', p);
    await prefs.setString('token', token);
    await prefs.setString('user_data', jsonEncode(userData));

    // Save all fields dynamically
    for (var entry in userData.entries) {
      final key = entry.key;
      final value = entry.value;
      if (value == null) continue;
      if (value is String) {
        await prefs.setString(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is bool) {
        await prefs.setBool(key, value);
      } else {
        await prefs.setString(key, value.toString());
      }
    }

    await prefs.setString('deviceId', userData['device_id'] ?? '1234');
    await prefs.setString('cid', userData['cid']?.toString() ?? '21472147');
    await prefs.setString('lt', userData['lt']?.toString() ?? '12345');
    await prefs.setString('ln', userData['ln']?.toString() ?? '12345');
    await prefs.setInt(
      'uid',
      int.tryParse(userData['uid']?.toString() ?? '') ?? 0,
    );

    // ✅ NEW for com_data
    if (userData.containsKey('com_data')) {
      final comData = userData['com_data'];
      if (comData is Map<String, dynamic>) {
        await prefs.setString('com_data', jsonEncode(comData));
        await prefs.setString(
          'company_name',
          comData['name']?.toString() ?? '',
        );
        await prefs.setString(
          'company_address',
          comData['address']?.toString() ?? '',
        );
        await prefs.setString(
          'company_phone',
          comData['phone']?.toString() ?? '',
        );
        await prefs.setString(
          'company_logo',
          comData['logo']?.toString() ?? '',
        );
        await prefs.setString(
          'company_gstin',
          comData['gstin']?.toString() ?? '',
        );
      }
    }
  }

  static Future<Map<String, String?>> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'username': prefs.getString('saved_username'),
      'password': prefs.getString('saved_password'),
    };
  }

  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('user_data');
    if (userData == null) return null;
    try {
      return jsonDecode(userData);
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getCompanyData() async {
    final prefs = await SharedPreferences.getInstance();
    final comData = prefs.getString('com_data');
    if (comData == null) return null;
    try {
      return jsonDecode(comData);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<String?> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('deviceId') ?? '1234';
  }

  static Future<String?> getCid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('cid') ?? '21472147';
  }

  static Future<String?> getLt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('lt') ?? '12345';
  }

  static Future<String?> getLn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('ln') ?? '12345';
  }

  static String? _convertToString(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    return value.toString();
  }

  static Future<String?> getUid() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.get('uid');
      return _convertToString(value);
    } catch (e) {
      print('❌ Error getting uid: $e');
      return null;
    }
  }
  

  static Future<String?> getLedgerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('led_id');
  }

  static Future<String?> getCusId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('cus_id');
  }

  static Future<dynamic> getSavedField(String fieldName) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(fieldName) ? prefs.get(fieldName) : null;
  }

  static Future<Map<String, dynamic>> getAllSavedFields() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final Map<String, dynamic> allFields = {};
    for (String key in keys) {
      allFields[key] = prefs.get(key);
    }
    return allFields;
  }

  /// ✅ Fully clear data and reload prefs
  static Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.reload(); // Ensure cleared data is committed
  }
}

/// ✅ Improved AuthCheck with token validation
class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: AuthService.getUserData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final userData = snapshot.data;

        // ✅ Validate if token and UID exist before auto-login
        final token = userData?['token']?.toString() ?? '';
        final uid = userData?['uid']?.toString() ?? '';

        if (token.isNotEmpty && uid.isNotEmpty) {
          return Dashboard(
            token: token,
            name: userData?['name']?.toString() ?? '',
            uid: uid,
            userData: userData ?? {},
            mobile: userData?['mobile']?.toString() ?? '',
            cid: userData?['cid']?.toString() ?? '',
          );
        }

        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  String _deviceId = "unknown_device";
  double? _latitude, _longitude;

  static const String apiUrl = "https://microfinsoft.com/wapp/api/mobile/";
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    await _getDeviceId();
    await _ensureLocation();
    await _fillSavedCredentials();
  }

  Future<void> _fillSavedCredentials() async {
    final creds = await AuthService.getCredentials();
    if (creds['username'] != null) {
      _usernameController.text = creds['username']!;
    }
    if (creds['password'] != null) {
      _passwordController.text = creds['password']!;
    }
  }

  Future<void> _getDeviceId() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      final android = await deviceInfo.androidInfo;
      setState(() => _deviceId = android.id ?? "android_unknown");
    } catch (_) {
      try {
        final deviceInfo = DeviceInfoPlugin();
        final ios = await deviceInfo.iosInfo;
        setState(() => _deviceId = ios.identifierForVendor ?? "ios_unknown");
      } catch (_) {
        setState(() => _deviceId = "unknown_device");
      }
    }
  }

  Future<void> _ensureLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
      });
    } catch (_) {}
  }

  bool _parseBool(dynamic val) {
    if (val is bool) return val;
    if (val is String) return val.toLowerCase() == 'true';
    if (val is int) return val != 0;
    return false;
  }

  Future<void> _login({bool auto = false}) async {
    if (!_formKey.currentState!.validate()) return;

    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter username & password")),
      );
      return;
    }

    setState(() => _isLoading = true);

    final body = {
      "type": "101",
      "lt": _latitude?.toString() ?? "12345",
      "ln": _longitude?.toString() ?? "12345",
      "device_id": _deviceId,
      "username": username,
      "password": password,
    };

    try {
      final resp = await http.post(Uri.parse(apiUrl), body: body);
      final data = jsonDecode(resp.body);
      debugPrint(resp.body);

      final bool isError = _parseBool(data['error']);

      if (!isError) {
        final user = data['user'] ?? {};
        final comData = data['com_data'] ?? {};
        final token = user['token'] ?? '';

        Map<String, dynamic> completeUserData = {
          'token': token,
          'username': username,
          'device_id': _deviceId,
          'lt': _latitude?.toString() ?? "12345",
          'ln': _longitude?.toString() ?? "12345",
          'com_data': comData,
        };
        user.forEach((key, value) {
          if (value != null) completeUserData[key] = value;
        });

        await AuthService.saveCredentials(
          username,
          password,
          token,
          completeUserData,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Login Successful")));

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => Dashboard(
              token: token,
              name: user['name']?.toString() ?? '',
              uid: user['uid']?.toString() ?? '',
              userData: user,
              mobile: user['mobile']?.toString() ?? '',
              cid: user['cid']?.toString() ?? '',
            ),
          ),
        );
      } else {
        final msg = data['error_msg'] ?? "Login failed";
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// ✅ Improved logout: clears prefs completely
  static Future<void> logout(BuildContext context) async {
    await AuthService.clearCredentials();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Ensure data is cleared

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFF1A237E);
    return Scaffold(
      backgroundColor: Colors.white,

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Column(
          children: [
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: Image.asset("assets/logo2.png", fit: BoxFit.contain),
            ),
            const SizedBox(height: 20),
            Text(
              "Welcome Back!",
              style: GoogleFonts.nunito(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              "Login to Continue",
              style: GoogleFonts.nunito(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF6E4297), Color(0xFFBC5EBE)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),

              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Login",
                        style: GoogleFonts.nunito(
                          color: Colors.white,

                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _usernameController,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                          AutofillHints.name,
                        ],
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: "User name",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter username'
                            : null,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          hintText: "Enter Password",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter password'
                            : null,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 10),
                      // Align(
                      //   alignment: Alignment.centerRight,
                      //   child: TextButton(
                      //     onPressed: () {
                      //       Navigator.push(
                      //         context,
                      //         MaterialPageRoute(
                      //           builder: (_) => const Forgotpassword(),
                      //         ),
                      //       );
                      //     },
                      //     child: Text(
                      //       "Forgot password?",
                      //       style: GoogleFonts.nunito(color: Colors.white),
                      //     ),
                      //   ),
                      // ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,

                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  "Login",
                                  style: TextStyle(
                                    color: Color(0xFFAE06D5),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 15),
                      // Row(
                      //   mainAxisAlignment: MainAxisAlignment.center,
                      //   children: [
                      //     Text(
                      //       "Don't have an account? ",
                      //       style: GoogleFonts.nunito(color: Colors.white),
                      //     ),
                      //     // GestureDetector(
                      //     //   onTap: () {
                      //     //     Navigator.push(
                      //     //       context,
                      //     //       MaterialPageRoute(
                      //     //         builder: (_) => const RegisterScreen(),
                      //     //       ),
                      //     //     );
                      //     //   },
                      //     //   child: Text(
                      //     //     "Register Now",
                      //     //     style: GoogleFonts.nunito(
                      //     //       color: Colors.white,

                      //     //       fontWeight: FontWeight.bold,
                      //     //     ),
                      //     //   ),
                      //     // ),
                      //   ],
                      // ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text(
              "By logging in, you agree to our Terms & Privacy Policy",
              style: GoogleFonts.nunito(color: Color(0xFFAE06D5), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
