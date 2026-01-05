import 'dart:convert';
import 'dart:ffi';

import 'package:microfinsoft_flutter/staff/menu_screens/RECEPIT/loanrecepitscreen2.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../HOME/staffdashboard.dart';

class Loanrecepitscreen1 extends StatefulWidget {
  const Loanrecepitscreen1({super.key});

  @override
  State<Loanrecepitscreen1> createState() => _Loanrecepitscreen1State();
}

class _Loanrecepitscreen1State extends State<Loanrecepitscreen1> {
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _subscriberNameController =
      TextEditingController();
  final TextEditingController _familyNameController = TextEditingController();
  final TextEditingController _mobileNumberController = TextEditingController();

  List<dynamic> _allChitIds = [];
  List<dynamic> _allSubscriberNames = [];
  List<dynamic> _allFamilyNames = [];
  List<dynamic> _foundCustomers = [];
  int? _selectedIndex;

  String _activeSearchField = '';

  // Variables from SharedPreferences
  String _cid = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _token = '';

  // Extra user details for Dashboard
  String _name = '';
  String _uid = '';
  String _mobile = '';
  Map<String, dynamic> _userData = {};

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences().then((_) {
      _fetchAllChitIds();
      _fetchAllSubscriberNames();
      _fetchAllFamilyNames();
    });

    _chitIdController.addListener(() {
      _filterCustomers(_chitIdController.text, 'loan_id');
      setState(() {
        _activeSearchField = 'loan_id';
      });
    });

    _subscriberNameController.addListener(() {
      _filterCustomers(_subscriberNameController.text, 'name');
      setState(() {
        _activeSearchField = 'name';
      });
    });

    _familyNameController.addListener(() {
      _filterFamilyNames(_familyNameController.text);
      setState(() {
        _activeSearchField = 'family_name';
      });
    });

