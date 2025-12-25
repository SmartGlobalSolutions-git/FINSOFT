import 'dart:async';

import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/models/Service/autocomplete_service.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Businessloan/businessloan1_beneficinary.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/businessloan8_requireddocument.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/goldloan_document_uploaded.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/Cowloan_requirement_document.dart';

class DocumentVerification extends StatefulWidget {
  const DocumentVerification({super.key});

  @override
  State<DocumentVerification> createState() => _DocumentVerificationState();
}

class _DocumentVerificationState extends State<DocumentVerification> {
  String selectedCategory = "Select";
  bool isExpanded = false;
  final TextEditingController nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  
  List<CustomerSuggestion> customerSuggestions = [];
  bool isLoadingSuggestions = false;
  bool showSuggestions = false;
  Timer? _debounceTimer;

  // Store selected customer data
  CustomerSuggestion? _selectedCustomer;

  final List<String> categories = [
    "Dairy Cow Loan",
    "Gold Loan",
    "Business Loan",
  ];

  @override
  void initState() {
    super.initState();
    nameFocusNode.addListener(() {
      if (!nameFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              showSuggestions = false;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    nameFocusNode.dispose();
    nameController.dispose();
    super.dispose();
  }

  Future<void> fetchSuggestions(String query) async {
    if (query.isEmpty || query.length < 2) {
      if (mounted) {
        setState(() {
          customerSuggestions = [];
          showSuggestions = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        isLoadingSuggestions = true;
      });
    }

    try {
      final suggestions = await AutocompleteService.fetchCustomerSuggestions(query);
      
      if (mounted) {
        setState(() {
          customerSuggestions = suggestions;
          isLoadingSuggestions = false;
          showSuggestions = suggestions.isNotEmpty;
        });
      }
    } catch (e) {
      print('Error in fetchSuggestions: $e');
      if (mounted) {
        setState(() {
          isLoadingSuggestions = false;
          showSuggestions = false;
        });
      }
    }
  }

  void onSuggestionSelected(CustomerSuggestion suggestion) {
    if (mounted) {
      setState(() {
        nameController.text = suggestion.displayText;
        _selectedCustomer = suggestion;
        showSuggestions = false;
      });
    }
    
    FocusScope.of(context).unfocus();
    _storeCustomerData(suggestion);
  }

  Future<void> _storeCustomerData(CustomerSuggestion suggestion) async {
    print('Selected Customer: ${suggestion.customerName}');
    print('Customer ID: ${suggestion.customerId}');
    print('Mobile: ${suggestion.mobile}');
  }

  void _onSearchChanged(String value) {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer?.cancel();
    }
    
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      fetchSuggestions(value);
    });
  }

  // Check if we have a selected customer before navigating
  bool _validateAndNavigate(String category) {
    if (_selectedCustomer == null || _selectedCustomer!.customerId.isEmpty) {
      _showErrorSnackbar('Please select a customer first');
      return false;
    }
    return true;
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const lightPurpleBorder = Color(0xFFD7BDF0);
    const borderColor = Color(0xFFE3D6F5);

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

    InputDecoration fieldDecoration({Widget? suffixIcon, String? hint}) {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.017),
        ),
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: sp(0.032),
          color: Colors.grey[600],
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
          borderSide: const BorderSide(color: purple, width: 1.3),
        ),
        suffixIcon: suffixIcon,
      );
    }

    return GestureDetector(
      onTap: () {
        if (showSuggestions) {
          setState(() {
            showSuggestions = false;
          });
        }
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Colors.white,

        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 2.5,
          shadowColor: Colors.black.withOpacity(0.18),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.black, size: w(0.055)),
                       onPressed: () {
  // Pop until we reach the first screen (usually home)
  Navigator.popUntil(context, (route) => route.isFirst);
},
          ),
          title: Text(
            "Document Verification",
            style: TextStyle(
              fontSize: sp(0.038),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),

        body: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: w(0.06),
            vertical: h(0.02),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name Field with Autocomplete
              fieldLabel("Name*"),
              Container(
                child: Column(
                  children: [
                    TextField(
                      controller: nameController,
                      focusNode: nameFocusNode,
                      decoration: fieldDecoration(
                        hint: "Enter lead name",
                        suffixIcon: isLoadingSuggestions
                            ? Padding(
                                padding: EdgeInsets.all(w(0.03)),
                                child: SizedBox(
                                  width: w(0.04),
                                  height: w(0.04),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: purple,
                                  ),
                                ),
                              )
                            : _selectedCustomer != null
                                ? IconButton(
                                    icon: Icon(Icons.check_circle, color: Colors.green),
                                    onPressed: () {},
                                  )
                                : null,
                      ),
                      textInputAction: TextInputAction.next,
                      onChanged: _onSearchChanged,
                      onTap: () {
                        if (customerSuggestions.isNotEmpty) {
                          setState(() {
                            showSuggestions = true;
                          });
                        }
                      },
                    ),
                    
                    // Selected customer info
                    if (_selectedCustomer != null)
                      Container(
                        margin: EdgeInsets.only(top: h(0.01)),
                        padding: EdgeInsets.all(w(0.03)),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: w(0.04)),
                            SizedBox(width: w(0.02)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedCustomer!.customerName,
                                    style: TextStyle(
                                      fontSize: sp(0.032),
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                  Text(
                                    'ID: ${_selectedCustomer!.customerId}',
                                    style: TextStyle(
                                      fontSize: sp(0.028),
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    // Scrollable Suggestions Dropdown
                    if (showSuggestions && customerSuggestions.isNotEmpty)
                      Container(
                        margin: EdgeInsets.only(top: h(0.005)),
                        constraints: BoxConstraints(
                          maxHeight: h(0.2), // Maximum height for scrollable area
                          minHeight: h(0.02), // Minimum height
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 12,
                              spreadRadius: 3,
                            ),
                          ],
                          border: Border.all(color: lightPurpleBorder, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            // Scrollable Suggestions List
                            Expanded(
                              child: Scrollbar(
                                thumbVisibility: true,
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  itemCount: customerSuggestions.length,
                                  itemBuilder: (context, index) {
                                    final suggestion = customerSuggestions[index];
                                    return GestureDetector(
                                      onTap: () => onSuggestionSelected(suggestion),
                                      behavior: HitTestBehavior.translucent,
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: w(0.04),
                                          vertical: h(0.018),
                                        ),
                                        decoration: BoxDecoration(
                                          color: index % 2 == 0 
                                              ? Colors.white 
                                              : Colors.grey[50],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        suggestion.customerName,
                                                        style: TextStyle(
                                                          fontSize: sp(0.034),
                                                          fontWeight: FontWeight.w600,
                                                          color: Colors.black87,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      if (suggestion.mobile.isNotEmpty)
                                                        Padding(
                                                          padding: EdgeInsets.only(top: h(0.003)),
                                                          child: Text(
                                                            '📱 ${suggestion.mobile}',
                                                            style: TextStyle(
                                                              fontSize: sp(0.028),
                                                              color: Colors.grey[700],
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: w(0.025),
                                                    vertical: h(0.005),
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: purple.withOpacity(0.15),
                                                    borderRadius: BorderRadius.circular(6),
                                                    border: Border.all(
                                                      color: purple.withOpacity(0.3),
                                                      width: 0.5,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    'ID: ${suggestion.customerId}',
                                                    style: TextStyle(
                                                      fontSize: sp(0.026),
                                                      fontWeight: FontWeight.w600,
                                                      color: purple,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  separatorBuilder: (context, index) => Divider(
                                    height: 1,
                                    thickness: 0.5,
                                    color: lightPurpleBorder.withOpacity(0.5),
                                    indent: w(0.04),
                                    endIndent: w(0.04),
                                  ),
                                ),
                              ),
                            ),
                            
                            // Close button
                            Container(
                              decoration: BoxDecoration(
                                color: purple.withOpacity(0.08),
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(8),
                                  bottomRight: Radius.circular(8),
                                ),
                                border: Border(
                                  top: BorderSide(
                                    color: lightPurpleBorder,
                                    width: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () {
                                        setState(() {
                                          showSuggestions = false;
                                        });
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: purple,
                                        padding: EdgeInsets.symmetric(
                                          vertical: h(0.01),
                                        ),
                                        shape: const RoundedRectangleBorder(
                                          borderRadius: BorderRadius.only(
                                            bottomLeft: Radius.circular(8),
                                            bottomRight: Radius.circular(8),
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.close,
                                            size: w(0.045),
                                            color: purple,
                                          ),
                                          SizedBox(width: w(0.02)),
                                          Text(
                                            'Close (${customerSuggestions.length} suggestions)',
                                            style: TextStyle(
                                              fontSize: sp(0.028),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              SizedBox(height: h(0.03)),

              // Category Selection
              Text(
                "Select Category:",
                style: TextStyle(
                  fontSize: sp(0.034),
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              SizedBox(height: h(0.015)),

              // Category Dropdown Button
              GestureDetector(
                onTap: () {
                  setState(() {
                    isExpanded = !isExpanded;
                  });
                },
                child: Container(
                  height: h(0.065),
                  padding: EdgeInsets.symmetric(horizontal: w(0.04)),
                  decoration: BoxDecoration(
                    color: purple,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        selectedCategory,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: sp(0.038),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(
                        isExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                        color: Colors.white,
                        size: w(0.08),
                      ),
                    ],
                  ),
                ),
              ),

              // Category Items
              if (isExpanded) ...[
                SizedBox(height: h(0.02)),
                ...categories.map(
                  (title) => GestureDetector(
                    onTap: () {
                      if (!_validateAndNavigate(title)) {
                        return;
                      }
                      
                      setState(() {
                        selectedCategory = title;
                        isExpanded = false;
                      });

                      // Navigation with leadId
                      if (title == "Dairy Cow Loan") {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RequiredDocumentsScreen(
                              leadId: _selectedCustomer!.customerId,
                              customerName: _selectedCustomer!.customerName,
                            ),
                          ),
                        );
                      } else if (title == "Gold Loan") {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GoldDocumentUploadScreen(
                              leadId: _selectedCustomer!.customerId,
                              customerName: _selectedCustomer!.customerName,
                            ),
                          ),
                        );
                      } else if (title == "Business Loan") {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => Businessloan8Requireddocument(
                              leadId: _selectedCustomer!.customerId,
                              customerName: _selectedCustomer!.customerName,
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      margin: EdgeInsets.only(bottom: h(0.018)),
                      padding: EdgeInsets.symmetric(
                        vertical: h(0.02),
                        horizontal: w(0.04),
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: lightPurpleBorder,
                          width: 1.2,
                        ),
                      ),
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: sp(0.038),
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}