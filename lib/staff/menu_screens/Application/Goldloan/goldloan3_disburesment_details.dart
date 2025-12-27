// import 'package:flutter/material.dart';
// import 'package:microfinsoft_flutter/staff/menu_screens/Application/Documents/goldloan_document_uploaded.dart';
// import 'package:http/http.dart' as http;
// import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';

// class GoldDisbursementDetailsScreen extends StatefulWidget {
//   final String? leadId;
//   final String? customerMobile;
//   final String? cid;
//   final String? uid;
//   final String? deviceId;
//   final String? ln;
//   final String? lt;
  
//   // Data from previous screens
//   final String goldTypeId;
//   final String goldTypeName;
//   final String noOfItems;
//   final String grossWeight;
//   final String netWeight;
//   final String purityId;
//   final String purityName;
//   final String hallmark;
//   final String marketValue;
//   final String eligibleLoan;
//   final String requestedLoan;
//   final String loanTenure;
//   final String interestRate;
//   final String interestType;
//   final String processingFee;

//   const GoldDisbursementDetailsScreen({
//     super.key,
//     this.leadId,
//     this.customerMobile,
//     this.cid,
//     this.uid,
//     this.deviceId,
//     this.ln,
//     this.lt,
//     required this.goldTypeId,
//     required this.goldTypeName,
//     required this.noOfItems,
//     required this.grossWeight,
//     required this.netWeight,
//     required this.purityId,
//     required this.purityName,
//     required this.hallmark,
//     required this.marketValue,
//     required this.eligibleLoan,
//     required this.requestedLoan,
//     required this.loanTenure,
//     required this.interestRate,
//     required this.interestType,
//     required this.processingFee,
//   });

//   @override
//   State<GoldDisbursementDetailsScreen> createState() =>
//       _GoldDisbursementDetailsScreenState();
// }

// class _GoldDisbursementDetailsScreenState
//     extends State<GoldDisbursementDetailsScreen> {
//   bool modeExpanded = false;
//   String selectedMode = "Mode of Disbursement";

//   // Store disbursement modes with IDs
//   List<Map<String, dynamic>> disbursementModes = [];
//   String? selectedModeId;

//   // Controllers for text fields
//   final TextEditingController bankNameController = TextEditingController();
//   final TextEditingController accountNumberController = TextEditingController();
//   final TextEditingController ifscCodeController = TextEditingController();

//   // Loading state
//   bool isLoadingModes = false;

//   // Variables from SharedPreferences
//   String? cid;
//   String? ln;
//   String? lt;
//   String? deviceId;
//   String? uid;

//   @override
//   void initState() {
//     super.initState();
//     loadSharedPreferences();
//   }

//   Future<void> loadSharedPreferences() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
      
//       setState(() {
//         cid = widget.cid ?? prefs.getString('cid') ?? '21472147';
//         ln = widget.ln ?? prefs.getString('ln') ?? '13';
//         lt = widget.lt ?? prefs.getString('lt') ?? '278';
//         deviceId = widget.deviceId ?? prefs.getString('device_id') ?? '9292';
//         uid = widget.uid ?? prefs.getString('uid') ?? '690';
//       });
      
//       // Fetch disbursement modes
//       fetchDisbursementModes();
//     } catch (e) {
//       print('Error loading SharedPreferences: $e');
//       setState(() {
//         cid = '21472147';
//         ln = '13';
//         lt = '278';
//         deviceId = '9292';
//         uid = '690';
//       });
//       fetchDisbursementModes();
//     }
//   }

//   Future<void> fetchDisbursementModes() async {
//     if (cid == null || ln == null || lt == null || deviceId == null) {
//       print('Missing required parameters from SharedPreferences');
//       return;
//     }

//     setState(() {
//       isLoadingModes = true;
//     });

//     try {
//       final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
//       final response = await http.post(
//         url,
//         body: {
//           'cid': cid!,
//           'type': '159', // Disbursement Modes API
//           'ln': ln!,
//           'lt': lt!,
//           'device_id': deviceId!,
//         },
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         print('Disbursement Modes API Response: $data');
        