    _mobileNumberController.addListener(() {
      _filterCustomers(_mobileNumberController.text, 'mobile');
      setState(() {
        _activeSearchField = 'mobile';
      });
    });
  }

  // Load all values from SharedPreferences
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

        final ltValue = prefs.get('lt');
        _lt = (ltValue is double)
            ? ltValue.toString()
            : (ltValue is String)
                ? ltValue
                : '012';

        final lnValue = prefs.get('ln');
        _ln = (lnValue is double)
            ? lnValue.toString()
            : (lnValue is String)
                ? lnValue
                : '123';

        final deviceIdValue = prefs.get('device_id');
        _deviceId = (deviceIdValue is String) ? deviceIdValue : '7342';

        final tokenValue = prefs.get('token');
        _token = (tokenValue is String) ? tokenValue : 'srvaco47sr6qrisv';

        final nameValue = prefs.get('name');
        _name = (nameValue is String) ? nameValue : '';

        final uidValue = prefs.get('uid');
        _uid = (uidValue is int)
            ? uidValue.toString()
            : (uidValue is String)
                ? uidValue
                : '0';
        final mobileValue = prefs.get('mobile');
        _mobile = (mobileValue is String) ? mobileValue : '';

        final userDataValue = prefs.getString('userData');
        _userData = userDataValue != null ? jsonDecode(userDataValue) : {};
      });

      print('Loaded LoanReceipt1 SharedPreferences:');
      print(
          'cid: $_cid, lt: $_lt, ln: $_ln, device_id: $_deviceId, token: $_token');
      print('name: $_name, uid: $_uid, mobile: $_mobile, userData: $_userData');
    } catch (e) {
      print('Error loading SharedPreferences: $e');
    }
  }

  @override
  void dispose() {
    _chitIdController.dispose();
    _subscriberNameController.dispose();
    _familyNameController.dispose();
    _mobileNumberController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllChitIds() async {
    final Map<String, dynamic> body = {
      'type': '102',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
    };

    try {
      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == true && data['data'] != null) {
          setState(() {
            _allChitIds = data['data'] ?? [];
          });
        }
      } else {
        setState(() {
          _allChitIds = [];
        });
      }
    } catch (e) {
      setState(() {
        _allChitIds = [];
      });
    }
  }

  Future<void> _fetchAllSubscriberNames() async {
    final Map<String, dynamic> body = {
      'type': '103',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
    };

    try {
      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Subscriber Names API Response: $data');

        if (data['status'] == true && data['data'] != null) {
          final List<dynamic> subscriberData = data['data'];
          final List<Map<String, dynamic>> formattedSubscribers =
              subscriberData.map((item) {
            return {
              'customer_name':
                  item['name'] ?? '',
              'id': item['id']?.toString() ?? '',
            };
          }).toList();

          formattedSubscribers.sort((a, b) {
            final nameA = (a['customer_name'] ?? '').toString().toLowerCase();
            final nameB = (b['customer_name'] ?? '').toString().toLowerCase();
            return nameA.compareTo(nameB);
          });

          setState(() {
            _allSubscriberNames = formattedSubscribers;
          });
          print('Loaded ${_allSubscriberNames.length} subscriber names');
        } else {
          setState(() {
            _allSubscriberNames = [];
          });
        }
      } else {
        setState(() {
          _allSubscriberNames = [];
        });
      }
    } catch (e) {
      print('Error fetching subscriber names: $e');
      setState(() {
        _allSubscriberNames = [];
      });
    }
  }

  Future<void> _fetchAllFamilyNames() async {
    final Map<String, dynamic> body = {
      'type': '104',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'cid': _cid,
    };

    try {
      final response = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Family Names API Response: $data');

        if (data['error'] == false &&
            data['groups'] != null &&
            data['groups']['data'] != null) {
          final List<dynamic> groupData = data['groups']['data'];
          final List<Map<String, dynamic>> formattedGroups = groupData.map((
            item,
          ) {
            return {
              'family_name': item['name'] ?? '',
              'id': item['id']?.toString() ?? '',
              'group_id': item['id']?.toString() ?? '',
            };
          }).toList();

          formattedGroups.sort((a, b) {
            final nameA = (a['family_name'] ?? '').toString().toLowerCase();
            final nameB = (b['family_name'] ?? '').toString().toLowerCase();
            return nameA.compareTo(nameB);
          });

          setState(() {
            _allFamilyNames = formattedGroups;
          });
          print('Loaded ${_allFamilyNames.length} family names');
        } else {
          setState(() {
            _allFamilyNames = [];
          });
        }
      } else {
        setState(() {
          _allFamilyNames = [];
        });
      }
    } catch (e) {
      print('Error fetching family names: $e');
      setState(() {
        _allFamilyNames = [];
      });
    }
  }

  void _filterCustomers(String searchTerm, String searchField) {
    List<dynamic> results = [];
    if (searchTerm.isEmpty) {
      results = [];
    } else {
      if (searchField == 'loan_id') {
        results = _allChitIds.where((customer) {
          return (customer['loan_id'] ?? '').toString().startsWith(searchTerm);
        }).toList();
      } else if (searchField == 'name') {
        final lowerSearchTerm = searchTerm.toLowerCase();
        
        final startsWithList = _allSubscriberNames.where((customer) {
          final customerName = (customer['customer_name'] ?? '').toString().toLowerCase();
          return customerName.startsWith(lowerSearchTerm);
        }).toList();
        
        final containsList = _allSubscriberNames.where((customer) {
          final customerName = (customer['customer_name'] ?? '').toString().toLowerCase();
          return customerName.contains(lowerSearchTerm) && 
                 !customerName.startsWith(lowerSearchTerm);
        }).toList();
        
        results = [...startsWithList, ...containsList];
      } else if (searchField == 'mobile') {
        // Filter by mobile number from _allChitIds - only show numbers that START WITH search term
        results = _allChitIds.where((customer) {
          final mobile = (customer['mobile'] ?? '').toString();
          return mobile.startsWith(searchTerm);
        }).toList();
        
        // Sort results by mobile number in ascending order
        results.sort((a, b) {
          final mobileA = (a['mobile'] ?? '').toString();
          final mobileB = (b['mobile'] ?? '').toString();
          return mobileA.compareTo(mobileB);
        });
      }
    }
    setState(() {
      _foundCustomers = results;
    });
  }

  void _filterFamilyNames(String searchTerm) {
    List<dynamic> results = [];
    if (searchTerm.isEmpty) {
      results = [];
    } else {
      final lowerSearchTerm = searchTerm.toLowerCase();
      
      final startsWithList = _allFamilyNames.where((family) {
        final familyName = (family['family_name'] ?? '').toString().toLowerCase();
        return familyName.startsWith(lowerSearchTerm);
      }).toList();
      
      final containsList = _allFamilyNames.where((family) {
        final familyName = (family['family_name'] ?? '').toString().toLowerCase();
        return familyName.contains(lowerSearchTerm) && 
               !familyName.startsWith(lowerSearchTerm);
      }).toList();
      
      results = [...startsWithList, ...containsList];
    }
    setState(() {
      _foundCustomers = results;
    });
  }

  void _onCustomerSelected(Map<String, dynamic> customer, int index) {
    print('Selected Customer Data: $customer');
    print('Search Type: $_activeSearchField');
    print('Available Keys: ${customer.keys.join(', ')}');

    // Prepare data for next screen based on search type
    Map<String, dynamic> dataForNextScreen = {};
    String searchTypeForNextScreen = _activeSearchField;

    setState(() {
      if (_activeSearchField == 'loan_id') {
        // Already in correct format for loan_id search
        _chitIdController.text = (customer['loan_id'] ?? '').toString();
        _subscriberNameController.text = '';
        _familyNameController.text = '';
        _mobileNumberController.text = '';
        
        dataForNextScreen = customer;
        searchTypeForNextScreen = 'loan_id';
        
      } else if (_activeSearchField == 'name') {
        // For name search, we need to get the corresponding loan data
        _subscriberNameController.text =
            (customer['customer_name'] ?? '').toString();
        _chitIdController.text = '';
        _familyNameController.text = '';
        _mobileNumberController.text = '';
        
        // Try to find this customer in _allChitIds to get loan_id
        final matchingCustomer = _allChitIds.firstWhere(
          (c) => (c['name'] ?? '').toString() == customer['customer_name'],
          orElse: () => customer,
        );
        
        dataForNextScreen = matchingCustomer;
        searchTypeForNextScreen = 'name';
        
      } else if (_activeSearchField == 'family_name') {
        _familyNameController.text = (customer['family_name'] ?? '').toString();
        _chitIdController.text = '';
        _subscriberNameController.text = '';
        _mobileNumberController.text = '';
        
        dataForNextScreen = customer;
        searchTypeForNextScreen = 'family_name';
        
      } else if (_activeSearchField == 'mobile') {
        // For mobile search, we should use loan_id search type
        _mobileNumberController.text = (customer['mobile'] ?? '').toString();
        _chitIdController.text = (customer['loan_id'] ?? '').toString();
        _subscriberNameController.text = '';
        _familyNameController.text = '';
        
        // Convert to loan_id search type for next screen
        dataForNextScreen = {
          'loan_id': customer['loan_id'] ?? '',
          'name': customer['name'] ?? '',
          'mobile': customer['mobile'] ?? '',
        };
        searchTypeForNextScreen = 'loan_id';
      }
      
      _selectedIndex = index;
      _foundCustomers = [];
    });

    print('Passing to next screen:');
    print('Data: $dataForNextScreen');
    print('Search Type: $searchTypeForNextScreen');

    // Navigation to Loanrecepitscreen2
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Loanrecepitscreen2(
          customerData: dataForNextScreen,
          searchType: searchTypeForNextScreen,
        ),
      ),
    );
  }

  void _onFamilyNameSelected(Map<String, dynamic> family, int index) {
    _onCustomerSelected(family, index);
  }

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
          String displayText = '';

          if (_activeSearchField == 'loan_id') {
            final id = (customer['loan_id'] ?? '').toString();
            final name = (customer['name'] ?? customer['customer_name'] ?? '')
                .toString();
            final mobile = (customer['mobile'] ?? '').toString();
            displayText = "$id | $name | $mobile";
          } else if (_activeSearchField == 'name') {
            displayText = (customer['customer_name'] ?? '').toString();
          } else if (_activeSearchField == 'family_name') {
            displayText = (customer['family_name'] ?? '').toString();
          } else if (_activeSearchField == 'mobile') {
            final mobile = (customer['mobile'] ?? '').toString();
            final name = (customer['name'] ?? '').toString();
            final id = (customer['loan_id'] ?? '').toString();
            displayText = "$mobile | $name | Loan ID: $id";
          }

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
                  ? const Color(0xff1A237E).withOpacity(0.2)
                  : Colors.transparent,
              child: InkWell(
                onTap: () => _onCustomerSelected(customer, index),
                child: ListTile(
                  selected: _selectedIndex == index,
                  selectedTileColor: const Color(0xff1A237E).withOpacity(0.2),
                  title: Text(displayText, style: GoogleFonts.nunito()),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => Dashboard(
                  token: _token,
                  name: _name,
                  uid: _uid,
                  userData: _userData,
                  mobile: _mobile,
                  cid: _cid,
                ),
              ),
              (route) => false,
            );
          },
        ),
        title: Text(
          "Loan Receipt",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Loan ID",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _chitIdController,
                decoration: InputDecoration(
                  hintText: "Enter Loan ID",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _activeSearchField == 'loan_id')
                _buildCustomerList(height: height),

              const SizedBox(height: 10),
              Center(
                child: Text(
                  "(Or)",
                  style: GoogleFonts.nunito(color: Colors.black54),
                ),
              ),
              const SizedBox(height: 10),

              Text(
                "Customer Name",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _subscriberNameController,
                decoration: InputDecoration(
                  hintText: "Enter Subscriber Name",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _activeSearchField == 'name')
                _buildCustomerList(height: height),

              const SizedBox(height: 10),
              Center(
                child: Text(
                  "(Or)",
                  style: GoogleFonts.nunito(color: Colors.black54),
                ),
              ),
              const SizedBox(height: 10),

              Text(
                "Group Name",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _familyNameController,
                decoration: InputDecoration(
                  hintText: "Enter Group Name",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty &&
                  _activeSearchField == 'family_name')
                _buildCustomerList(height: height),

              const SizedBox(height: 10),
              Center(
                child: Text(
                  "(Or)",
                  style: GoogleFonts.nunito(color: Colors.black54),
                ),
              ),
              const SizedBox(height: 10),

              Text(
                "Mobile Number",
                style: GoogleFonts.nunito(
                  color: const Color(0xff1A237E),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _mobileNumberController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: "Enter Mobile Number",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                ),
              ),
              if (_foundCustomers.isNotEmpty && _activeSearchField == 'mobile')
                _buildCustomerList(height: height),
            ],
          ),
        ),
      ),
    );
  }
}