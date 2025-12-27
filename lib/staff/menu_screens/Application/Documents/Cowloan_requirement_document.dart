import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/document_verification.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Verification/loan_application.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

class RequiredDocumentsScreen extends StatefulWidget {
  final String leadId;
  final String? customerName;
  const RequiredDocumentsScreen({
    super.key, 
    required this.leadId, 
    this.customerName
  });

  @override
  State<RequiredDocumentsScreen> createState() =>
      _RequiredDocumentsScreenState();
}

class _RequiredDocumentsScreenState extends State<RequiredDocumentsScreen> {
  final ImagePicker _picker = ImagePicker();

  // ---------------- CONTROLLERS ----------------
  final aadharCtrl = TextEditingController();
  final panCtrl = TextEditingController();
  final msmeCtrl = TextEditingController();
  final udyamCtrl = TextEditingController();
  final cowRegCtrl = TextEditingController();
  final purchaseBillCtrl = TextEditingController();
  final insuranceCtrl = TextEditingController();
  final healthCtrl = TextEditingController();
  final landCtrl = TextEditingController();

  // ---------------- FILES ----------------
  File? aadharFile;
  File? panFile;
  File? msmeFile;
  File? udyamFile;
  File? cowRegFile;
  File? purchaseBillFile;
  File? insuranceFile;
  File? healthFile;
  File? landFile;
  File? itrFile;
  File? bankFile;
  File? loanFile;
  File? photoFile;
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

      print('Cow Loan - Loaded SharedPreferences:');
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
    List<String> requireNumberTypes = ["aadhar", "pan", "msme", "udyam", "cow_reg", "purchase_bill", "insurance", "health_cert", "land_proof"];
    if (requireNumberTypes.contains(docType) && (docNumber == null || docNumber.isEmpty)) {
      _showSnackbar('Please enter document number for $docType before uploading', false);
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
      request.fields['type'] = '161'; // Cow loan type
      request.fields['doc_type'] = docType;
      request.fields['cat'] = 'dairy cow loan';
      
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

      print('Uploading Cow Loan document: $docType');
      print('Document number: $docNumber');
      
      var response = await request.send();
      var responseString = await response.stream.bytesToString();

      print('Cow Loan Upload Response Status: ${response.statusCode}');
      print('Cow Loan Upload Response Body: $responseString');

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
      print('Error uploading Cow Loan document: $e');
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
  void _pickFile(Function(File) onSelected, String docType, TextEditingController? controller, {bool requireNumber = false}) {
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
      required String docType,
      TextEditingController? controller,
      required File? file,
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
                    fontSize: sp(0.033),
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
        elevation: 2,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: w(0.055)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "DAIRY COW LOAN APPLICATION FORM",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // ---------------- BODY ----------------
      body: SingleChildScrollView(
        padding: EdgeInsets.all(w(0.055)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(w(0.04)),
              decoration: BoxDecoration(
                color: purple,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Required Documents",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: sp(0.038),
                      fontWeight: FontWeight.w600,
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

            // Document upload fields with API integration
            uploadInput(
              label: "Aadhar Card", 
              hint: "Enter Aadhar Number", 
              docType: "aadhar",
              controller: aadharCtrl, 
              file: aadharFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => aadharFile = f, "aadhar", aadharCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Pan Card", 
              hint: "Enter Pan Number", 
              docType: "pan",
              controller: panCtrl, 
              file: panFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => panFile = f, "pan", panCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "MSME Certificate", 
              hint: "Enter MSME Number", 
              docType: "msme",
              controller: msmeCtrl, 
              file: msmeFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => msmeFile = f, "msme", msmeCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Udyam Certificate", 
              hint: "Enter Udyam Number", 
              docType: "udyam",
              controller: udyamCtrl, 
              file: udyamFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => udyamFile = f, "udyam", udyamCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Cow Registration", 
              hint: "Enter Registration Number", 
              docType: "cow_reg",
              controller: cowRegCtrl, 
              file: cowRegFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => cowRegFile = f, "cow_reg", cowRegCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Cow Purchase Bill", 
              hint: "Enter Bill Number", 
              docType: "purchase_bill",
              controller: purchaseBillCtrl, 
              file: purchaseBillFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => purchaseBillFile = f, "purchase_bill", purchaseBillCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Insurance Quotation", 
              hint: "Enter Insurance Details", 
              docType: "insurance",
              controller: insuranceCtrl, 
              file: insuranceFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => insuranceFile = f, "insurance", insuranceCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Veterinary Health Certificate", 
              hint: "Enter Certificate Number", 
              docType: "health_cert",
              controller: healthCtrl, 
              file: healthFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => healthFile = f, "health_cert", healthCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Land Ownership / Lease Proof", 
              hint: "Enter Land Details", 
              docType: "land_proof",
              controller: landCtrl, 
              file: landFile, 
              requireNumber: true,
              onUpload: () => _pickFile((f) => landFile = f, "land_proof", landCtrl, requireNumber: true)
            ),
            
            uploadInput(
              label: "Last 2 Years ITR / GST", 
              hint: "Upload Document", 
              docType: "itr",
              file: itrFile, 
              requireNumber: false,
              onUpload: () => _pickFile((f) => itrFile = f, "itr", null)
            ),
            
            uploadInput(
              label: "Bank Statement (6 months)", 
              hint: "Upload Document", 
              docType: "bank_stmt",
              file: bankFile, 
              requireNumber: false,
              onUpload: () => _pickFile((f) => bankFile = f, "bank_stmt", null)
            ),
            
            uploadInput(
              label: "Existing Loan Documents", 
              hint: "Upload Document", 
              docType: "loan_doc",
              file: loanFile, 
              requireNumber: false,
              onUpload: () => _pickFile((f) => loanFile = f, "loan_doc", null)
            ),
            
            uploadInput(
              label: "Passport Size Photo", 
              hint: "Upload Photo", 
              docType: "photo",
              file: photoFile, 
              requireNumber: false,
              onUpload: () => _pickFile((f) => photoFile = f, "photo", null)
            ),
            
            uploadInput(
              label: "Signature", 
              hint: "Upload Signature", 
              docType: "signature",
              file: signatureFile, 
              requireNumber: false,
              onUpload: () => _pickFile((f) => signatureFile = f, "signature", null)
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
              // Note: Changed to navigate to Declaration screen as per other files
              // If you need DocumentVerification, change this line
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DocumentVerification(), // Replace with actual declaration screen
                ),
              );
            },
            child: Text(
              "SAVE",
              style: TextStyle(
                fontSize: sp(0.038),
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
