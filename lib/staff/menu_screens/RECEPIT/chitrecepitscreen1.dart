import 'dart:convert';
 //import 'package:chitsoft_flutter/staff/Dashboard/staffdashboard.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../HOME/staffdashboard.dart';
import 'chitrecepitscreen2.dart';

class recipt1 extends StatefulWidget {
  const recipt1({super.key});

  @override
  State<recipt1> createState() => _recipt1State();
}

class _recipt1State extends State<recipt1> {
  final TextEditingController _chitIdController = TextEditingController();
  final TextEditingController _subscriberNameController =
  TextEditingController();
  final TextEditingController _familyNameController = TextEditingController();

  List<dynamic> _allChitIds = [];
  List<dynamic> _allSubscriberNames = [];
  List<dynamic> _allFamilyNames = [];
  List<dynamic> _foundCustomers = [];
  int? _selectedIndex;

  String _activeSearchField = '';

  // Variables to store values from SharedPreferences
  String _cid = '';
  String _lt = '';
  String _ln = '';
  String _deviceId = '';
  String _token = '';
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
      _fetchAllChitIds();
      _filterCustomers(_chitIdController.text, 'chit_id');
      setState(() {
        _activeSearchField = 'chit_id';
      });
    });

    _subscriberNameController.addListener(() {
      _fetchAllSubscriberNames();
      _filterCustomers(_subscriberNameController.text, 'name');
      setState(() {
        _activeSearchField = 'name';
      });
    });

    _familyNameController.addListener(() {
      _fetchAllFamilyNames();
      _filterFamilyNames(_familyNameController.text);
      setState(() {
        _activeSearchField = 'family_name';
      });
    });
  }

  // Function to load values from SharedPreferences
  Future<void> _loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      setState(() {
        // Core values
        _cid = prefs.getString('cid') ?? '21472147';
        _lt = prefs.getString('lt') ?? '122';
        _ln = prefs.getString('ln') ?? '123';
        _deviceId = prefs.getString('device_id') ?? '1234';
        _token = prefs.getString('token') ?? '145';

        // Extra user details
        _name = prefs.getString('name') ?? '';
        _uid = prefs.getString('uid') ?? '';
        _mobile = prefs.getString('mobile') ?? '';

        final userDataStr = prefs.getString('userData');
        if (userDataStr != null && userDataStr.isNotEmpty) {
          try {
            _userData = json.decode(userDataStr);
          } catch (_) {
            _userData = {};
          }
        }
      });

      print('Loaded from SharedPreferences for Receipt Screen:');
      print(
          'cid: $_cid, lt: $_lt, ln: $_ln, device_id: $_deviceId, token: $_token, name: $_name, uid: $_uid, mobile: $_mobile');
    } catch (e) {
      print('Error loading SharedPreferences: $e');
    }
  }

  @override
  void dispose() {
    _chitIdController.dispose();
    _subscriberNameController.dispose();
    _familyNameController.dispose();
    super.dispose();
  }

  Future<void> _fetchAllChitIds() async {
    final Map<String, dynamic> body = {
      'type': '21',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
      'search': _chitIdController.text,
    };

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          setState(() {
            _allChitIds = data;
          });
        } else if (data['status'] == true && data['data'] != null) {
          setState(() {
            _allChitIds = data['data'] ?? [];
          });
        } else {
          setState(() {
            _allChitIds = [];
          });
        }
      } else {
        setState(() {
          _allChitIds = [];
        });
        print('Failed to load chit ID data: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _allChitIds = [];
      });
      print('Error fetching chit ID data: $e');
    }
  }

  Future<void> _fetchAllSubscriberNames() async {
    final Map<String, dynamic> body = {
      'type': '22',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
      'search': _subscriberNameController.text,
    };

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          setState(() {
            _allSubscriberNames = data;
          });
        } else if (data['status'] == true && data['data'] != null) {
          setState(() {
            _allSubscriberNames = data['data'] ?? [];
          });
        } else {
          setState(() {
            _allSubscriberNames = [];
          });
        }
      } else {
        setState(() {
          _allSubscriberNames = [];
        });
        print('Failed to load subscriber names: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _allSubscriberNames = [];
      });
      print('Error fetching subscriber names: $e');
    }
  }

  Future<void> _fetchAllFamilyNames() async {
    final Map<String, dynamic> body = {
      'type': '23',
      'lt': _lt,
      'ln': _ln,
      'device_id': _deviceId,
      'token': _token,
      'cid': _cid,
      'search': _familyNameController.text,
    };

    try {
      final response = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List) {
          setState(() {
            _allFamilyNames = data;
          });
        } else if (data['status'] == true && data['data'] != null) {
          setState(() {
            _allFamilyNames = data['data'] ?? [];
          });
        } else {
          setState(() {
            _allFamilyNames = [];
          });
        }
      } else {
        setState(() {
          _allFamilyNames = [];
        });
        print('Failed to load family names: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _allFamilyNames = [];
      });
      print('Error fetching family names: $e');
    }
  }

  void _filterCustomers(String searchTerm, String searchField) {
    List<dynamic> results = [];
    if (searchTerm.isEmpty) {
      results = [];
    } else {
      if (searchField == 'chit_id') {
        results = _allChitIds.where((customer) {
          return (customer['chit_id'] ?? '')
              .toString()
              .startsWith(searchTerm);
        }).toList();
      } else if (searchField == 'name') {
        results = _allSubscriberNames.where((customer) {
          return (customer['name'] ?? '')
              .toString()
              .toLowerCase()
              .contains(searchTerm.toLowerCase());
        }).toList();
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
      results = _allFamilyNames.where((family) {
        return (family['family_name'] ?? '')
            .toString()
            .toLowerCase()
            .contains(searchTerm.toLowerCase());
      }).toList();

      if (results.isEmpty) {
        results = _allFamilyNames.where((family) {
          final chitIds = family['chit_ids'] ?? [];
          return chitIds.any(
                  (chitId) => chitId.toString().contains(searchTerm));
        }).toList();
      }
    }
    setState(() {
      _foundCustomers = results;
    });
  }

  void _onCustomerSelected(Map<String, dynamic> customer, int index) {
    setState(() {
      if (customer.containsKey('chit_id')) {
        _chitIdController.text = (customer['chit_id'] ?? '').toString();
        _subscriberNameController.text = '';
        _familyNameController.text = '';
      } else if (customer.containsKey('name')) {
        _subscriberNameController.text =
            (customer['name'] ?? '').toString();
        _chitIdController.text = '';
        _familyNameController.text = '';
      } else if (customer.containsKey('family_name')) {
        _familyNameController.text =
            (customer['family_name'] ?? '').toString();
        _chitIdController.text = '';
        _subscriberNameController.text = '';
      }
      _selectedIndex = index;
      _foundCustomers = [];
    });

    String searchType;
    String searchValue;

    if (customer.containsKey('chit_id')) {
      searchType = 'chit_id';
      searchValue = (customer['chit_id'] ?? '').toString();
    } else if (customer.containsKey('name')) {
      searchType = 'name';
      searchValue = (customer['name'] ?? '').toString();
    } else {
      searchType = 'family_name';
      searchValue = (customer['family_name'] ?? '').toString();
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReceiptScreen2(
          searchType: searchType,
          searchValue: searchValue,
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
          final displayText = _activeSearchField == 'chit_id'
              ? (customer['chit_id'] ?? '').toString()
              : (customer['name'] ?? '').toString();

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
                  selectedTileColor:
                  const Color(0xff1A237E).withOpacity(0.2),
                  title: Text(
                    displayText,
                    style: GoogleFonts.nunito(),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFamilyList({required double height}) {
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
          final family = _foundCustomers[index];
          final displayText = (family['family_name'] ?? '').toString();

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
                onTap: () => _onFamilyNameSelected(family, index),
                child: ListTile(
                  selected: _selectedIndex == index,
                  selectedTileColor:
                  const Color(0xff1A237E).withOpacity(0.2),
                  title: Text(
                    displayText,
                    style: GoogleFonts.nunito(),
                  ),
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
          "Chit Receipt",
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
                "Chit ID",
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
                  hintText: "Enter Chit ID",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 10),
                ),
              ),
              if (_foundCustomers.isNotEmpty &&
                  _activeSearchField == 'chit_id')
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
                "Subscriber Name",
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
                      vertical: 12, horizontal: 10),
                ),
              ),
              if (_foundCustomers.isNotEmpty &&
                  _activeSearchField == 'name')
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
                "Family Name",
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
                  hintText: "Enter Family Name or Chit ID",
                  hintStyle: GoogleFonts.nunito(color: Colors.black45),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 10),
                ),
              ),
              if (_foundCustomers.isNotEmpty &&
                  _activeSearchField == 'family_name')
                _buildFamilyList(height: height),
            ],
          ),
        ),
      ),
    );
  }
}