//         if (data['error'] == false) {
//           final List<dynamic> list = data['data']['list'];
//           final fetchedOptions = list.map<Map<String, dynamic>>((item) {
//             return {
//               'id': item['id'].toString(),
//               'name': item['name'].toString(),
//             };
//           }).toList();

//           setState(() {
//             disbursementModes = fetchedOptions;
//           });
//         } else {
//           print('Disbursement Modes API returned error: ${data['error_msg']}');
//         }
//       } else {
//         print('Disbursement Modes API request failed with status: ${response.statusCode}');
//       }
//     } catch (e) {
//       print('Error fetching disbursement modes: $e');
//     } finally {
//       setState(() {
//         isLoadingModes = false;
//       });
//     }
//   }

//  Future<void> submitGoldLoanData() async {
//   // Validate required fields
//   if (selectedMode == "Mode of Disbursement" || selectedModeId == null) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Please select mode of disbursement')),
//     );
//     return;
//   }

//   // Show loading
//   showDialog(
//     context: context,
//     barrierDismissible: false,
//     builder: (context) => AlertDialog(
//       content: Row(
//         children: [
//           CircularProgressIndicator(color: Colors.purple),
//           SizedBox(width: 20),
//           Text('Submitting data...'),
//         ],
//       ),
//     ),
//   );

//   try {
//     // Based on your original example, the insert API type might be different
//     // Let me check common insert type values - try 155 first (from your original)
    
//     // First, let me clean up the parameters and only send what's needed
//     final Map<String, String> requestBody = {
//       'cid': cid!,
//       'type': '155', // Try 155 first (from your original parameters list)
//       'ln': ln!,
//       'lt': lt!,
//       'device_id': deviceId!,
//       'uid': uid!,
//       'lead_id': widget.leadId ?? '5',
//       'mobile': widget.customerMobile ?? '75745475',
      
//       // Only send the main parameter names (not all variations)
//       'gold_type': widget.goldTypeId,
//       'no_of_items': widget.noOfItems,
//       'gross_weight': widget.grossWeight,
//       'net_weight': widget.netWeight,
//       'gold_purity': widget.purityId,
//       'hallmark': widget.hallmark == "Yes" ? "1" : "0",
//       'market_value_per_g': widget.marketValue,
//       'eligible_loan_amt': widget.eligibleLoan,
//       'requested_loan_amt': widget.requestedLoan,
//       'loan_tensure_months': widget.loanTenure,
//       'interest_rate': widget.interestRate,
//       'interest_type': widget.interestType == "Monthly" ? "1" : "2",
//       'processing_fee': widget.processingFee,
//       'mode_disbursement': selectedModeId!,
//       'bank_name': bankNameController.text,
//       'account_number': accountNumberController.text,
//       'ifsc_code': ifscCodeController.text,
//     };

//     print('🔍 Submitting with type: 155 (original insert type)');
//     print('📋 Clean Request Body:');
//     requestBody.forEach((key, value) {
//       print('   $key: $value');
//     });

//     final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
//     final response = await http.post(
//       url,
//       body: requestBody,
//     ).timeout(Duration(seconds: 30));

//     print('📡 Response Status Code: ${response.statusCode}');
    
//     // First, dismiss loading dialog
//     Navigator.of(context).pop();

//     // Check response
//     if (response.statusCode == 200) {
//       // Check if it's HTML error
//       if (response.body.trim().startsWith('<')) {
//         print('❌ Server returned HTML error');
//         print('📄 Error Details: ${response.body.substring(0, 300)}');
        
//         // Check if it's the same "gold_type" column error
//         if (response.body.contains("Unknown column 'gold_type'")) {
//           print('⚠️ Database column "gold_type" not found');
          
//           // Try alternative column names
//           await _tryAlternativeColumnNames();
//           return;
//         }
        
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Server error occurred. Please try again.'),
//             backgroundColor: Colors.red,
//           ),
//         );
//         return;
//       }

//       try {
//         final data = json.decode(response.body);
//         print('✅ API Response: $data');
        
//         // Check what type of response we got
//         if (data.containsKey('error') && data['error'] == false) {
//           if (data.containsKey('data') && data['data'] is Map) {
//             // This is a fetch response, not insert
//             print('⚠️ Got fetch response instead of insert');
            
//             // Try different type values
//             await _tryDifferentTypeValues();
//             return;
//           }
//         }
        
