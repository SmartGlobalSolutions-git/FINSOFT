// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:microfinsoft_flutter/staff/menu_screens/Verification/category_verification.dart';


// class DeclarationScreen extends StatefulWidget {
//   const DeclarationScreen({super.key});

//   @override
//   State<DeclarationScreen> createState() => _DeclarationScreenState();
// }

// class _DeclarationScreenState extends State<DeclarationScreen> {
//   final ImagePicker _picker = ImagePicker();

//   // Controllers
//   final dateCtrl = TextEditingController();
//   final placeCtrl = TextEditingController();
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

//     // =========================================================
//     // COMMON INPUT (WITH UPLOAD / UPLOADED / PREVIEW)
//     // =========================================================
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
//                 vertical: h(0.017),
//               ),
//               border: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//                 borderSide: const BorderSide(color: borderColor),
//               ),
//               enabledBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
//                 borderSide: const BorderSide(color: borderColor),
//               ),
//               focusedBorder: OutlineInputBorder(
//                 borderRadius: BorderRadius.circular(10),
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
//                           // Preview icon (only after upload)
//                           if (file != null)
//                             IconButton(
//                               icon: const Icon(Icons.visibility),
//                               color: Colors.grey,
//                               tooltip: "Preview",
//                               onPressed: () =>
//                                   _showPreview(file),
//                             ),

//                           // Upload / Uploaded button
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

//       // ---------------- APP BAR ----------------
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 2,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back, size: w(0.055)),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: Text(
//           "DAIRY COW LOAN APPLICATION FORM",
//           style: TextStyle(
//             fontSize: sp(0.038),
//             fontWeight: FontWeight.bold,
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

//             // HEADER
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

//             SizedBox(height: h(0.03)),

//             // DATE
//             uploadInput(
//               label: "Date",
//               hint: "Select Date",
//               controller: dateCtrl,
//               readOnly: true,
//               onTap: _pickDate,
//             ),

//             // PLACE
//             uploadInput(
//               label: "Place",
//               hint: "Enter Place",
//               controller: placeCtrl,
//             ),

//             // SIGNATURE (WITH FULL FEATURE)
//             uploadInput(
//               label: "Signature",
//               hint: "Upload Signature",
//               controller: signatureCtrl,
//               file: signatureFile,
//               readOnly: true,
//               onUpload: _showSignaturePicker,
//             ),
//           ],
//         ),
//       ),

//       // SAVE BUTTON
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

//   // ---------------- DATE PICKER ----------------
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

//   // ---------------- SIGNATURE PICKER ----------------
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

//   // ---------------- PREVIEW ----------------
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
