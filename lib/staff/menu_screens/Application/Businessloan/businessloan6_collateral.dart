import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan7_remarks.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class BusinessCollateralGuaranteeScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  final String? cid;
  final String? uid;
  final String? deviceId;
  final String? ln;
  final String? lt;
  
  // Data from all previous screens
  final String name;
  final String msmeNumber;
  final String contact;
  final String email;
  final String businessName;
  final String businessAddress;
  final String typeOfCollateralId;
  final String typeOfCollateralName;
  final String yearInBusiness;
  final String loanAmount;
  final String dateOfDisbursement;
  final String repaymentMode;
  final String loanAccountNumber;
  final String sanctionedAmount;
  final String interestRate;
  final String emiAmount;
  final String loanTenure;
  final String purposeOfLoan;
  final String documentsAttached;
  final String loanUtilizedPercentage;
  final String salesChange;
  final String monthlyIncome;
  final String monthlyOperatingExpenses;
  final String netMonthlyProfit;
  final String numberOfEmployees;
  final String turnover;
  final String currentEmiDate;
  final String emiIssue;
  final String emiIssueDetails;
  final String emiRegular;

  const BusinessCollateralGuaranteeScreen({
    super.key,
    this.leadId,
    this.customerMobile,
    this.customerName,
    this.customerId,
    this.cid,
    this.uid,
    this.deviceId,
    this.ln,
    this.lt,
    required this.name,
    required this.msmeNumber,
    required this.contact,
    required this.email,
    required this.businessName,
    required this.businessAddress,
    required this.typeOfCollateralId,
    required this.typeOfCollateralName,
    required this.yearInBusiness,
    required this.loanAmount,
    required this.dateOfDisbursement,
    required this.repaymentMode,
    required this.loanAccountNumber,
    required this.sanctionedAmount,
    required this.interestRate,
    required this.emiAmount,
    required this.loanTenure,
    required this.purposeOfLoan,
    required this.documentsAttached,
    required this.loanUtilizedPercentage,
    required this.salesChange,
    required this.monthlyIncome,
    required this.monthlyOperatingExpenses,
    required this.netMonthlyProfit,
    required this.numberOfEmployees,
    required this.turnover,
    required this.currentEmiDate,
    required this.emiIssue,
    required this.emiIssueDetails,
    required this.emiRegular,
  });

  @override
  State<BusinessCollateralGuaranteeScreen> createState() =>
      _BusinessCollateralGuaranteeScreenState();
}

