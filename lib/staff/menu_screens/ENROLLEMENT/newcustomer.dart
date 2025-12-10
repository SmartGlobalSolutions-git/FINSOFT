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

  String? _selectedGender;
  bool _isLoading = false;
  bool _isFetchingDropdowns = false;

  // District and State dropdown variables
  List<Map<String, dynamic>> _districts = [];
  List<Map<String, dynamic>> _states = [];
  int? _selectedDistrictId;
  int? _selectedStateId;
  String? _selectedDistrictName;
  String? _selectedStateName;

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
                : '145'; // Changed to 145 as per API requirement
        final lnValue = prefs.get('ln');
        _ln = (lnValue is double)
            ? lnValue.toString()
            : (lnValue is String)
                ? lnValue
                : '145'; // Changed to 145 as per API requirement
        final deviceIdValue = prefs.get('device_id');
        _deviceId = (deviceIdValue is String) ? deviceIdValue : '12345'; // Changed to 12345 as per API requirement
      });
      
      // Fetch dropdown data after loading prefs
      _fetchDropdownData();
    } catch (e) {
      print('Error loading SharedPreferences: $e');
    }
  }

  Future<void> _fetchDropdownData() async {
    setState(() {
      _isFetchingDropdowns = true;
    });

    try {
      // Debug print
      print('Fetching dropdowns with: cid=$_cid, lt=$_lt, ln=$_ln, device_id=$_deviceId');

      // Fetch states - API type 129
      final stateResponse = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: {
          'type': '129',
          'cid': _cid,
          'lt': _lt,
          'ln': _ln,
          'device_id': _deviceId,
        },
      );

      print('State API Response Status: ${stateResponse.statusCode}');
      print('State API Response Body: ${stateResponse.body}');

      if (stateResponse.statusCode == 200) {
        final stateData = json.decode(stateResponse.body);
        print('Parsed State Data: $stateData');
        
        if (stateData['error'] == false && stateData['data'] is List) {
          final stateList = List<Map<String, dynamic>>.from(stateData['data']);
          print('State List: $stateList');
          
          setState(() {
            _states = stateList;
            // Select first state by default if available
            if (_states.isNotEmpty) {
              _selectedStateId = _states[0]['id'];
              _selectedStateName = _states[0]['name'];
              print('Selected State: $_selectedStateId - $_selectedStateName');
            } else {
              print('No states found in API response');
            }
          });
        } else {
          print('State API error: ${stateData['error']}');
          // Add a default state for testing
          setState(() {
            _states = [
              {'id': 1, 'name': 'Tamilnadu'}
            ];
            _selectedStateId = 1;
            _selectedStateName = 'Tamilnadu';
          });
        }
      } else {
        print('Failed to fetch states: ${stateResponse.statusCode}');
        // Add a default state for testing
        setState(() {
          _states = [
            {'id': 1, 'name': 'Tamilnadu'}
          ];
          _selectedStateId = 1;
          _selectedStateName = 'Tamilnadu';
        });
      }

      // Fetch districts - API type 130
      final districtResponse = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: {
          'type': '130',
          'cid': _cid,
          'lt': _lt,
          'ln': _ln,
          'device_id': _deviceId,
        },
      );

      print('District API Response Status: ${districtResponse.statusCode}');
      print('District API Response Body: ${districtResponse.body}');

      if (districtResponse.statusCode == 200) {
        final districtData = json.decode(districtResponse.body);
        print('Parsed District Data: $districtData');
        
        if (districtData['error'] == false && districtData['data'] is List) {
          final districtList = List<Map<String, dynamic>>.from(districtData['data']);
          print('District List: $districtList');
          
          setState(() {
            _districts = districtList;
            // Select first district by default if available
            if (_districts.isNotEmpty) {
              _selectedDistrictId = _districts[0]['id'];
              _selectedDistrictName = _districts[0]['name'];
              print('Selected District: $_selectedDistrictId - $_selectedDistrictName');
            } else {
              print('No districts found in API response');
            }
          });
        } else {
          print('District API error: ${districtData['error']}');
          // Add default districts for testing
          setState(() {
            _districts = [
              {'id': 1, 'name': 'MADURAI'},
              {'id': 2, 'name': 'VIRUTHUNAGAR'},
              {'id': 3, 'name': 'Coimbatore'},
              {'id': 4, 'name': 'dindugul'}
            ];
            _selectedDistrictId = 1;
            _selectedDistrictName = 'MADURAI';
          });
        }
      } else {
        print('Failed to fetch districts: ${districtResponse.statusCode}');
        // Add default districts for testing
        setState(() {
          _districts = [
            {'id': 1, 'name': 'MADURAI'},
            {'id': 2, 'name': 'VIRUTHUNAGAR'},
            {'id': 3, 'name': 'Coimbatore'},
            {'id': 4, 'name': 'dindugul'}
          ];
          _selectedDistrictId = 1;
          _selectedDistrictName = 'MADURAI';
        });
      }
    } catch (e) {
      print('Error fetching dropdown data: $e');
      // Add default data for testing
      setState(() {
        _states = [
          {'id': 1, 'name': 'Tamilnadu'}
        ];
        _selectedStateId = 1;
        _selectedStateName = 'Tamilnadu';
        
        _districts = [
          {'id': 1, 'name': 'MADURAI'},
          {'id': 2, 'name': 'VIRUTHUNAGAR'},
          {'id': 3, 'name': 'Coimbatore'},
          {'id': 4, 'name': 'dindugul'}
        ];
        _selectedDistrictId = 1;
        _selectedDistrictName = 'MADURAI';
      });
    } finally {
      setState(() {
        _isFetchingDropdowns = false;
      });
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
    setState(() {
      _selectedGender = null;
      // Reset to first items if available
      if (_districts.isNotEmpty) {
        _selectedDistrictId = _districts[0]['id'];
        _selectedDistrictName = _districts[0]['name'];
      }
      if (_states.isNotEmpty) {
        _selectedStateId = _states[0]['id'];
        _selectedStateName = _states[0]['name'];
      }
    });
    _formKey.currentState?.reset();
  }

  Future<void> _saveSubscriber() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate dropdown selections
    if (_selectedDistrictId == null) {
      _showErrorDialog("Please select a district");
      return;
    }
    if (_selectedStateId == null) {
      _showErrorDialog("Please select a state");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');

      // Prepare request body
      final requestBody = {
        'type': '121',
        'cid': _cid,
        'lt': _lt,
        'ln': _ln,
        'device_id': _deviceId,
        'name': _nameController.text.trim(),
        'dob': _dobController.text.trim(),
        'address': _addressController.text.trim(),
        'aadhar': _aadharController.text.trim(),
        'email': '${_mobileController.text.trim()}@email.com', // Fixed email format
        'mobile': _mobileController.text.trim(),
        'pan': _panController.text.trim(),
        'gender': _selectedGender ?? '',
        'pincode': _pincodeController.text.trim(),
        'district': _selectedDistrictId.toString(),
        'state': _selectedStateId.toString(),
      };

      print("🔍 API Request Body:");
      print(requestBody);

      final response = await http.post(url, body: requestBody);

      print("🔍 Server Response Status: ${response.statusCode}");
      print("🔍 Server Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data["error"] == false) {
          _showSuccessDialog(data["error_msg"] ?? "Data inserted successfully");
          _clearAllFields();
        } else {
          _showErrorDialog(data["error_msg"] ?? "Failed to save");
        }
      } else {
        _showErrorDialog("Server error: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ Save Error: $e");
      _showErrorDialog("Network error. Please try again.");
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
        title: Text("New Customer",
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
              Text("Customer Information",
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
                value: _selectedGender,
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

              // District Dropdown
              _buildDistrictDropdown(width),
              SizedBox(height: height * 0.015),

              // State Dropdown
              _buildStateDropdown(width),
              SizedBox(height: height * 0.04),

              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: 130,
                  height: 40,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          (_isLoading || _isFetchingDropdowns) ? Colors.grey : Colors.orange,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: (_isLoading || _isFetchingDropdowns) ? null : _saveSubscriber,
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

  Widget _buildDistrictDropdown(double width) {
    return DropdownButtonFormField<int>(
      decoration: InputDecoration(
        labelText: "District*",
        labelStyle: GoogleFonts.nunito(color: Color(0xff1A237E)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        suffixIcon: _isFetchingDropdowns
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(Icons.arrow_drop_down, color: Color(0xff1A237E)),
      ),
      value: _selectedDistrictId,
      items: _districts.map((district) {
        return DropdownMenuItem<int>(
          value: district['id'],
          child: Text(
            district['name'] ?? 'Unknown',
            style: GoogleFonts.nunito(color: Color(0xff1A237E)),
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedDistrictId = value;
          final selectedDistrict = _districts.firstWhere(
            (d) => d['id'] == value,
            orElse: () => {'id': value, 'name': 'Unknown'}
          );
          _selectedDistrictName = selectedDistrict['name'];
          print('District changed to: $value - $_selectedDistrictName');
        });
      },
      validator: (value) {
        if (value == null) return 'Please select a district';
        return null;
      },
    );
  }

  Widget _buildStateDropdown(double width) {
    return DropdownButtonFormField<int>(
      decoration: InputDecoration(
        labelText: "State*",
        labelStyle: GoogleFonts.nunito(color: Color(0xff1A237E)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        suffixIcon: _isFetchingDropdowns
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : Icon(Icons.arrow_drop_down, color: Color(0xff1A237E)),
      ),
      value: _selectedStateId,
      items: _states.map((state) {
        return DropdownMenuItem<int>(
          value: state['id'],
          child: Text(
            state['name'] ?? 'Unknown',
            style: GoogleFonts.nunito(color: Color(0xff1A237E)),
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedStateId = value;
          final selectedState = _states.firstWhere(
            (s) => s['id'] == value,
            orElse: () => {'id': value, 'name': 'Unknown'}
          );
          _selectedStateName = selectedState['name'];
          print('State changed to: $value - $_selectedStateName');
        });
      },
      validator: (value) {
        if (value == null) return 'Please select a state';
        return null;
      },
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