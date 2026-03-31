import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sms_autofill/sms_autofill.dart'; // Add this import

// API endpoints
const String REGISTRATION_API_URL = "https://microfinsoft.com/wapp/api/mobile/";
const String OTP_VERIFICATION_API_URL =
    "https://microfinsoft.com/wapp/api/mobile/";

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String? _branch;
  bool _isLoading = false;
  String _errorMessage = '';
  bool _isError = false;
  bool _isSuccess = false;
  bool _showOtpScreen = false;
  bool _showSuccessDialog = false;
  String? _mobileNumber;
  Map<String, dynamic>? _registrationData;
  String? _otpReferenceId;
  String? _appSignature; // Store app signature

  // Form controllers
  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _gstController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (index) => TextEditingController(),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(
    6,
    (index) => FocusNode(),
  );

  // Form key for validation
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // Define primary color
  final Color primaryColor = const Color(0xFF6E4297);

  // API parameters
  final String _deviceId = "12345";
  final String _cid = "11111111";

  @override
  void initState() {
    super.initState();
    _getAppSignature(); // Get app signature on init
    for (int i = 0; i < 6; i++) {
      _otpFocusNodes[i].addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _customerNameController.dispose();
    _mobileController.dispose();
    _gstController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var focusNode in _otpFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  // Mobile number validation
  bool _isValidMobile(String mobile) {
    return RegExp(r'^[6-9]\d{9}$').hasMatch(mobile);
  }

  // Email validation
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  // Show message
  void _showMessage(String message, {bool isError = true}) {
    setState(() {
      _errorMessage = message;
      _isError = isError;
      _isSuccess = !isError;
    });
  }

  // Clear form
  void _clearForm() {
    _formKey.currentState?.reset();
    _companyNameController.clear();
    _customerNameController.clear();
    _mobileController.clear();
    _gstController.clear();
    _emailController.clear();
    _addressController.clear();
    for (var controller in _otpControllers) {
      controller.clear();
    }
    setState(() {
      _branch = null;
      _errorMessage = '';
      _isError = false;
      _isSuccess = false;
      _showOtpScreen = false;
      _showSuccessDialog = false;
      _mobileNumber = null;
      _registrationData = null;
      _otpReferenceId = null;
    });
  }

  Future<void> _getAppSignature() async {
    try {
      final signature = await SmsAutoFill().getAppSignature;
      _appSignature = signature;
      debugPrint("✅ REAL App Signature: $signature");
    } catch (e) {
      debugPrint("❌ Failed to get app signature: $e");
    }
  }

  // Show OTP verification screen
  void _showOtpVerification() {
    setState(() {
      _showOtpScreen = true;
    });
  }

  // Show success dialog
  void _showSuccessDialogMessage() {
    setState(() {
      _showSuccessDialog = true;
    });
  }

  // Handle navigation to login
  void _navigateToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  // Get OTP from controllers
  String _getOtp() {
    return _otpControllers.map((controller) => controller.text).join();
  }

  // Make registration API call (type 123)
  Future<void> _registerUser() async {
    // if (!_formKey.currentState!.validate()) {
    //   return;
    // }

    // if (_branch == null) {
    //   _showMessage("Please select branch option");
    //   return;
    // }

    // // Ensure app signature is available
    // if (_appSignature == null) {
    //   await _getAppSignature();
    // }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _isError = false;
      _isSuccess = false;
    });

    try {
      // Prepare request body for type 123 (registration)
      final Map<String, String> requestBody = {
        'type': '177', // Registration type
        'cid': _cid,
        'lt': '12345',
        'ln': '12345',
        'device_id': _deviceId,
        'name': _customerNameController.text.trim(),
        'company': _companyNameController.text.trim(),
        'gstin': _gstController.text.trim().isNotEmpty
            ? _gstController.text.trim()
            : '',
        'mobile': _mobileController.text.trim().isNotEmpty
            ? _mobileController.text.trim()
            : '',
        'address': _addressController.text.trim(),
        'branch': _branch == "Yes" ? "1" : "0",
        'email': _emailController.text.trim(),
        'app_signature': _appSignature!,
      };

      // Debug print request body
      debugPrint("📤 REGISTRATION API REQUEST BODY (type 123):");
      debugPrint(jsonEncode(requestBody));
      debugPrint("URL: $REGISTRATION_API_URL");
      debugPrint("App Signature: ${_appSignature ?? 'Not available'}");

      // Make registration API call
      final response = await http.post(
        Uri.parse(REGISTRATION_API_URL),
        body: requestBody,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      );

      // Debug print response
      debugPrint("📥 REGISTRATION API RESPONSE:");
      debugPrint("Status Code: ${response.statusCode}");
      debugPrint("Body: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Check if registration was successful
        if (responseData['error'] == false ||
            (responseData['error_mgs']?.toString().toLowerCase().contains(
                  'success',
                ) ==
                true) ||
            (responseData['message']?.toString().toLowerCase().contains(
                  'success',
                ) ==
                true)) {
          // Registration successful
          _mobileNumber = _mobileController.text.trim().isNotEmpty
              ? _mobileController.text.trim()
              : null;
          _registrationData = {
            'name': _customerNameController.text.trim(),
            'company': _companyNameController.text.trim(),
            'mobile': _mobileController.text.trim(),
            'gstin': _gstController.text.trim(),
            'address': _addressController.text.trim(),
            'branch': _branch,
            'email': _emailController.text.trim(),
          };

          // Store reference ID if provided by API
          _otpReferenceId =
              responseData['ref_id']?.toString() ??
              responseData['reference_id']?.toString() ??
              responseData['id']?.toString() ??
              responseData['user_id']?.toString();

          String successMsg;

          if (_mobileController.text.trim().isNotEmpty) {
            successMsg =
                responseData['error_mgs']?.toString() ??
                responseData['message']?.toString() ??
                "Registration successful! OTP sent to your mobile.";
          } else {
            successMsg =
                responseData['error_mgs']?.toString() ??
                responseData['message']?.toString() ??
                "Registration successful! You can login now.";
          }
          _showMessage(successMsg, isError: false);

          // Show OTP verification screen after 1 second
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted && _mobileController.text.trim().isNotEmpty) {
              _showOtpVerification();
            } else {
              _showSuccessDialogMessage();
            }
          });
        } else {
          // Registration failed
          String errorMsg =
              responseData['error_mgs']?.toString() ??
              responseData['message']?.toString() ??
              "Registration failed";
          _showMessage(errorMsg);
        }
      } else {
        _showMessage("Server error: ${response.statusCode}. Please try again.");
      }
    } catch (e) {
      _showMessage("Try again");
      debugPrint("Registration error: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Verify OTP API call (type 129)
  Future<void> _verifyOtp() async {
    String otp = _getOtp();
    if (otp.length != 6) {
      _showMessage("Please enter a valid 6-digit OTP");
      return;
    }

    // Ensure app signature is available
    if (_appSignature == null) {
      await _getAppSignature();
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Prepare request body for type 129 (OTP verification)
      final Map<String, String> requestBody = {
        'type': '178',
        'lt': '12345',
        'ln': '12345',
        'device_id': _deviceId,
        'cid': _cid,
        'otp': otp,
        'mobile': _mobileNumber ?? _mobileController.text.trim(),
        'app_signature':
            _appSignature ??
            'chitsoft_app', // Add app signature for OTP verification too
      };

      // Debug print request body
      debugPrint("📤 OTP VERIFICATION API REQUEST BODY (type 178):");
      debugPrint(jsonEncode(requestBody));
      debugPrint("URL: $OTP_VERIFICATION_API_URL");
      debugPrint("App Signature: ${_appSignature ?? 'Not available'}");

      // Make OTP verification API call
      final response = await http.post(
        Uri.parse(OTP_VERIFICATION_API_URL),
        body: requestBody,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      );

      // Debug print response
      debugPrint("📥 OTP VERIFICATION API RESPONSE:");
      debugPrint("Status Code: ${response.statusCode}");
      debugPrint("Body: ${response.body}");

      if (response.statusCode == 200) {
        try {
          final Map<String, dynamic> responseData = jsonDecode(response.body);

          if (responseData['error'] == false) {
            // OTP verification successful
            String successMsg =
                responseData['error_mgs']?.toString() ??
                responseData['message']?.toString() ??
                "OTP verified successfully!";
            _showMessage(successMsg, isError: false);

            // Show success dialog immediately
            _showSuccessDialogMessage();

            // Trigger final registration (SMS)
            await _finalizeRegistration();
          } else {
            // OTP verification failed
            String errorMsg =
                responseData['error_mgs']?.toString() ??
                responseData['message']?.toString() ??
                "Invalid OTP";
            _showMessage(errorMsg);

            // Clear OTP fields for retry
            for (var controller in _otpControllers) {
              controller.clear();
            }
            FocusScope.of(context).requestFocus(_otpFocusNodes[0]);
          }
        } catch (e) {
          // JSON parsing failed
          debugPrint("JSON parsing error: $e");
          _showMessage("Invalid response from server. Please try again.");
        }
      } else {
        _showMessage(
          "Server error during OTP verification: ${response.statusCode}",
        );
      }
    } catch (e) {
      _showMessage(
        "Network error. Please check your internet connection and try again.",
      );
      debugPrint("OTP verification error: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Resend OTP
  Future<void> _resendOtp() async {
    // Ensure app signature is available
    if (_appSignature == null) {
      await _getAppSignature();
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Try to resend OTP through registration API
      final Map<String, String> requestBody = {
        'type': '123',
        'cid': _cid,
        'lt': '12345',
        'ln': '12345',
        'device_id': _deviceId,
        'mobile': _mobileNumber ?? _mobileController.text.trim(),
        'resend_otp': 'true',
        'app_signature': _appSignature ?? 'chitsoft_app', // Add app signature
      };

      final response = await http.post(
        Uri.parse(REGISTRATION_API_URL),
        body: requestBody,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['error'] == false) {
          _showMessage("OTP resent successfully!", isError: false);
        } else {
          String errorMsg =
              responseData['error_mgs']?.toString() ?? "Failed to resend OTP";
          _showMessage(errorMsg);
        }
      } else {
        _showMessage("Failed to resend OTP. Please try registration again.");
      }
    } catch (e) {
      _showMessage("Network error. Please check your connection.");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _finalizeRegistration() async {
    try {
      final body = {
        'type': '177',
        'cid': _cid,
        'lt': '12345',
        'ln': '12345',
        'device_id': _deviceId,

        'name': _customerNameController.text.trim(),
        'company': _companyNameController.text.trim(),
        'gstin': _gstController.text.trim(),
        'mobile': _mobileNumber ?? _mobileController.text.trim(),
        'address': _addressController.text.trim(),
        'branch': _branch == "Yes" ? "1" : "0",
        'email': _emailController.text.trim(),

        'confirm': 'true',
        'app_signature': _appSignature!,
      };

      debugPrint("📤 FINAL REGISTRATION TRIGGER:");
      debugPrint(jsonEncode(body));

      final response = await http.post(
        Uri.parse(REGISTRATION_API_URL),
        body: body,
      );

      debugPrint("📥 FINAL REGISTER RESPONSE: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['error'] == false) {
          _showSuccessDialogMessage(); // SMS WILL FIRE HERE
        } else {
          _showMessage(data['error_mgs'] ?? "Final registration failed");
        }
      }
    } catch (e) {
      _showMessage("Final registration network error");
    }
  }

  // Success Dialog Widget
  Widget _buildSuccessDialog() {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 50,
              ),
            ),
            const SizedBox(height: 20),

            // Success Title
            Text(
              "Registration Successful!",
              style: GoogleFonts.nunito(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 15),

            // Success Message
            Text(
              "Your account has been successfully created. You will receive login credentials via SMS shortly.",
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 25),

            // OK Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _navigateToLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 3,
                ),
                child: Text(
                  "OK",
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build OTP verification screen
  Widget _buildOtpVerificationScreen() {
    return Scaffold(
      backgroundColor: primaryColor,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: SizedBox(
              height: MediaQuery.of(context).size.height,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    Image.asset("assets/logo1.png", height: 120),

                    // Title
                    Text(
                      "OTP Verification",
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Subtitle
                    Text(
                      "We've sent a 6-digit verification code to",
                      style: GoogleFonts.nunito(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // Mobile number display
                    Text(
                      _mobileNumber ?? "",
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // White card with OTP form
                    Expanded(
                      child: Container(
                        width: MediaQuery.of(context).size.width,
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 15,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Error/Success message
                            if (_errorMessage.isNotEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 20),
                                decoration: BoxDecoration(
                                  color: _isError
                                      ? Colors.red.withOpacity(0.1)
                                      : (_isSuccess
                                            ? Colors.green.withOpacity(0.1)
                                            : Colors.blue.withOpacity(0.1)),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _isError
                                        ? Colors.red
                                        : (_isSuccess
                                              ? Colors.green
                                              : Colors.blue),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _isError
                                          ? Icons.error_outline
                                          : (_isSuccess
                                                ? Icons.check_circle
                                                : Icons.info_outline),
                                      color: _isError
                                          ? Colors.red
                                          : (_isSuccess
                                                ? Colors.green
                                                : Colors.blue),
                                      size: 22,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _errorMessage,
                                        style: GoogleFonts.nunito(
                                          color: _isError
                                              ? Colors.red
                                              : (_isSuccess
                                                    ? Colors.green
                                                    : Colors.blue),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // OTP Input Fields
                            Text(
                              "Enter OTP",
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 15),

                            // 6-digit OTP boxes
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(6, (index) {
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                  width: 40,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: _otpFocusNodes[index].hasFocus
                                        ? primaryColor.withOpacity(0.08)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _otpFocusNodes[index].hasFocus
                                          ? primaryColor
                                          : Colors.grey.shade300,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: TextFormField(
                                    controller: _otpControllers[index],
                                    focusNode: _otpFocusNodes[index],
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.nunito(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(1),
                                    ],
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                    onChanged: (value) {
                                      if (value.isNotEmpty) {
                                        if (index < 5) {
                                          FocusScope.of(context).requestFocus(
                                            _otpFocusNodes[index + 1],
                                          );
                                        } else {
                                          FocusScope.of(context).unfocus();

                                          // ✅ VERIFY ONLY ON LAST BOX
                                          Future.delayed(
                                            const Duration(milliseconds: 300),
                                            () {
                                              if (_getOtp().length == 6) {
                                                _verifyOtp();
                                              }
                                            },
                                          );
                                        }
                                      } else if (value.isEmpty && index > 0) {
                                        FocusScope.of(context).requestFocus(
                                          _otpFocusNodes[index - 1],
                                        );
                                      }
                                    },
                                  ),
                                );
                              }),
                            ),

                            const SizedBox(height: 30),

                            // Verify OTP Button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _verifyOtp,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 18,
                                  ),
                                  elevation: 3,
                                ),
                                child: _isLoading
                                    ? SizedBox(
                                        height: 26,
                                        width: 26,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 3,
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                Color
                                              >(Colors.white),
                                        ),
                                      )
                                    : Text(
                                        "VERIFY OTP",
                                        style: GoogleFonts.nunito(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Resend OTP option
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Didn't receive OTP? ",
                                  style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                TextButton(
                                  onPressed: _isLoading ? null : _resendOtp,
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    "Resend OTP",
                                    style: GoogleFonts.nunito(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            // Troubleshooting info
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue[100]!),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 16,
                                        color: Colors.blue[700],
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        "After Verifying OTP:",
                                        style: GoogleFonts.nunito(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "1. After verifying OTP, you will be Registered Successfully\n2. Ensure you have received the username and password via SMS\n3. Use the Username and Password to Login\n4. Contact support if issue persists",
                                    style: GoogleFonts.nunito(
                                      fontSize: 11,
                                      color: Colors.blue[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Success Dialog
          if (_showSuccessDialog)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: _buildSuccessDialog(),
            ),
        ],
      ),
    );
  }

  // Build registration form
  Widget _buildRegistrationForm(Size size) {
    return SingleChildScrollView(
      child: SizedBox(
        height: size.height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Image.asset("assets/logo1.png", height: 120),
              const SizedBox(height: 20),

              // Welcome Back! text
              Align(
                alignment: Alignment.center,
                child: Text(
                  "Welcome Back!",
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // "Create a new account" text
              Align(
                alignment: Alignment.center,
                child: Text(
                  "Create a new account",
                  style: GoogleFonts.nunito(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // White card with form
              Expanded(
                child: Container(
                  width: size.width,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Error/Success message
                      if (_errorMessage.isNotEmpty)
                        Container(
                          width: size.width,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 15),
                          decoration: BoxDecoration(
                            color: _isError
                                ? Colors.red.withOpacity(0.1)
                                : (_isSuccess
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.blue.withOpacity(0.1)),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _isError
                                  ? Colors.red
                                  : (_isSuccess ? Colors.green : Colors.blue),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _isError
                                    ? Icons.error_outline
                                    : (_isSuccess
                                          ? Icons.check_circle
                                          : Icons.info_outline),
                                color: _isError
                                    ? Colors.red
                                    : (_isSuccess ? Colors.green : Colors.blue),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorMessage,
                                  style: GoogleFonts.nunito(
                                    color: _isError
                                        ? Colors.red
                                        : (_isSuccess
                                              ? Colors.green
                                              : Colors.blue),
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Scrollable form fields
                      Expanded(
                        child: SingleChildScrollView(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Company name
                                TextFormField(
                                  controller: _companyNameController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "Company name *",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter company name';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 15),

                                // Customer name
                                TextFormField(
                                  controller: _customerNameController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "Customer name *",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter customer name';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 15),

                                // Mobile number
                                TextFormField(
                                  controller: _mobileController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "Mobile number",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                    prefixText: "+91 ",
                                    prefixStyle: GoogleFonts.nunito(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value != null && value.isNotEmpty) {
                                      if (!_isValidMobile(value)) {
                                        return 'Please enter valid 10-digit mobile number';
                                      }
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 15),

                                // GST number (Optional)
                                TextFormField(
                                  controller: _gstController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "GST number (Optional)",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 15),

                                // Branch question
                                Text(
                                  "Do you have any branch? *",
                                  style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Yes/No radio buttons
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: "Yes",
                                      groupValue: _branch,
                                      activeColor: primaryColor,
                                      onChanged: (String? value) {
                                        setState(() {
                                          _branch = value;
                                        });
                                      },
                                    ),
                                    Text(
                                      'Yes',
                                      style: GoogleFonts.nunito(
                                        color: Colors.black87,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Radio<String>(
                                      value: "No",
                                      groupValue: _branch,
                                      activeColor: primaryColor,
                                      onChanged: (String? value) {
                                        setState(() {
                                          _branch = value;
                                        });
                                      },
                                    ),
                                    Text(
                                      'No',
                                      style: GoogleFonts.nunito(
                                        color: Colors.black87,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 15),

                                // Email ID
                                TextFormField(
                                  controller: _emailController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "Email ID *",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter email address';
                                    }
                                    if (!_isValidEmail(value)) {
                                      return 'Please enter valid email address';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 15),

                                // Address
                                TextFormField(
                                  controller: _addressController,
                                  style: GoogleFonts.nunito(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    labelText: "Address (Optional)",
                                    labelStyle: GoogleFonts.nunito(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[100],
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: primaryColor,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  validator: (value) {
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Register button
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            elevation: 3,
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          Colors.white,
                                        ),
                                  ),
                                )
                              : Text(
                                  "REGISTER",
                                  style: GoogleFonts.nunito(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final ValueNotifier<bool> _loadingNotifier = ValueNotifier(false);

    return Scaffold(
      backgroundColor: primaryColor,
      body: Stack(
        children: [
          if (_showOtpScreen && _mobileNumber != null)
            _buildOtpVerificationScreen()
          else
            _buildRegistrationForm(size),

          // Success Dialog
          if (_showSuccessDialog)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: _buildSuccessDialog(),
            ),
        ],
      ),
    );
  }
}