class _BusinessCollateralGuaranteeScreenState
    extends State<BusinessCollateralGuaranteeScreen> {
  String collateralChange = "No";
  String insuranceValid = "Yes";
  
  // Controllers for text fields
  final TextEditingController collateralValueController = TextEditingController();
  final TextEditingController guarantorNameController = TextEditingController();
  
  // Collateral dropdown
  bool collateralExpanded = false;
  String selectedCollateral = "Type of Business Collateral";
  String? selectedCollateralId;

  // Updated to store API data
  List<Map<String, dynamic>> _collateralTypes = [];
  bool _isLoadingCollateral = false;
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
          'type': '163',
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
            _collateralTypes = listData.map<Map<String, dynamic>>((item) {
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
      print('Error fetching business collateral options: $e');
      _setDefaultCollateralOptions();
    } finally {
      setState(() {
        _isLoadingCollateral = false;
      });
    }
  }

  void _setDefaultCollateralOptions() {
    setState(() {
      _collateralTypes = [
        {'id': '568', 'name': 'Property', 'value': '1'},
        {'id': '569', 'name': 'Machinery', 'value': '2'},
        {'id': '570', 'name': 'Guarantee', 'value': '3'},
      ];
    });
  }

  void navigateToNextScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessAdditionalRemarksScreen(
          // Pass all data
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          customerName: widget.customerName,
          customerId: widget.customerId,
          cid: cid,
          uid: uid,
          deviceId: deviceId,
          ln: ln,
          lt: lt,
          // Pass all previous data
          name: widget.name,
          msmeNumber: widget.msmeNumber,
          contact: widget.contact,
          email: widget.email,
          businessName: widget.businessName,
          businessAddress: widget.businessAddress,
          typeOfCollateralId: widget.typeOfCollateralId,
          typeOfCollateralName: widget.typeOfCollateralName,
          yearInBusiness: widget.yearInBusiness,
          loanAmount: widget.loanAmount,
          dateOfDisbursement: widget.dateOfDisbursement,
          repaymentMode: widget.repaymentMode,
          loanAccountNumber: widget.loanAccountNumber,
          sanctionedAmount: widget.sanctionedAmount,
          interestRate: widget.interestRate,
          emiAmount: widget.emiAmount,
          loanTenure: widget.loanTenure,
          purposeOfLoan: widget.purposeOfLoan,
          documentsAttached: widget.documentsAttached,
          loanUtilizedPercentage: widget.loanUtilizedPercentage,
          salesChange: widget.salesChange,
          monthlyIncome: widget.monthlyIncome,
          monthlyOperatingExpenses: widget.monthlyOperatingExpenses,
          netMonthlyProfit: widget.netMonthlyProfit,
          numberOfEmployees: widget.numberOfEmployees,
          turnover: widget.turnover,
          currentEmiDate: widget.currentEmiDate,
          emiIssue: widget.emiIssue,
          emiIssueDetails: widget.emiIssueDetails,
          emiRegular: widget.emiRegular,
          // Pass collateral data
          collateralValue: collateralValueController.text,
          collateralChange: collateralChange,
          businessCollateralId: selectedCollateralId ?? '',
          businessCollateralName: selectedCollateral == "Type of Business Collateral" ? '' : selectedCollateral,
          guarantorName: guarantorNameController.text,
          insuranceValid: insuranceValid,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // ---------- RESPONSIVE HELPERS ----------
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

    // ---------- INPUT DECORATION ----------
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

    // ---------- EXPANDABLE DROPDOWN ----------
    Widget collateralDropdown() {
      // If still loading, show loading state
      if (_isLoadingCollateral) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: w(0.04),
            vertical: h(0.016),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: purple),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Loading options...",
                style: TextStyle(
                  fontSize: sp(0.034),
                  fontWeight: FontWeight.bold,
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
        );
      }

      return Column(
        children: [
          GestureDetector(
            onTap: () {
              if (_collateralTypes.isNotEmpty) {
                setState(() {
                  collateralExpanded = !collateralExpanded;
                });
              }
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: w(0.04),
                vertical: h(0.016),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: purple),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedCollateral,
                      style: TextStyle(
                        fontSize: sp(0.034),
                        fontWeight: FontWeight.bold,
                        color: selectedCollateral == "Type of Business Collateral" 
                            ? Colors.grey.shade600 
                            : Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    collateralExpanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                    size: w(0.06),
                    color: _collateralTypes.isNotEmpty ? Colors.black : Colors.grey,
                  ),
                ],
              ),
            ),
          ),

          if (collateralExpanded && _collateralTypes.isNotEmpty) ...[
            SizedBox(height: h(0.01)),
            ..._collateralTypes.map(
              (item) => GestureDetector(
                onTap: () {
                  setState(() {
                    selectedCollateral = item['name'] ?? '';
                    selectedCollateralId = item['id'] ?? '';
                    collateralExpanded = false;
                  });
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
                    border: Border.all(color: purple),
                  ),
                  child: Text(
                    item['name'] ?? '',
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
                "Collateral / Guarantee",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            // ---------- VALUE ----------
            label("Current Value of the collateral Provided:(₹)"),
            TextField(
              controller: collateralValueController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- COLLATERAL CHANGE ----------
            label("Any changes related to the collateral?"),
            Wrap(
              spacing: w(0.1),
              children: [
                _radioItem("Yes", collateralChange, (v) {
                  setState(() => collateralChange = v);
                }),
                _radioItem("No", collateralChange, (v) {
                  setState(() => collateralChange = v);
                }),
              ],
            ),

            SizedBox(height: h(0.02)),

            // ---------- DROPDOWN ----------
            collateralDropdown(),

            SizedBox(height: h(0.02)),

            // ---------- GUARANTOR ----------
            label("Guarantor Name :"),
            TextField(
              controller: guarantorNameController,
              decoration: inputDecoration(),
            ),

            SizedBox(height: h(0.02)),

            // ---------- INSURANCE ----------
            label("Insurance Coverage Valid?"),
            Wrap(
              spacing: w(0.1),
              children: [
                _radioItem("Yes", insuranceValid, (v) {
                  setState(() => insuranceValid = v);
                }),
                _radioItem("No", insuranceValid, (v) {
                  setState(() => insuranceValid = v);
                }),
              ],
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

  // ---------- RADIO ITEM ----------
  Widget _radioItem(
    String value,
    String group,
    Function(String) onChanged,
  ) {
    const purple = Color(0xFF7A4AA5);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: group,
          activeColor: purple,
          onChanged: (v) => onChanged(v!),
        ),
        Text(value),
      ],
    );
  }
}