import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class ApplicationScreen extends StatefulWidget {
  const ApplicationScreen({super.key});

  @override
  State<ApplicationScreen> createState() => _ApplicationScreenState();
}

class _ApplicationScreenState extends State<ApplicationScreen> {
  // Text editing controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController fatherHusbandController = TextEditingController();
  final TextEditingController aadharController = TextEditingController();
  final TextEditingController panController = TextEditingController();
  final TextEditingController branchController = TextEditingController();
  final TextEditingController agentController = TextEditingController();
  final TextEditingController educationController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController genderController = TextEditingController();
  final TextEditingController pincodeController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController remarksController = TextEditingController();
  final TextEditingController verifiedByController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController occupationController = TextEditingController();
  final TextEditingController loanValueController = TextEditingController();
  final TextEditingController groupnameController = TextEditingController();
  final TextEditingController areaController = TextEditingController();
  final TextEditingController bankIdController = TextEditingController();

  // Focus nodes
  final FocusNode nameFocusNode = FocusNode();
  final FocusNode mobileFocusNode = FocusNode();
  final FocusNode ageFocusNode = FocusNode();
  final FocusNode agentFocusNode = FocusNode();
  final FocusNode genderFocusNode = FocusNode();
  final FocusNode verifiedByFocusNode = FocusNode();

  // Variables from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;
  String? staffId;
  String? ledgerId;

  // Auto-suggest variables
  List<dynamic> _allCustomers = [];
  List<dynamic> _foundCustomers = [];
  int? _selectedIndex;
  bool _isLoadingCustomers = false;

  // For tracking which field is active
  String _activeSearchField = 'name';

  // To track if user selected from auto-fill or is entering new customer
  bool _isAutoFilledCustomer = false;

  // Loading state for save operation
  bool _isSaving = false;

  // Dropdown values
  String? selectedSource;
  String? selectedCategory;

  // Dropdown options (Old hardcoded lists - will be replaced with API data)
  final List<String> sourceList = [
    "Direct",
    "Agent",
    "Reference",
    "Online",
    "Walk-in",
  ];

  // New variables for API dropdowns
  List<Map<String, dynamic>> _categoryList = [];
  List<Map<String, dynamic>> _stateList = [];
  String? _selectedCategoryId;
  String? _selectedStateId;
  bool _isLoadingCategories = false;
  bool _isLoadingStates = false;

  // Validation error messages
  String? _mobileError;
  String? _aadharError;
  String? _panError;
  String? _pincodeError;

  // Gender dropdown value
  String? _selectedGender;

  // Gender options
  final List<String> _genderOptions = ['male', 'female', 'others'];

  // Validation patterns
  static final RegExp _mobileRegExp = RegExp(
    r'^[6-9]\d{9}$',
  ); // Indian mobile: starts with 6-9, 10 digits
  static final RegExp _aadharRegExp = RegExp(
    r'^\d{12}$',
  ); // Aadhar: exactly 12 digits
  static final RegExp _panRegExp = RegExp(
    r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$',
  ); // PAN: ABCDE1234F format
  static final RegExp _pincodeRegExp = RegExp(
    r'^\d{6}$',
  ); // Pincode: exactly 6 digits

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();

    // Add listeners for validation
    mobileController.addListener(_validateMobile);
    aadharController.addListener(_validateAadhar);
    panController.addListener(_validatePan);
    pincodeController.addListener(_validatePincode);

    // Add listener to name field for auto-suggest
    nameController.addListener(() {
      _filterCustomers(nameController.text, 'name');
      setState(() {
        _activeSearchField = 'name';
      });
    });

