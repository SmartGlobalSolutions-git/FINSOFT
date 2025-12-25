import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Declaration/goldloan5_declartion.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/document_verification.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

class GoldDocumentUploadScreen extends StatefulWidget {
  final String leadId;
  final String? customerName;
  
  const GoldDocumentUploadScreen({
    super.key, 
    required this.leadId, 
    this.customerName
  });

  @override
  State<GoldDocumentUploadScreen> createState() =>
      _GoldDocumentUploadScreenState();
}

class _GoldDocumentUploadScreenState extends State<GoldDocumentUploadScreen> {
  final ImagePicker _picker = ImagePicker();

  // ---------------- CONTROLLERS ----------------
  final aadharCtrl = TextEditingController();
  final panCtrl = TextEditingController();
  final applicantPhotoCtrl = TextEditingController();
  final goldItemPhotoCtrl = TextEditingController();
  final signatureCtrl = TextEditingController();

  // ---------------- FILES ----------------
  File? aadharFile;
  File? panFile;
  File? applicantPhoto;
  File? goldItemPhoto;
  File? signatureFile;

  // ---------------- API VARIABLES ----------------
  String? _cid;
  String? _ln;
  String? _lt;
  String? _deviceId;
  String? _uid;
  bool _isUploading = false;
  String? _currentUploadingDoc;

  @override
  void initState() {
    super.initState();
    _loadSharedPreferences();
  }

  Future<void> _loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
        _cid = prefs.getString('cid') ?? '21472147';
        _ln = prefs.getString('ln') ?? '13';
        _lt = prefs.getString('lt') ?? '278';
        _deviceId = prefs.getString('device_id') ?? '9292';
        _uid = prefs.getString('uid') ?? '111';
        
