// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:microfinsoft_flutter/staff/menu_screens/Verification/category_verification.dart';


// class BusinessDeclarationScreen extends StatefulWidget {
//   const BusinessDeclarationScreen({super.key});

//   @override
//   State<BusinessDeclarationScreen> createState() =>
//       _BusinessDeclarationScreenState();
// }

// class _BusinessDeclarationScreenState
//     extends State<BusinessDeclarationScreen> {
//   final ImagePicker _picker = ImagePicker();

//   // Controllers
//   final dateCtrl = TextEditingController();
//   final signatureCtrl = TextEditingController();

//   // File
//   File? signatureFile;

//   @override
//   Widget build(BuildContext context) {
//     final size = MediaQuery.of(context).size;

//     double w(double v) => size.width * v;
//     double h(double v) => size.height * v;
//     double sp(double v) => size.width * v;

//     const purple = Color(0xFF7A4AA5);
//     const borderColor = Color(0xFFDCCCF2);

//     // ---------- COMMON INPUT WITH UPLOAD + UPLOADED + PREVIEW ----------
//     Widget uploadInput({
//       required String label,
//       required String hint,
//       required TextEditingController controller,
//       File? file,
//       bool readOnly = false,
//       VoidCallback? onTap,
//       VoidCallback? onUpload,
//     }) {
//       return Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             label,
//             style: TextStyle(
//               fontSize: sp(0.034),
//               fontWeight: FontWeight.bold,
//               color: Colors.black,
//             ),
//           ),
//           SizedBox(height: h(0.008)),
//           TextField(
//             controller: controller,
//             readOnly: readOnly,
//             onTap: onTap,
//             decoration: InputDecoration(
//               hintText: hint,
//               isDense: true,
//               contentPadding: EdgeInsets.symmetric(
//                 horizontal: w(0.04),
//                 vertical: h(0.016),
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: borderColor),
//               ),
//               enabledBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide: const BorderSide(color: borderColor),
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(8),
//                 borderSide:
//                     const BorderSide(color: purple, width: 1.2),
//               ),

//               // ---------- SUFFIX AREA ----------
//               suffixIcon: onUpload == null
//                   ? null
//                   : Padding(
//                       padding: EdgeInsets.only(right: w(0.015)),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [

//                           // PREVIEW ICON (only after upload)
//                           if (file != null)
//                             IconButton(
//                               icon: const Icon(Icons.visibility),
//                               color: Colors.grey,
//                               tooltip: "Preview",
//                               onPressed: () =>
//                                   _showPreview(file),
//                             ),

//                           // UPLOAD / UPLOADED BUTTON
//                           InkWell(
//                             onTap: onUpload,
//                             child: Row(
//                               children: [
//                                 Icon(
//                                   file == null
//                                       ? Icons.cloud_upload_outlined
//                                       : Icons.verified,
//                                   size: 20,
//                                   color: file == null
//                                       ? purple
//                                       : Colors.green,
//                                 ),
//                                 SizedBox(width: w(0.008)),
//                                 Text(
//                                   file == null
//                                       ? "Upload"
//                                       : "Uploaded",
//                                   style: TextStyle(
//                                     fontSize: sp(0.03),
//                                     fontWeight: FontWeight.w600,
//                                     color: file == null
//                                         ? purple
//                                         : Colors.green,
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//             ),
//           ),
//           SizedBox(height: h(0.02)),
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
//           icon: Icon(Icons.arrow_back,
//               color: Colors.black, size: w(0.055)),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           "Business Loan",
//           style: TextStyle(
//             fontSize: sp(0.038),
//             fontWeight: FontWeight.bold,
//             color: Colors.black,
//           ),
//         ),
//       ),

//       body: SingleChildScrollView(
//         padding: EdgeInsets.fromLTRB(
//           w(0.055),
//           h(0.02),
//           w(0.055),
//           h(0.12),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [

//             // ---------- HEADER ----------
//             Container(
//               width: double.infinity,
//               padding: EdgeInsets.symmetric(
//                 vertical: h(0.014),
//                 horizontal: w(0.04),
//               ),
//               decoration: BoxDecoration(
//                 color: purple,
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Text(
//                 "Declaration",
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontSize: sp(0.038),
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),

//             SizedBox(height: h(0.02)),

//             Text(
//               "I hereby declare that the information provided above is true and correct.",
//               style: TextStyle(
//                 fontSize: sp(0.033),
//                 fontWeight: FontWeight.w500,
//                 color: Colors.black,
//               ),
//             ),

//             SizedBox(height: h(0.02)),

//             // ---------- DATE ----------
//             uploadInput(
//               label: "Date",
//               hint: "Select Date",
//               controller: dateCtrl,
//               readOnly: true,
//               onTap: _pickDate,
//             ),

//             // ---------- SIGNATURE (FEATURE ADDED) ----------
//             uploadInput(
//               label: "Signature",
//               hint: "Upload Signature",
//               controller: signatureCtrl,
//               readOnly: true,
//               file: signatureFile,
//               onUpload: _showSignaturePicker,
//             ),

//             SizedBox(height: h(0.01)),

//             Text(
//               "Please fill this form and submit it to the financial institution along with the required supporting documents.",
//               style: TextStyle(
//                 fontSize: sp(0.032),
//                 fontWeight: FontWeight.w500,
//                 color: Colors.black,
//               ),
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
//             onPressed: () {
             
//             },
//             child: Text(
//               "Save",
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

//   // ---------- DATE PICKER ----------
//   Future<void> _pickDate() async {
//     final picked = await showDatePicker(
//       context: context,
//       firstDate: DateTime(2000),
//       lastDate: DateTime.now(),
//       initialDate: DateTime.now(),
//     );

//     if (picked != null) {
//       setState(() {
//         dateCtrl.text =
//             "${picked.day}/${picked.month}/${picked.year}";
//       });
//     }
//   }

//   // ---------- SIGNATURE PICKER ----------
//   void _showSignaturePicker() {
//     showModalBottomSheet(
//       context: context,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
//       ),
//       builder: (_) => Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           ListTile(
//             leading: const Icon(Icons.camera_alt),
//             title: const Text("Camera"),
//             onTap: () async {
//               Navigator.pop(context);
//               final XFile? x =
//                   await _picker.pickImage(source: ImageSource.camera);
//               if (x != null) {
//                 setState(() {
//                   signatureFile = File(x.path);
//                   signatureCtrl.text = "Signature uploaded";
//                 });
//               }
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.photo_library),
//             title: const Text("Gallery"),
//             onTap: () async {
//               Navigator.pop(context);
//               final XFile? x =
//                   await _picker.pickImage(source: ImageSource.gallery);
//               if (x != null) {
//                 setState(() {
//                   signatureFile = File(x.path);
//                   signatureCtrl.text = "Signature uploaded";
//                 });
//               }
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   // ---------- PREVIEW ----------
//   void _showPreview(File file) {
//     showDialog(
//       context: context,
//       builder: (_) => Dialog(
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Image.file(file, fit: BoxFit.cover),
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text("Close"),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
