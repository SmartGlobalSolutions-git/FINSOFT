import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class NewSubscriberScreen extends StatefulWidget {
  const NewSubscriberScreen({super.key});

  @override
  State<NewSubscriberScreen> createState() => _NewSubscriberScreenState();
}

class _NewSubscriberScreenState extends State<NewSubscriberScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _aadharController = TextEditingController();
  final TextEditingController _panController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();

  String? _selectedGender;
  bool _isLoading = false;

  // SharedPreferences variables
  String _cid = '';
  String _cusId = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _uid = '';

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences();
  }

  Future<void> _loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        final cidValue = prefs.get('cid');
        _cid = (cidValue is int)
            ? cidValue.toString()
            : (cidValue is String)
                ? cidValue
                : '21472147';
        final uidValue = prefs.get('uid');
        _uid = (uidValue is int)
            ? uidValue.toString()
            : (uidValue is String)
                ? uidValue
                : '';
        final cusIdValue = prefs.get('cus_id');
        _cusId = (cusIdValue is int)
            ? cusIdValue.toString()
            : (cusIdValue is String)
                ? cusIdValue
                : '1003';
        final ltValue = prefs.get('lt');
        _lt = (ltValue is double)
            ? ltValue.toString()
            : (ltValue is String)
                ? ltValue
                : '1244';
        final lnValue = prefs.get('ln');
        _ln = (lnValue is double)
            ? lnValue.toString()
            : (lnValue is String)
                ? lnValue
                : '4525';
        final deviceIdValue = prefs.get('device_id');
        _deviceId = (deviceIdValue is String) ? deviceIdValue : '199';
      });
    } catch (e) {
      print('Error loading SharedPreferences: $e');
    }
  }

  void _clearAllFields() {
    _aadharController.clear();
    _panController.clear();
    _nameController.clear();
    _mobileController.clear();
    _dobController.clear();
    _addressController.clear();
    _pincodeController.clear();
    _cityController.clear();
    _stateController.clear();
    setState(() {
      _selectedGender = null;
    });
    _formKey.currentState?.reset();
  }

  Future<void> _saveSubscriber() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final response = await http.post(
        url,
        body: {
          'type': '40',
          'cid': _cid,
          'cus_id': _cusId,
          'uid': _uid,
          'lt': _lt,
          'ln': _ln,
          'device_id': _deviceId,
          'name': _nameController.text.trim(),
          'email': ' ',
         'aadhar': _aadharController.text.trim().isEmpty ? '' : _aadharController.text.trim(),
         'pan': _panController.text.trim().isEmpty ? '' : _panController.text.trim(),
          'mobile': _mobileController.text.trim(),
          'address': _addressController.text.trim(),
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        print('Server Response: ${response.body}');

        if (data['error'] == false ||
            data['error']?.toString().toLowerCase() == 'false') {
          String successMessage =
              data['error_msg'] ?? 'Data saved successfully';
          _showSuccessDialog(successMessage);
          _clearAllFields();
        } else {
          String errorMessage = data['error_msg'] ?? 'Failed to save data.';
          _showErrorDialog(errorMessage);
        }
      } else {
        _showErrorDialog('Server error: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorDialog('Network error: Please check your internet connection.');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title:
              Text("Success", style: GoogleFonts.nunito(color: Colors.green)),
          content: Text(message, style: GoogleFonts.nunito()),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
              },
              child: Text("OK",
                  style: GoogleFonts.nunito(color: Color(0xff1A237E))),
            ),
          ],
        );
      },
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Error", style: GoogleFonts.nunito(color: Colors.red)),
          content: Text(message, style: GoogleFonts.nunito()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text("OK",
                  style: GoogleFonts.nunito(color: Color(0xff1A237E))),
            ),
          ],
        );
      },
    );
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    return null;
  }

  String? _validateMobile(String? value) {
    if (value == null || value.isEmpty) return 'Mobile number is required';
    if (value.length != 10) return 'Mobile number must be 10 digits';
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'Mobile number must contain only digits';
    }
    return null;
  }

  String? _validateAadhar(String? value) {
    // optional field
    if (value != null && value.isNotEmpty) {
      if (value.length != 12) return 'Aadhar number must be 12 digits';
      if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
        return 'Aadhar number must contain only digits';
      }
    }
    return null;
  }

  String? _validatePAN(String? value) {
    // optional field
    if (value != null && value.isNotEmpty) {
      if (value.length != 10) return 'PAN number must be 10 characters';
      if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(value)) {
        return 'PAN number must be in format: ABCDE1234F';
      }
    }
    return null;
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
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text("New Subscriber",
            style: GoogleFonts.nunito(
                color: Color(0xff1A237E), fontSize: width * 0.050)),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
            horizontal: width * 0.05, vertical: height * 0.02),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Subscriber Information",
                  style: GoogleFonts.nunito(
                      fontSize: width * 0.045, color: Colors.black)),
              SizedBox(height: height * 0.02),

              _buildTextField("Aadhar No (optional)", width,
                  controller: _aadharController,
                  validator: _validateAadhar,
                  keyboardType: TextInputType.number,
                  maxLength: 12),
              SizedBox(height: height * 0.015),

              _buildTextField("PAN No (optional)", width,
                  controller: _panController,
                  validator: _validatePAN,
                  maxLength: 10),
              SizedBox(height: height * 0.015),

              _buildTextField("Name*", width,
                  controller: _nameController,
                  validator: (value) => _validateRequired(value, 'Name')),
              SizedBox(height: height * 0.015),

              _buildTextField("Enter Mobile Number*", width,
                  controller: _mobileController,
                  validator: _validateMobile,
                  keyboardType: TextInputType.phone,
                  maxLength: 10),
              SizedBox(height: height * 0.015),

              TextFormField(
                controller: _dobController,
                readOnly: true,
                validator: (value) => _validateRequired(value, 'Date of Birth'),
                onTap: () async {
                  DateTime? pickedDate = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2000),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (pickedDate != null) {
                    _dobController.text =
                        DateFormat("dd/MM/yyyy").format(pickedDate);
                  }
                },
                decoration: InputDecoration(
                  labelText: "DOB*",
                  labelStyle: GoogleFonts.nunito(color: Color(0xff1A237E)),
                  suffixIcon:
                      Icon(Icons.calendar_month, color: Color(0xff1A237E)),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              SizedBox(height: height * 0.015),

              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: "Gender",
                  labelStyle: GoogleFonts.nunito(color: Color(0xff1A237E)),
                  border:
                      OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                initialValue: _selectedGender,
                items: ["Male", "Female", "Other"]
                    .map((gender) => DropdownMenuItem(
                        value: gender,
                        child: Text(gender,
                            style:
                                GoogleFonts.nunito(color: Color(0xff1A237E)))))
                    .toList(),
                onChanged: (value) => setState(() => _selectedGender = value),
              ),
              SizedBox(height: height * 0.015),

              _buildTextField("Address*", width,
                  controller: _addressController,
                  validator: (value) => _validateRequired(value, 'Address'),
                  maxLines: 2),
              SizedBox(height: height * 0.015),

              _buildTextField("Pincode", width,
                  controller: _pincodeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6),
              SizedBox(height: height * 0.015),

              Row(
                children: [
                  Expanded(
                      child: _buildTextField("City", width,
                          controller: _cityController)),
                  SizedBox(width: width * 0.03),
                  Expanded(
                      child: _buildTextField("State", width,
                          controller: _stateController)),
                ],
              ),
              SizedBox(height: height * 0.04),

              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: 130,
                  height: 40,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _isLoading ? Colors.grey : Colors.orange,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: _isLoading ? null : _saveSubscriber,
                    child: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white)))
                        : Text("Save",
                            style: GoogleFonts.nunito(
                                color: Colors.white, fontSize: 16)),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, double width,
      {TextInputType keyboardType = TextInputType.text,
      int maxLines = 1,
      int? maxLength,
      TextEditingController? controller,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      validator: validator,
      textCapitalization: keyboardType == TextInputType.text
          ? TextCapitalization.words
          : TextCapitalization.none,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.nunito(color: Colors.black),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
        counterText: '',
      ),
    );
  }
}