        if (_uid == null) {
          final uidInt = prefs.getInt('uid');
          _uid = uidInt?.toString() ?? '111';
        }
      });

      print('Gold Loan - Loaded SharedPreferences:');
      print('cid: $_cid, ln: $_ln, lt: $_lt, device_id: $_deviceId, uid: $_uid');
      print('leadId: ${widget.leadId}');
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        _cid = '21472147';
        _ln = '13';
        _lt = '278';
        _deviceId = '9292';
        _uid = '111';
      });
    }
  }

  // ---------------- UPLOAD DOCUMENT API ----------------
  Future<bool> _uploadDocument(File file, String docType, String? docNumber) async {
    if (_cid == null || _uid == null || widget.leadId.isEmpty) {
      print('Missing required parameters for upload');
      _showSnackbar('Missing required parameters. Please try again.', false);
      return false;
    }

    // Validate document number for certain document types
    if ((docType == "aadhar" || docType == "pan") && (docNumber == null || docNumber.isEmpty)) {
      _showSnackbar('Please enter $docType number before uploading', false);
      return false;
    }

    setState(() {
      _isUploading = true;
      _currentUploadingDoc = docType;
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
      );

      // Add fields
      request.fields['cid'] = _cid!;
      request.fields['ln'] = _ln ?? '13';
      request.fields['lt'] = _lt ?? '278';
      request.fields['device_id'] = _deviceId ?? '9292';
      request.fields['uid'] = _uid!;
      request.fields['lead_id'] = widget.leadId;
      request.fields['type'] = '164'; // Gold loan type
      request.fields['doc_type'] = docType;
      request.fields['cat'] = 'gold loan';
      
      if (docNumber != null && docNumber.isNotEmpty) {
        request.fields['doc_no'] = docNumber;
      }

      // Add file
      var multipartFile = await http.MultipartFile.fromPath(
        'file',
        file.path,
        filename: '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}',
      );
      request.files.add(multipartFile);

      print('Uploading Gold Loan document: $docType');
      print('Document number: $docNumber');
      
      var response = await request.send();
      var responseString = await response.stream.bytesToString();

      print('Gold Loan Upload Response Status: ${response.statusCode}');
      print('Gold Loan Upload Response Body: $responseString');

      if (response.statusCode == 200) {
        final data = json.decode(responseString);
        if (data['status'] == true) {
          final uploadedDocNo = data['data']?['doc_no'];
          _showSnackbar('${data['message'] ?? '$docType uploaded successfully'}${uploadedDocNo != null ? ' (Doc No: $uploadedDocNo)' : ''}', true);
          print('File uploaded to: ${data['data']?['file']}');
          print('Document Number: $uploadedDocNo');
          return true;
        } else {
          _showSnackbar(data['message'] ?? 'Failed to upload $docType', false);
          return false;
        }
      } else {
        _showSnackbar('Server error: ${response.statusCode}', false);
        return false;
      }
    } catch (e) {
      print('Error uploading Gold Loan document: $e');
      _showSnackbar('Error: $e', false);
      return false;
    } finally {
      setState(() {
        _isUploading = false;
        _currentUploadingDoc = null;
      });
    }
  }

  // ---------------- UPLOAD FUNCTION WITH API CALL ----------------
  void _pickImage(Function(File) onSelected, String docType, TextEditingController? controller, {bool requireNumber = false}) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text("Camera"),
            onTap: () async {
              Navigator.pop(context);
              
              // Validate document number if required
              if (requireNumber && (controller == null || controller.text.trim().isEmpty)) {
                _showSnackbar('Please enter document number before uploading', false);
                return;
              }
              
              final XFile? x = await _picker.pickImage(source: ImageSource.camera);
              if (x != null) {
                final file = File(x.path);
                setState(() => onSelected(file));
                
                // Update controller text
                if (docType == "applicant_photo") {
                  setState(() => applicantPhotoCtrl.text = "Photo uploaded");
                } else if (docType == "gold_item") {
                  setState(() => goldItemPhotoCtrl.text = "Photo uploaded");
                } else if (docType == "signature") {
                  setState(() => signatureCtrl.text = "Signature uploaded");
                }
                
                // Upload to API
                final docNumber = controller?.text.trim();
                await _uploadDocument(file, docType, docNumber);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text("Gallery"),
            onTap: () async {
              Navigator.pop(context);
              
              // Validate document number if required
              if (requireNumber && (controller == null || controller.text.trim().isEmpty)) {
                _showSnackbar('Please enter document number before uploading', false);
                return;
              }
              
              final XFile? x = await _picker.pickImage(source: ImageSource.gallery);
              if (x != null) {
                final file = File(x.path);
                setState(() => onSelected(file));
                
                // Update controller text
                if (docType == "applicant_photo") {
                  setState(() => applicantPhotoCtrl.text = "Photo uploaded");
                } else if (docType == "gold_item") {
                  setState(() => goldItemPhotoCtrl.text = "Photo uploaded");
                } else if (docType == "signature") {
                  setState(() => signatureCtrl.text = "Signature uploaded");
                }
                
                // Upload to API
                final docNumber = controller?.text.trim();
                await _uploadDocument(file, docType, docNumber);
              }
            },
          ),
        ],
      ),
    );
  }

  // ---------------- SNACKBAR ----------------
  void _showSnackbar(String message, bool isSuccess) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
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
    const borderColor = Color(0xFFDCCCF2);

    // =========================================================
    // COMMON INPUT WITH UPLOAD + UPLOADED + PREVIEW
    // =========================================================
    Widget uploadInput({
      required String label,
      required String hint,
      required TextEditingController controller,
      File? file,
      bool readOnly = false,
      TextInputType? keyboardType,
      required String docType,
      required bool requireNumber,
      required VoidCallback onUpload,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: sp(0.034),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_isUploading && _currentUploadingDoc == docType)
                Padding(
                  padding: EdgeInsets.only(left: 8.0),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.blue,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: h(0.008)),
          TextField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: w(0.04),
                vertical: h(0.016),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: purple, width: 1.2),
              ),

              // ---------- SUFFIX (UPLOAD AREA) ----------
              suffixIcon: Padding(
                padding: EdgeInsets.only(right: w(0.015)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Preview icon (only after upload)
                    if (file != null)
                      IconButton(
                        icon: const Icon(Icons.visibility),
                        color: Colors.grey,
                        tooltip: "Preview",
                        onPressed: () => _showPreview(file),
                      ),

                    // Upload / Uploaded button
                    InkWell(
                      onTap: onUpload,
                      child: Row(
                        children: [
                          if (_isUploading && _currentUploadingDoc == docType)
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.blue,
                              ),
                            )
                          else
                            Icon(
                              file == null
                                  ? Icons.cloud_upload_outlined
                                  : Icons.verified,
                              size: 20,
                              color: file == null
                                  ? purple
                                  : Colors.green,
                            ),
                          SizedBox(width: w(0.008)),
                          Text(
                            file == null ? "Upload" : "Uploaded",
                            style: TextStyle(
                              fontSize: sp(0.03),
                              fontWeight: FontWeight.w600,
                              color: file == null
                                  ? purple
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: h(0.02)),
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // ---------------- APP BAR ----------------
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Colors.black, size: w(0.055)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Gold Loan",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding:
            EdgeInsets.fromLTRB(w(0.055), h(0.02), w(0.055), h(0.12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ---------------- HEADER ----------------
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Document Upload",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: sp(0.038),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: h(0.005)),
                  if (widget.customerName != null)
                    Text(
                      "Customer: ${widget.customerName}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: sp(0.028),
                      ),
                    ),
                  if (widget.leadId.isNotEmpty)
                    Text(
                      "Lead ID: ${widget.leadId}",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: sp(0.028),
                      ),
                    ),
                ],
              ),
            ),

            SizedBox(height: h(0.03)),

            uploadInput(
              label: "Aadhar Card",
              hint: "Enter Aadhar Card Number",
              controller: aadharCtrl,
              keyboardType: TextInputType.number,
              file: aadharFile,
              docType: "aadhar",
              requireNumber: true,
              onUpload: () => _pickImage(
                (f) => setState(() => aadharFile = f),
                "aadhar",
                aadharCtrl,
                requireNumber: true,
              ),
            ),

            uploadInput(
              label: "Pan Card",
              hint: "Enter Pan Card Number",
              controller: panCtrl,
              file: panFile,
              docType: "pan",
              requireNumber: true,
              onUpload: () => _pickImage(
                (f) => setState(() => panFile = f),
                "pan",
                panCtrl,
                requireNumber: true,
              ),
            ),

            uploadInput(
              label: "Applicant Photo",
              hint: "Upload Applicant Photo",
              controller: applicantPhotoCtrl,
              readOnly: true,
              file: applicantPhoto,
              docType: "applicant_photo",
              requireNumber: false,
              onUpload: () => _pickImage(
                (f) => setState(() => applicantPhoto = f),
                "applicant_photo",
                null,
              ),
            ),

            uploadInput(
              label: "Gold Item Photo",
              hint: "Upload Gold Item Photo",
              controller: goldItemPhotoCtrl,
              readOnly: true,
              file: goldItemPhoto,
              docType: "gold_item",
              requireNumber: false,
              onUpload: () => _pickImage(
                (f) => setState(() => goldItemPhoto = f),
                "gold_item",
                null,
              ),
            ),
            
            uploadInput(
              label: "Signature",
              hint: "Upload Signature",
              controller: signatureCtrl,
              readOnly: true,
              file: signatureFile,
              docType: "signature",
              requireNumber: false,
              onUpload: () => _pickImage(
                (f) => setState(() => signatureFile = f),
                "signature",
                null,
              ),
            ),
          ],
        ),
      ),

      // ---------------- BUTTON ----------------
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
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DocumentVerification(),
                ),
              );
            },
            child: Text(
              "SAVE",
              style: TextStyle(
                fontSize: sp(0.039),
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- PREVIEW ----------------
  void _showPreview(File file) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.file(file, fit: BoxFit.cover),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }
}