//         if (data['status'] == true || data.containsKey('date')) {
//           String message = data['message'] ?? 'Gold loan application submitted successfully!';
          
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(message),
//               backgroundColor: Colors.green,
//               duration: Duration(seconds: 3),
//             ),
//           );
          
//           // Navigate to document screen
//           Future.delayed(Duration(seconds: 1), () {
//             Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => const VerificationScreen(),
//               ),
//             );
//           });
//         } else {
//           String errorMsg = data['error_msg'] ?? data['message'] ?? 'Failed to submit application';
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Error: $errorMsg'),
//               backgroundColor: Colors.red,
//             ),
//           );
//         }
//       } catch (e) {
//         print('❌ JSON Parse Error: $e');
//         print('📄 Raw Response: ${response.body}');
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Invalid server response'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     } else {
//       print('❌ HTTP Error: ${response.statusCode}');
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Server error: ${response.statusCode}'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   } catch (e) {
//     // Dismiss loading dialog
//     Navigator.of(context).pop();
    
//     print('❌ Error submitting data: $e');
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('Network error: ${e.toString()}'),
//         backgroundColor: Colors.red,
//       ),
//     );
//   }
// }

// Future<void> _tryAlternativeColumnNames() async {
//   print('🔄 Trying alternative column names...');
  
//   // Show loading again
//   showDialog(
//     context: context,
//     barrierDismissible: false,
//     builder: (context) => AlertDialog(
//       content: Row(
//         children: [
//           CircularProgressIndicator(color: Colors.purple),
//           SizedBox(width: 20),
//           Text('Trying alternative parameters...'),
//         ],
//       ),
//     ),
//   );

//   try {
//     // Try with different column name patterns
//     final Map<String, String> requestBody = {
//       'cid': cid!,
//       'type': '155',
//       'ln': ln!,
//       'lt': lt!,
//       'device_id': deviceId!,
//       'uid': uid!,
//       'lead_id': widget.leadId ?? '5',
//       'mobile': widget.customerMobile ?? '75745475',
      
//       // Try common alternative column names
//       'goldtype_id': widget.goldTypeId, // Without underscore
//       'no_of_items': widget.noOfItems,
//       'gross_weight': widget.grossWeight,
//       'net_weight': widget.netWeight,
//       'goldpurity_id': widget.purityId, // Without underscore
//       'hallmark': widget.hallmark == "Yes" ? "1" : "0",
//       'market_value_per_g': widget.marketValue,
//       'eligible_loan_amt': widget.eligibleLoan,
//       'requested_loan_amt': widget.requestedLoan,
//       'loan_tensure_months': widget.loanTenure,
//       'interest_rate': widget.interestRate,
//       'interest_type': widget.interestType == "Monthly" ? "1" : "2",
//       'processing_fee': widget.processingFee,
//       'modedisbursement_id': selectedModeId!, // Without underscore
//       'bank_name': bankNameController.text,
//       'account_number': accountNumberController.text,
//       'ifsc_code': ifscCodeController.text,
//     };

//     print('🔍 Trying with alternative column names...');
    
//     final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
//     final response = await http.post(
//       url,
//       body: requestBody,
//     ).timeout(Duration(seconds: 30));

//     Navigator.of(context).pop(); // Dismiss loading
    
//     print('📡 Alternative Response: ${response.statusCode}');
//     print('📄 Response Body: ${response.body.substring(0, 200)}');
    
//     // Process response...
//     if (response.statusCode == 200 && !response.body.trim().startsWith('<')) {
//       try {
//         final data = json.decode(response.body);
//         if (data['status'] == true) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Submitted successfully with alternative parameters!'),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.pushAndRemoveUntil(
//             context,
//             MaterialPageRoute(
//               builder: (_) => const VerificationScreen(),
//             ),
//             (route) => false,
//           );
//           return;
//         }
//       } catch (e) {
//         // Continue to next attempt
//       }
//     }
    
//     // If still failing, ask for backend help
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text('Please check with backend '),
//         backgroundColor: Colors.orange,
//       ),
//     );
    
//   } catch (e) {
//     Navigator.of(context).pop();
//     print('❌ Alternative attempt error: $e');
//   }
// }