    // Listen to focus changes
    nameFocusNode.addListener(() {
      if (nameFocusNode.hasFocus && nameController.text.isNotEmpty) {
        _filterCustomers(nameController.text, 'name');
      } else {
        setState(() {
          _foundCustomers = [];
        });
      }
    });
  }

  // Validation functions
  void _validateMobile() {
    final text = mobileController.text.replaceAll(
      RegExp(r'\s'),
      '',
    ); // Remove spaces
    if (text.isEmpty) {
      setState(() {
        _mobileError = null;
      });
    } else if (text.length < 10) {
      setState(() {
        _mobileError = 'Mobile number must be 10 digits';
      });
    } else if (text.length > 10) {
      setState(() {
        _mobileError = 'Mobile number cannot exceed 10 digits';
      });
    } else if (!_mobileRegExp.hasMatch(text)) {
      setState(() {
        _mobileError = 'Enter valid Indian mobile number (6-9XXXXXXXXX)';
      });
    } else {
      setState(() {
        _mobileError = null;
      });
    }
  }

  void _validateAadhar() {
    final text = aadharController.text.replaceAll(
      RegExp(r'\s|-'),
      '',
    ); // Remove spaces and hyphens
    if (text.isEmpty) {
      setState(() {
        _aadharError = null;
      });
    } else if (text.length < 12) {
      setState(() {
        _aadharError = 'Aadhar must be 12 digits';
      });
    } else if (text.length > 12) {
      setState(() {
        _aadharError = 'Aadhar cannot exceed 12 digits';
      });
    } else if (!_aadharRegExp.hasMatch(text)) {
      setState(() {
        _aadharError = 'Enter valid 12-digit Aadhar number';
      });
    } else {
      setState(() {
        _aadharError = null;
      });
    }
  }

  void _validatePan() {
    final text = panController.text.trim().toUpperCase();
    if (text.isEmpty) {
      setState(() {
        _panError = null;
      });
    } else if (!_panRegExp.hasMatch(text)) {
      setState(() {
        _panError = 'Enter valid PAN (ABCDE1234F format)';
      });
    } else {
      setState(() {
        _panError = null;
      });
    }
  }

  void _validatePincode() {
    final text = pincodeController.text.replaceAll(RegExp(r'\s'), '');
    if (text.isEmpty) {
      setState(() {
        _pincodeError = null;
      });
    } else if (!_pincodeRegExp.hasMatch(text)) {
      setState(() {
        _pincodeError = 'Enter valid 6-digit pincode';
      });
    } else {
      setState(() {
        _pincodeError = null;
      });
    }
  }

  // Format mobile number as user types

  // Format Aadhar number as user types
  void _formatAadhar(String value) {
    final newText = value.replaceAll(RegExp(r'\D'), ''); // Remove non-digits
    if (newText.length <= 12) {
      String formatted = '';
      for (int i = 0; i < newText.length; i++) {
        if (i == 4 || i == 8) {
          formatted += '-${newText[i]}';
        } else {
          formatted += newText[i];
        }
      }
      if (aadharController.text != formatted) {
        aadharController.value = aadharController.value.copyWith(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
          composing: TextRange.empty,
        );
      }
    }
  }

  // Format PAN as user types
  void _formatPan(String value) {
    final newText = value.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
    if (newText.length <= 10) {
      if (panController.text != newText) {
        panController.value = panController.value.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
          composing: TextRange.empty,
        );
      }
    }
  }

  // Format pincode as user types
  void _formatPincode(String value) {
    final newText = value.replaceAll(RegExp(r'\D'), '');
    if (newText.length <= 6) {
      if (pincodeController.text != newText) {
        pincodeController.value = pincodeController.value.copyWith(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
          composing: TextRange.empty,
        );
      }
    }
  }

  // Date picker function for DOB
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            primaryColor: const Color(0xFF7A4AA5),
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF7A4AA5),
              onPrimary: Colors.white,
            ),
            buttonTheme: const ButtonThemeData(
              textTheme: ButtonTextTheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      final formattedDate = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      dobController.text = formattedDate;
    }
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      setState(() {
        cid = prefs.getString('cid') ?? '21472147';
        ln = prefs.getString('ln') ?? '13';
        lt = prefs.getString('lt') ?? '278';
        deviceId = prefs.getString('device_id') ?? '9292';
        uid = prefs.getInt('uid')?.toString() ?? '12'; // Staff ID for API
        staffId = prefs.getInt('uid')?.toString() ?? '7'; // Default staff ID
        ledgerId = prefs.getInt('led_id')?.toString() ?? '';

        // Auto-fill agent name from user data
        dynamic userData = prefs.get("user_data");
        if (userData != null) {
          try {
            if (userData is String) userData = json.decode(userData);
            if (userData is Map<String, dynamic>) {
              agentController.text = userData["name"]?.toString() ?? "";
            } else if (userData is List && userData.isNotEmpty) {
              agentController.text = userData.first["name"]?.toString() ?? "";
            }
          } catch (_) {}
        }
      });

      // Fetch all customers on init
      _fetchAllCustomers();
      // Fetch dropdown data
      _fetchCategories();
      _fetchStates();
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '12';
        staffId = '7';
      });
    }
  }

  Future<void> _fetchAllCustomers() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      return;
    }

    setState(() {
      _isLoadingCustomers = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '146',
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
          'cus_name': '', // Empty search to get all customers
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true && data['data'] is List) {
          setState(() {
            _allCustomers = data['data'];
            print('Loaded ${_allCustomers.length} customers');
          });
        }
      }
    } catch (e) {
      print('Error fetching all customers: $e');
    } finally {
      setState(() {
        _isLoadingCustomers = false;
      });
    }
  }

  Future<void> _fetchCategories() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      return;
    }

    setState(() {
      _isLoadingCategories = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '171',
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      print('Category API Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false && data['data'] != null) {
          final listData = data['data']['list'] as List?;
          if (listData != null) {
            setState(() {
              _categoryList = List<Map<String, dynamic>>.from(listData);
            });
          }
        }
      }
    } catch (e) {
      print('Error fetching categories: $e');
    } finally {
      setState(() {
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _fetchStates() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      return;
    }

    setState(() {
      _isLoadingStates = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '172',
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      print('State API Response: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false && data['data'] != null) {
          final listData = data['data']['list'] as List?;
          if (listData != null) {
            setState(() {
              _stateList = List<Map<String, dynamic>>.from(listData);
            });
          }
        }
      }
    } catch (e) {
      print('Error fetching states: $e');
    } finally {
      setState(() {
        _isLoadingStates = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _saveNewApplication() async {
    if (cid == null ||
        ln == null ||
        lt == null ||
        deviceId == null ||
        uid == null) {
      return null;
    }

    // Validate required fields before saving
    if (!_validateAllFields()) {
      return null;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Get current date in YYYY-MM-DD format
      final now = DateTime.now();
      final currentDate =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      // Clean the data before sending (remove formatting characters)
      final cleanMobile = mobileController.text.replaceAll(RegExp(r'\s'), '');
      final cleanAadhar = aadharController.text.replaceAll(
        RegExp(r'[\s-]'),
        '',
      );
      final cleanPan = panController.text.trim().toUpperCase();
      final cleanPincode = pincodeController.text.replaceAll(RegExp(r'\s'), '');

      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '147', // Type for creating new application
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
          'uid': uid!, // User ID
          'date': currentDate, // Current date
          'staff': ledgerId ?? '7', // Staff ID from preferences
          'cus_name': nameController.text.trim(),
          'f_husband': fatherHusbandController.text.trim(),
          'mobile': cleanMobile,
          'age': ageController.text.trim(),
          'address': addressController.text.trim(),
          'dob': dobController.text.trim(),
          'adhaar_no': cleanAadhar,
          'pincode': cleanPincode,
          'pan_no': cleanPan,
          'gender': _selectedGender?.toLowerCase() ?? genderController.text.trim().toLowerCase(),
          // Add agent/staff name if available
          'agent': agentController.text.trim(),
          // Send category ID instead of name
          'cate': _selectedCategoryId ?? '',
          // Send state ID instead of name
          'state': _selectedStateId ?? '',
          'remarks': remarksController.text.trim(),
          'v_by': verifiedByController.text.trim(),
          'account': accountNumberController.text.trim(),
          'occption': occupationController.text.trim(),
          'gl_value': loanValueController.text.trim(),
          'cgroup': groupnameController.text.trim(),
          'center': areaController.text.trim(),
          'bank_id_no': bankIdController.text.trim(),

        },
      );

      print('Save API Response Status: ${response.statusCode}');
      print('Save API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true) {
          _showSuccessSnackbar(
            data['message'] ?? 'Application saved successfully',
          );

          // Pop the screen after successful save
          if (mounted) {
            Navigator.pop(context);
          }

          return data;
        } else {
          _showErrorSnackbar(data['message'] ?? 'Failed to save application');
          return null;
        }
      } else {
        _showErrorSnackbar('Server error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error saving application: $e');
      _showErrorSnackbar('Error: $e');
      return null;
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  bool _validateAllFields() {
    bool isValid = true;

    // Check required fields
    if (nameController.text.isEmpty) {
      _showErrorSnackbar('Please enter name');
      isValid = false;
    }

    final mobile = mobileController.text.replaceAll(RegExp(r'\s'), '');
    if (mobile.isEmpty) {
      _showErrorSnackbar('Please enter mobile number');
      isValid = false;
    } else if (!_mobileRegExp.hasMatch(mobile)) {
      _showErrorSnackbar('Please enter valid 10-digit mobile number');
      isValid = false;
    }

    final aadhar = aadharController.text.replaceAll(RegExp(r'[\s-]'), '');
    if (aadhar.isEmpty) {
      _showErrorSnackbar('Please enter Aadhar number');
      isValid = false;
    } else if (!_aadharRegExp.hasMatch(aadhar)) {
      _showErrorSnackbar('Please enter valid 12-digit Aadhar number');
      isValid = false;
    }

    // Validate PAN if entered
    final pan = panController.text.trim().toUpperCase();
    if (pan.isNotEmpty && !_panRegExp.hasMatch(pan)) {
      _showErrorSnackbar('Please enter valid PAN number (ABCDE1234F format)');
      isValid = false;
    }

    // Validate pincode if entered
    final pincode = pincodeController.text.replaceAll(RegExp(r'\s'), '');
    if (pincode.isNotEmpty && !_pincodeRegExp.hasMatch(pincode)) {
      _showErrorSnackbar('Please enter valid 6-digit pincode');
      isValid = false;
    }

    return isValid;
  }

  void _filterCustomers(String searchTerm, String searchField) {
    List<dynamic> results = [];
    if (searchTerm.isEmpty) {
      results = [];
    } else {
      results = _allCustomers.where((customer) {
        if (searchField == 'name') {
          final customerName = (customer['cus_name'] ?? '').toString();
          final id = (customer['id'] ?? '').toString();
          return customerName.toLowerCase().contains(
                searchTerm.toLowerCase(),
              ) ||
              id.toLowerCase().contains(searchTerm.toLowerCase());
        }
        return false;
      }).toList();
    }
    setState(() {
      _foundCustomers = results;
    });
  }

  void _onCustomerSelected(Map<String, dynamic> customer, int index) {
    print('Selected Customer Data: $customer');

    setState(() {
      // Auto-fill all fields from customer data
      nameController.text = customer['cus_name']?.toString() ?? '';
      mobileController.text = customer['mobile']?.toString() ?? '';
      ageController.text = customer['age']?.toString() ?? '';
      dobController.text = customer['dob']?.toString() ?? '';
      fatherHusbandController.text = customer['f_husband']?.toString() ?? '';
      aadharController.text = customer['adhaar_no']?.toString() ?? '';
      panController.text = customer['pan_no']?.toString() ?? '';
      addressController.text = customer['address']?.toString() ?? '';
      
      // Handle gender from existing data
      final genderFromData = customer['gender']?.toString().toLowerCase();
      if (genderFromData != null && genderFromData.isNotEmpty) {
        // Set gender controller for backward compatibility
        genderController.text = genderFromData;
        
        // Set dropdown value if it matches one of our options
        if (_genderOptions.contains(genderFromData)) {
          _selectedGender = genderFromData;
        } else {
          _selectedGender = null;
        }
      }
      
      pincodeController.text = customer['pincode']?.toString() ?? '';

      // Run validations on auto-filled data
      _validateMobile();
      _validateAadhar();
      _validatePan();
      _validatePincode();

      // Try to match category and state from existing data
      final existingCategory = customer['cate']?.toString();
      if (existingCategory != null) {
        for (var cat in _categoryList) {
          if (cat['value'] == existingCategory) {
            _selectedCategoryId = existingCategory;
            break;
          }
        }
      }

      final existingState = customer['state']?.toString();
      if (existingState != null) {
        for (var state in _stateList) {
          if (state['value'] == existingState) {
            _selectedStateId = existingState;
            break;
          }
        }
      }

      _selectedIndex = index;
      _foundCustomers = [];
      _isAutoFilledCustomer = true; // Mark as auto-filled
    });

    FocusScope.of(context).requestFocus(mobileFocusNode);
  }

  // Build customer list similar to loanreceiptscreen1
  Widget _buildCustomerList({required double height}) {
    return Container(
      constraints: BoxConstraints(maxHeight: height * 0.3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.5),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _foundCustomers.length,
        itemBuilder: (context, index) {
          final customer = _foundCustomers[index];

          final id = (customer['id'] ?? '').toString();
          final name = (customer['cus_name'] ?? '').toString();
          final displayText = "$id | $name";

          return Listener(
            onPointerDown: (_) {
              setState(() {
                _selectedIndex = index;
              });
            },
            onPointerMove: (_) {
              setState(() {
                _selectedIndex = index;
              });
            },
            onPointerUp: (_) {
              setState(() {
                _selectedIndex = null;
              });
            },
            child: Material(
              color: _selectedIndex == index
                  ? const Color(0xFF7A4AA5).withOpacity(0.2)
                  : Colors.transparent,
              child: InkWell(
                onTap: () => _onCustomerSelected(customer, index),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onSavePressed() async {
    // First unfocus any text field
    FocusManager.instance.primaryFocus?.unfocus();

    // Run all validations before proceeding
    if (!_validateAllFields()) {
      return;
    }

    // Check if it's an auto-filled customer
    if (_isAutoFilledCustomer) {
      // For auto-filled customers, navigate to next screen
      // Navigator.push(
      //   context,
      //   MaterialPageRoute(
      //     builder: (_) => const VerificationScreen(),
      //   ),
      // );
    } else {
      // For new customers, save to API first
      final result = await _saveNewApplication();
      if (result != null && result['status'] == true) {
        // Note: Screen will be popped in _saveNewApplication after success
      }
    }
  }

  @override
  void dispose() {
    // Remove listeners
    mobileController.removeListener(_validateMobile);
    aadharController.removeListener(_validateAadhar);
    panController.removeListener(_validatePan);
    pincodeController.removeListener(_validatePincode);

    // Dispose controllers
    nameController.dispose();
    mobileController.dispose();
    ageController.dispose();
    dobController.dispose();
    fatherHusbandController.dispose();
    aadharController.dispose();
    panController.dispose();
    branchController.dispose();
    agentController.dispose();
    educationController.dispose();
    addressController.dispose();
    genderController.dispose();
    pincodeController.dispose();

    // Dispose focus nodes
    nameFocusNode.dispose();
    mobileFocusNode.dispose();
    ageFocusNode.dispose();
    agentFocusNode.dispose();
    genderFocusNode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

    // 🔹 Responsive helpers
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFE3D6F5);
    const errorColor = Color(0xFFD32F2F);

    // ---------- LABEL (BOLD + RESPONSIVE) ----------
    Widget fieldLabel(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.006)),
        child: Text(
          text,
          style: TextStyle(
            fontSize: sp(0.034),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    // ---------- TEXTFIELD DECORATION ----------
    InputDecoration fieldDecoration({
      Widget? suffixIcon,
      String? hint,
      String? errorText,
      bool showError = true,
    }) {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.017),
        ),
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: errorText != null && showError ? errorColor : borderColor,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: errorText != null && showError ? errorColor : borderColor,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: errorText != null && showError ? errorColor : purple,
            width: 1.3,
          ),
        ),
        errorText: showError ? errorText : null,
        errorStyle: TextStyle(fontSize: sp(0.028), color: errorColor),
        errorMaxLines: 2,
        suffixIcon: suffixIcon,
      );
    }

    // New dropdown field for API data
    Widget apiDropdownField({
      required String label,
      required String? value,
      required List<Map<String, dynamic>> items,
      required ValueChanged<String?> onChanged,
      bool isLoading = false,
      String? hint,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel(label),
          DropdownButtonFormField<String>(
            value: value,
            hint: isLoading ? Text("Loading...") : Text(hint ?? "Select"),
            items: items
                .map(
                  (item) => DropdownMenuItem(
                    value: item['value']?.toString(),
                    child: Text(item['name']?.toString() ?? ''),
                  ),
                )
                .toList(),
            onChanged: onChanged,
            decoration: fieldDecoration(
              suffixIcon: isLoading
                  ? Padding(
                      padding: EdgeInsets.all(w(0.02)),
                      child: SizedBox(
                        width: w(0.04),
                        height: w(0.04),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: purple,
                        ),
                      ),
                    )
                  : null,
            ),
            isExpanded: true,
          ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        title: Text(
          "NEW LEAD ",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: w(0.055), vertical: h(0.02)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- SECTION HEADER ----------
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: h(0.014),
                horizontal: w(0.04),
              ),
              decoration: BoxDecoration(
                color: purple,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                "Registration Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: h(0.02)),

            // Name field with auto-suggest
            fieldLabel("Name*"),
            TextField(
              controller: nameController,
              focusNode: nameFocusNode,
              decoration: fieldDecoration(
                hint: " ",
                suffixIcon: _isLoadingCustomers
                    ? Padding(
                        padding: EdgeInsets.all(w(0.02)),
                        child: SizedBox(
                          width: w(0.04),
                          height: w(0.04),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: purple,
                          ),
                        ),
                      )
                    : null,
              ),
              textInputAction: TextInputAction.next,
            ),

            // Show customer suggestions list below name field
            // if (_foundCustomers.isNotEmpty && _activeSearchField == 'name')
            //   _buildCustomerList(height: size.height),
            SizedBox(height: h(0.014)),

            // Mobile field with validation
            fieldLabel("Mobile No*"),
            TextField(
              controller: mobileController,
              focusNode: mobileFocusNode,
              decoration: fieldDecoration(
                hint: "Enter 10-digit mobile number",
                errorText: _mobileError,
              ),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              maxLength: 10,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),

            if (_mobileError != null)
              Padding(
                padding: EdgeInsets.only(top: h(0.005), left: w(0.02)),
                child: Text(
                  _mobileError!,
                  style: TextStyle(fontSize: sp(0.028), color: errorColor),
                ),
              ),
            SizedBox(height: h(0.014)),

            fieldLabel("Age"),
            TextField(
              controller: ageController,
              focusNode: ageFocusNode,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              maxLength: 3,
            ),
            SizedBox(height: h(0.014)),

            // Gender dropdown (replacing text field)
            fieldLabel("Gender"),
            DropdownButtonFormField<String>(
              value: _selectedGender,
              hint: Text("Select Gender"),
              items: _genderOptions
                  .map(
                    (gender) => DropdownMenuItem(
                      value: gender,
                      child: Text(
                        gender[0].toUpperCase() + gender.substring(1),
                      ), // Capitalize first letter
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedGender = value;
                  // Also update the gender controller for backward compatibility
                  genderController.text = value ?? '';
                });
              },
              decoration: fieldDecoration(),
              isExpanded: true,
            ),
            SizedBox(height: h(0.014)),

            // Date of Birth with date picker
            fieldLabel("Date of Birth"),
            TextField(
              controller: dobController,
              readOnly: true, // Make it read-only to show picker on tap
              decoration: fieldDecoration(
                hint: "YYYY-MM-DD",
                suffixIcon: IconButton(
                  icon: Icon(Icons.calendar_today, color: purple),
                  onPressed: _selectDate,
                ),
              ),
              onTap: _selectDate, // Open date picker on tap
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Father / Husband Name"),
            TextField(
              controller: fatherHusbandController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),
            fieldLabel("Group Name"),
            TextField(
              controller: groupnameController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),

            // Aadhar field with validation
            fieldLabel("Aadhar Card No*"),
            TextField(
              controller: aadharController,
              decoration: fieldDecoration(
                hint: "1234-5678-9012",
                errorText: _aadharError,
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              onChanged: _formatAadhar,
              maxLength: 14, // 12 digits + 2 hyphens
            ),
            if (_aadharError != null)
              Padding(
                padding: EdgeInsets.only(top: h(0.005), left: w(0.02)),
                child: Text(
                  _aadharError!,
                  style: TextStyle(fontSize: sp(0.028), color: errorColor),
                ),
              ),
            SizedBox(height: h(0.014)),

            // Category dropdown from API
            apiDropdownField(
              label: "Category",
              value: _selectedCategoryId,
              items: _categoryList,
              isLoading: _isLoadingCategories,
              hint: "Select Category",
              onChanged: (val) {
                setState(() {
                  _selectedCategoryId = val;
                });
              },
            ),
            SizedBox(height: h(0.014)),
            fieldLabel("Bank ID"),
            TextField(
              controller: bankIdController,
              keyboardType: TextInputType.number,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),
            fieldLabel("Loan Value"),
            TextField(
              controller: loanValueController,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),

            // PAN field with validation
            fieldLabel("Pan Card No"),
            TextField(
              controller: panController,
              decoration: fieldDecoration(
                hint: "ABCDE1234F",
                errorText: _panError,
              ),
              textInputAction: TextInputAction.next,
              onChanged: _formatPan,
              maxLength: 10,
              textCapitalization: TextCapitalization.characters,
            ),
            if (_panError != null)
              Padding(
                padding: EdgeInsets.only(top: h(0.005), left: w(0.02)),
                child: Text(
                  _panError!,
                  style: TextStyle(fontSize: sp(0.028), color: errorColor),
                ),
              ),
            SizedBox(height: h(0.014)),

            fieldLabel("Account Number"),
            TextField(
              controller: accountNumberController,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("occupation"),
            TextField(
              controller: occupationController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),

            // State dropdown from API
            apiDropdownField(
              label: "State",
              value: _selectedStateId,
              items: _stateList,
              isLoading: _isLoadingStates,
              hint: "Select State",
              onChanged: (val) {
                setState(() {
                  _selectedStateId = val;
                });
              },
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Agent/Staff"),
            TextField(
              controller: agentController,
              focusNode: agentFocusNode,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            // fieldLabel("Verified By"),
            // TextField(
            //   controller: verifiedByController,
            //   focusNode: verifiedByFocusNode,
            //   decoration: fieldDecoration(),
            //   textInputAction: TextInputAction.next,
            // ),
            // SizedBox(height: h(0.014)),
            fieldLabel("Area"),
            TextField(
              controller: areaController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),

            fieldLabel("Residential Address"),
            TextField(
              controller: addressController,
              decoration: fieldDecoration(),
              maxLines: 2,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: h(0.014)),

            // Pincode field with validation
            fieldLabel("Pincode"),
            TextField(
              controller: pincodeController,
              decoration: fieldDecoration(
                hint: "123456",
                errorText: _pincodeError,
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              onChanged: _formatPincode,
              maxLength: 6,
            ),
            if (_pincodeError != null)
              Padding(
                padding: EdgeInsets.only(top: h(0.005), left: w(0.02)),
                child: Text(
                  _pincodeError!,
                  style: TextStyle(fontSize: sp(0.028), color: errorColor),
                ),
              ),
            SizedBox(height: h(0.014)),

            fieldLabel("Remarks"),
            TextField(
              controller: remarksController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            // Info text about auto-fill vs new customer
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: w(0.02),
                vertical: h(0.01),
              ),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.blue.shade700, size: w(0.04)),
                  SizedBox(width: w(0.02)),
                  Expanded(
                    child: Text(
                      _isAutoFilledCustomer
                          ? "✓ Existing customer selected. Will proceed to next step."
                          : "✎ New customer entry. Will save as new application.",
                      style: TextStyle(
                        fontSize: sp(0.03),
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: h(0.02)),

            // ---------- SAVE BUTTON ----------
            SizedBox(
              width: double.infinity,
              height: h(0.058),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: purple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _isSaving ? null : _onSavePressed,
                child: _isSaving
                    ? SizedBox(
                        width: w(0.04),
                        height: w(0.04),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isAutoFilledCustomer ? "PROCEED TO NEXT" : "SAVE LEAD",
                        style: TextStyle(
                          fontSize: sp(0.039),
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            SizedBox(height: h(0.02)),
          ],
        ),
      ),
    );
  }
}