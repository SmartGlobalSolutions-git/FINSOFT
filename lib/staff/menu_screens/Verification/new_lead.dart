import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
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
  
  // Focus nodes
  final FocusNode nameFocusNode = FocusNode();
  final FocusNode mobileFocusNode = FocusNode();
  final FocusNode ageFocusNode = FocusNode();
  final FocusNode agentFocusNode = FocusNode();
  final FocusNode genderFocusNode = FocusNode();
  
  // Variables from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;
  String? staffId;
  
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

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();
    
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



  Future<Map<String, dynamic>?> _saveNewApplication() async {
    if (cid == null || ln == null || lt == null || deviceId == null || uid == null) {
      return null;
    }

    // Validate required fields
    if (nameController.text.isEmpty || 
        mobileController.text.isEmpty ||
        aadharController.text.isEmpty) {
      _showErrorSnackbar('Please fill required fields: Name, Mobile, Aadhar');
      return null;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Get current date in YYYY-MM-DD format
      final now = DateTime.now();
      final currentDate = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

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
          'staff': staffId ?? '7', // Staff ID from preferences
          'cus_name': nameController.text.trim(),
          'f_husband': fatherHusbandController.text.trim(),
          'mobile': mobileController.text.trim(),
          'age': ageController.text.trim(),
          'address': addressController.text.trim(),
          'dob': dobController.text.trim(),
          'adhaar_no': aadharController.text.trim(),
          'pincode': pincodeController.text.trim(),
          'pan_no': panController.text.trim(),
          'gender': genderController.text.trim().toLowerCase(),
          // Add agent/staff name if available
          'agent': agentController.text.trim(),
        },
      );

      print('Save API Response Status: ${response.statusCode}');
      print('Save API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true) {
          _showSuccessSnackbar(data['message'] ?? 'Application saved successfully');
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

  void _filterCustomers(String searchTerm, String searchField) {
    List<dynamic> results = [];
    if (searchTerm.isEmpty) {
      results = [];
    } else {
      results = _allCustomers.where((customer) {
        if (searchField == 'name') {
          final customerName = (customer['cus_name'] ?? '').toString();
          final id = (customer['id'] ?? '').toString();
          return customerName.toLowerCase().contains(searchTerm.toLowerCase()) ||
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
      genderController.text = customer['gender']?.toString() ?? '';
      pincodeController.text = customer['pincode']?.toString() ?? '';
      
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
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Colors.grey.shade200,
                        width: 1,
                      ),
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
    
    // Check if it's an auto-filled customer
    if (_isAutoFilledCustomer) {
      // For auto-filled customers, just navigate to next screen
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
        // Navigate to next screen after successful save
        // Navigator.push(
        //   context,
        //   MaterialPageRoute(
        //     builder: (_) => const VerificationScreen(),
        //   ),
        // );
      }
    }
  }

  @override
  void dispose() {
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
    InputDecoration fieldDecoration({Widget? suffixIcon, String? hint}) {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.017),
        ),
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: purple, width: 1.3),
        ),
        suffixIcon: suffixIcon,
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
        padding: EdgeInsets.symmetric(
          horizontal: w(0.055),
          vertical: h(0.02),
        ),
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

            fieldLabel("Mobile No*"),
            TextField(
              controller: mobileController,
              focusNode: mobileFocusNode,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Age"),
            TextField(
              controller: ageController,
              focusNode: ageFocusNode,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Gender"),
            TextField(
              controller: genderController,
              focusNode: genderFocusNode,
              decoration: fieldDecoration(hint: "male/female"),
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Date of Birth"),
            TextField(
              controller: dobController,
              decoration: fieldDecoration(hint: "YYYY-MM-DD"),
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

            fieldLabel("Aadhar Card No*"),
            TextField(
              controller: aadharController,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Pincode"),
            TextField(
              controller: pincodeController,
              decoration: fieldDecoration(),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: h(0.014)),

            fieldLabel("Pan Card No"),
            TextField(
              controller: panController,
              decoration: fieldDecoration(),
              textInputAction: TextInputAction.next,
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

            fieldLabel("Residential Address"),
            TextField(
              controller: addressController,
              decoration: fieldDecoration(),
              maxLines: 2,
              textInputAction: TextInputAction.done,
            ),
            SizedBox(height: h(0.014)),

            // Info text about auto-fill vs new customer
            Container(
              padding: EdgeInsets.symmetric(horizontal: w(0.02), vertical: h(0.01)),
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