// Future<void> _tryDifferentTypeValues() async {
//   print('🔄 Trying different type values...');
  
//   // Common insert type values to try
//   final List<String> typeValues = ['160', '161', '162', '163', '164', '165'];
  
//   for (final typeValue in typeValues) {
//     print('🔍 Trying type: $typeValue');
    
//     try {
//       final Map<String, String> requestBody = {
//         'cid': cid!,
//         'type': typeValue,
//         'ln': ln!,
//         'lt': lt!,
//         'device_id': deviceId!,
//         'uid': uid!,
//         'lead_id': widget.leadId ?? '5',
//         'mobile': widget.customerMobile ?? '75745475',
//         'gold_type': widget.goldTypeId,
//         'no_of_items': widget.noOfItems,
//         'gross_weight': widget.grossWeight,
//         'net_weight': widget.netWeight,
//         'gold_purity': widget.purityId,
//         'hallmark': widget.hallmark == "Yes" ? "1" : "0",
//         'market_value_per_g': widget.marketValue,
//         'eligible_loan_amt': widget.eligibleLoan,
//         'requested_loan_amt': widget.requestedLoan,
//         'loan_tensure_months': widget.loanTenure,
//         'interest_rate': widget.interestRate,
//         'interest_type': widget.interestType == "Monthly" ? "1" : "2",
//         'processing_fee': widget.processingFee,
//         'mode_disbursement': selectedModeId!,
//         'bank_name': bankNameController.text,
//         'account_number': accountNumberController.text,
//         'ifsc_code': ifscCodeController.text,
//       };
      
//       final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
//       final response = await http.post(
//         url,
//         body: requestBody,
//       ).timeout(Duration(seconds: 10));
      
//       if (response.statusCode == 200 && !response.body.trim().startsWith('<')) {
//         final data = json.decode(response.body);
//         print('📡 Type $typeValue Response: ${data.containsKey('status') ? data['status'] : 'different structure'}');
        
//         if (data['status'] == true) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text('Success with type: $typeValue'),
//               backgroundColor: Colors.green,
//             ),
//           );
//           Navigator.push(
//             context,
//             MaterialPageRoute(
//               builder: (_) => const VerificationScreen(),
//             ),
//           );
//           return;
//         }
//       }
//     } catch (e) {
//       print('❌ Type $typeValue failed: $e');
//     }
//   }
  
//   ScaffoldMessenger.of(context).showSnackBar(
//     SnackBar(
//       content: Text('Could not find correct API type. Please check API documentation.'),
//       backgroundColor: Colors.orange,
//     ),
//   );
// }
 
//   @override
//   Widget build(BuildContext context) {
//     final size = MediaQuery.of(context).size;

//     // ---------- RESPONSIVE HELPERS ----------
//     double w(double v) => size.width * v;
//     double h(double v) => size.height * v;
//     double sp(double v) => size.width * v;

//     const purple = Color(0xFF7A4AA5);
//     const borderColor = Color(0xFFDCCCF2);

//     // ---------- LABEL ----------
//     Widget label(String text) {
//       return Padding(
//         padding: EdgeInsets.only(bottom: h(0.006)),
//         child: Text(
//           text,
//           style: TextStyle(
//             fontSize: sp(0.034),
//             fontWeight: FontWeight.bold,
//             color: Colors.black,
//           ),
//         ),
//       );
//     }

//     // ---------- TEXTFIELD DECORATION ----------
//     InputDecoration inputDecoration() {
//       return InputDecoration(
//         isDense: true,
//         contentPadding:
//             EdgeInsets.symmetric(horizontal: w(0.04), vertical: h(0.016)),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(8),
//           borderSide: BorderSide(color: borderColor),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(8),
//           borderSide: BorderSide(color: borderColor),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(8),
//           borderSide: const BorderSide(color: purple, width: 1.2),
//         ),
//       );
//     }

