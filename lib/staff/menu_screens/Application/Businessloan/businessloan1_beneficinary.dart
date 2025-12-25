import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan2_details.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BeneficiaryDetailsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? ln;
  final String? lt;
  final String? deviceId;
  
  const BeneficiaryDetailsScreen({
    super.key,
    this.leadId,
    this.customerMobile,
    this.customerName,
    this.customerId,
    this.cid,
    this.uid,
    this.ln,
    this.lt,
    this.deviceId,
  });

  @override
  State<BeneficiaryDetailsScreen> createState() =>
      _BeneficiaryDetailsScreenState();
}

class _BeneficiaryDetailsScreenState extends State<BeneficiaryDetailsScreen> {
  // Controllers for text fields
  final TextEditingController nameController = TextEditingController();
  final TextEditingController msmeController = TextEditingController();
  final TextEditingController contactController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController businessNameController = TextEditingController();
  final TextEditingController businessAddressController = TextEditingController();
  final TextEditingController yearInBusinessController = TextEditingController();
  
  // Collateral dropdown
  String selectedCollateral = "Select Collateral Type";
  String? selectedCollateralId;
  
  // Variables for dropdown API
  List<Map<String, dynamic>> _collateralOptions = [];
  bool _isLoadingCollateral = false;
  
  // Variables from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
        cid = widget.cid ?? prefs.getString('cid') ?? '21472147';
        ln = widget.ln ?? prefs.getString('ln') ?? '13';
        lt = widget.lt ?? prefs.getString('lt') ?? '278';
        deviceId = widget.deviceId ?? prefs.getString('device_id') ?? '9292';
        uid = widget.uid ?? prefs.getString('uid') ?? '122';
      });

      // Fetch collateral options
      await _fetchCollateralOptions();
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '122';
      });
      await _fetchCollateralOptions();
    }
  }

  Future<void> _fetchCollateralOptions() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      return;
    }

    setState(() {
      _isLoadingCollateral = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '162',
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['error'] == false && 
            data['data'] != null && 
            data['data']['list'] != null) {
          final List<dynamic> listData = data['data']['list'];
          setState(() {
            _collateralOptions = listData.map<Map<String, dynamic>>((item) {
              return {
                'id': item['id']?.toString() ?? '',
                'name': item['name']?.toString() ?? '',
                'value': item['value']?.toString() ?? '',
              };
            }).toList();
          });
        } else {
          _setDefaultCollateralOptions();
        }
      } else {
        _setDefaultCollateralOptions();
      }
    } catch (e) {
      print('Error fetching collateral options: $e');
      _setDefaultCollateralOptions();
    } finally {
      setState(() {
        _isLoadingCollateral = false;
      });
    }
  }

  void _setDefaultCollateralOptions() {
    setState(() {
      _collateralOptions = [
        {'id': '554', 'name': 'Property', 'value': '1'},
        {'id': '555', 'name': 'Gold', 'value': '2'},
        {'id': '556', 'name': 'Vehicle', 'value': '3'},
        {'id': '557', 'name': 'None', 'value': '4'},
      ];
    });
  }

  void navigateToNextScreen() {
    // Validate required fields
    if (nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter name')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessLoanDetailsScreen(
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          customerName: widget.customerName,
          customerId: widget.customerId,
          cid: cid,
          uid: uid,
          deviceId: deviceId,
          ln: ln,
          lt: lt,
          // Pass beneficiary data
          name: nameController.text,
          msmeNumber: msmeController.text,
          contact: contactController.text,
          email: emailController.text,
          businessName: businessNameController.text,
          businessAddress: businessAddressController.text,
          typeOfCollateralId: selectedCollateralId ?? '',
          typeOfCollateralName: selectedCollateral == "Select Collateral Type" ? '' : selectedCollateral,
          yearInBusiness: yearInBusinessController.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

    // Responsive helpers
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFDCCCF2);

    // ---------- LABEL ----------
    Widget label(String text) {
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
    InputDecoration inputDecoration() {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.016),
        ),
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
          borderSide: const BorderSide(color: purple, width: 1.2),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // ---------- APP BAR ----------
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.black, size: w(0.055)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Business Loan",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          w(0.055),
          h(0.02),
          w(0.055),
          h(0.12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ---------- HEADER ----------
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: h(0.014),
                horizontal: w(0.04),
              ),
              decoration: BoxDecoration(
                color: purple,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Beneficiary Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            label("Name:"),
            TextField(
              controller: nameController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Udyam / MSME Number:"),
            TextField(
              controller: msmeController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Contact :"),
            TextField(
              controller: contactController,
              keyboardType: TextInputType.phone,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Email:"),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Business Name:"),
            TextField(
              controller: businessNameController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Business Address:"),
            TextField(
              controller: businessAddressController,
              maxLines: 2,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.014)),

            // ---------- DROPDOWN ----------
            label("Type of Collateral"),
            SizedBox(height: h(0.006)),
            _isLoadingCollateral
                ? Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: w(0.04),
                      vertical: h(0.016),
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Loading options...",
                          style: TextStyle(
                            fontSize: sp(0.034),
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(
                          width: w(0.04),
                          height: w(0.04),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: purple,
                          ),
                        ),
                      ],
                    ),
                  )
                : ExpandableDropdown(
                    hint: "Select Collateral Type",
                    options: _collateralOptions,
                    borderColor: borderColor,
                    purple: purple,
                    selectedValue: selectedCollateral,
                    onChanged: (id, name) {
                      setState(() {
                        selectedCollateral = name;
                        selectedCollateralId = id;
                      });
                    },
                  ),
            SizedBox(height: h(0.014)),

            label("Year in business:"),
            TextField(
              controller: yearInBusinessController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
          ],
        ),
      ),

      // ---------- SAVE BUTTON ----------
      bottomNavigationBar: Padding(
        padding: EdgeInsets.all(w(0.05)),
        child: SizedBox(
          height: h(0.058),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: navigateToNextScreen,
            child: Text(
              "SAVE & NEXT",
              style: TextStyle(
                fontSize: sp(0.039),
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////
/// UPDATED EXPANDABLE DROPDOWN (WITH ID SUPPORT)
//////////////////////////////////////////////////////////

class ExpandableDropdown extends StatefulWidget {
  final String hint;
  final List<Map<String, dynamic>> options;
  final Color borderColor;
  final Color purple;
  final String selectedValue;
  final Function(String id, String name) onChanged;

  const ExpandableDropdown({
    super.key,
    required this.hint,
    required this.options,
    required this.borderColor,
    required this.purple,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  State<ExpandableDropdown> createState() => _ExpandableDropdownState();
}

class _ExpandableDropdownState extends State<ExpandableDropdown> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    return Column(
      children: [
        GestureDetector(
          onTap: () => setState(() => expanded = !expanded),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: w(0.04),
              vertical: h(0.016),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: expanded ? widget.purple : widget.borderColor,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.selectedValue == widget.hint ? widget.hint : widget.selectedValue,
                    style: TextStyle(
                      fontSize: sp(0.034),
                      fontWeight: FontWeight.bold,
                      color: widget.selectedValue == widget.hint ? Colors.grey.shade600 : Colors.black,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.black,
                  size: w(0.06),
                ),
              ],
            ),
          ),
        ),

        if (expanded) ...[
          SizedBox(height: h(0.01)),
          ...widget.options.map(
            (option) => GestureDetector(
              onTap: () {
                widget.onChanged(option['id']!, option['name']!);
                setState(() => expanded = false);
              },
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.only(bottom: h(0.01)),
                padding: EdgeInsets.symmetric(
                  horizontal: w(0.04),
                  vertical: h(0.016),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: widget.purple),
                ),
                child: Text(
                  option['name']!,
                  style: TextStyle(
                    fontSize: sp(0.034),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}