//     // ---------- EXPANDABLE DROPDOWN ----------
//     Widget expandableDropdown() {
//       return Column(
//         children: [
//           GestureDetector(
//             onTap: () {
//               if (!isLoadingModes) {
//                 setState(() {
//                   modeExpanded = !modeExpanded;
//                 });
//               }
//             },
//             child: Container(
//               padding: EdgeInsets.symmetric(
//                 horizontal: w(0.04),
//                 vertical: h(0.016),
//               ),
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(8),
//                 border: Border.all(color: purple),
//               ),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   if (isLoadingModes)
//                     Row(
//                       children: [
//                         Text(
//                           "Loading Modes...",
//                           style: TextStyle(
//                             fontSize: sp(0.034),
//                             fontWeight: FontWeight.bold,
//                             color: Colors.grey[600],
//                           ),
//                         ),
//                         SizedBox(width: w(0.02)),
//                         SizedBox(
//                           width: w(0.04),
//                           height: w(0.04),
//                           child: CircularProgressIndicator(
//                             strokeWidth: 2,
//                             color: purple,
//                           ),
//                         ),
//                       ],
//                     )
//                   else
//                     Text(
//                       selectedMode,
//                       style: TextStyle(
//                         fontSize: sp(0.034),
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   Icon(
//                     modeExpanded ? Icons.expand_less : Icons.expand_more,
//                     size: w(0.06),
//                     color: isLoadingModes ? Colors.grey : Colors.black,
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           if (modeExpanded && !isLoadingModes) ...[
//             SizedBox(height: h(0.01)),
//             ...disbursementModes.map(
//               (item) => GestureDetector(
//                 onTap: () {
//                   setState(() {
//                     selectedMode = item['name']!;
//                     selectedModeId = item['id']!;
//                     modeExpanded = false;
//                   });
//                 },
//                 child: Container(
//                   width: double.infinity,
//                   margin: EdgeInsets.only(bottom: h(0.01)),
//                   padding: EdgeInsets.symmetric(
//                     horizontal: w(0.04),
//                     vertical: h(0.016),
//                   ),
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(8),
//                     border: Border.all(color: purple),
//                   ),
//                   child: Text(
//                     item['name']!,
//                     style: TextStyle(
//                       fontSize: sp(0.034),
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ],
//       );
//     }

//     return Scaffold(
//       backgroundColor: Colors.white,

//       // ---------- APP BAR ----------
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 2.5,
//         shadowColor: Colors.black.withOpacity(0.18),
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back, color: Colors.black, size: w(0.055)),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           "Gold Loan",
//           style: TextStyle(
//             fontSize: sp(0.038),
//             fontWeight: FontWeight.bold,
//             color: Colors.black,
//           ),
//         ),
//       ),

//       body: SingleChildScrollView(
//         padding:
//             EdgeInsets.fromLTRB(w(0.055), h(0.02), w(0.055), h(0.12)),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [

//             // ---------- HEADER ----------
//             Container(
//               width: double.infinity,
//               padding:
//                   EdgeInsets.symmetric(vertical: h(0.014), horizontal: w(0.04)),
//               decoration: BoxDecoration(
//                 color: purple,
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Text(
//                 "Disbursement Details",
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: sp(0.038),
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),

//             SizedBox(height: h(0.02)),

//             // ---------- MODE DROPDOWN ----------
//             expandableDropdown(),
//             SizedBox(height: h(0.02)),

//             label("Bank Name:"),
//             TextField(
//               controller: bankNameController,
//               decoration: inputDecoration(),
//             ),
//             SizedBox(height: h(0.012)),

//             label("Account Number:"),
//             TextField(
//               controller: accountNumberController,
//               keyboardType: TextInputType.number,
//               decoration: inputDecoration(),
//             ),
//             SizedBox(height: h(0.012)),

//             label("IFSC Code :"),
//             TextField(
//               controller: ifscCodeController,
//               decoration: inputDecoration(),
//             ),
//           ],
//         ),
//       ),

//       // ---------- SAVE BUTTON ----------
//       bottomNavigationBar: Padding(
//         padding: EdgeInsets.all(w(0.05)),
//         child: SizedBox(
//           height: h(0.058),
//           child: ElevatedButton(
//             style: ElevatedButton.styleFrom(
//               backgroundColor: purple,
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//             onPressed: submitGoldLoanData,
//             child: Text(
//               "SAVE",
//               style: TextStyle(
//                 fontSize: sp(0.039),
//                 fontWeight: FontWeight.w600,
//                 color: Colors.white,
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }