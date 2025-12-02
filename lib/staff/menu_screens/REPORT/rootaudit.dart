import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

// ✅ Import AuthService from your login screen
import 'package:microfinsoft_flutter/staff/loginscreen.dart';

class RootauditScreen extends StatefulWidget {
  const RootauditScreen({Key? key}) : super(key: key);

  @override
  State<RootauditScreen> createState() => _RootauditScreenState();
}

class _RootauditScreenState extends State<RootauditScreen> {
  final TextEditingController chitIdController = TextEditingController();
  final TextEditingController ledgerNameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  // keep a local copy to clear later / for other logic if needed
  final TextEditingController _chitAutocompleteController = TextEditingController();

  String? selectedStatus;
  late String currentDate;

  String? cid;
  String? lt;
  String? ln;
  String? deviceId;
  String? uid;

  bool _isSubmitting = false;
  List<Map<String, dynamic>> chitList = [];

  final ImagePicker _picker = ImagePicker();
  List<File> _images = [];

  @override
  void initState() {
    super.initState();
    currentDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _loadUserDetails();
  }

  @override
  void dispose() {
    chitIdController.dispose();
    ledgerNameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    _chitAutocompleteController.dispose();
    super.dispose();
  }

  // Utility: clean up null/empty values
  String _clean(dynamic v) {
    if (v == null) return "";
    final s = v.toString().trim();
    if (s.isEmpty ||
        s == "0" ||
        s == "0.0" ||
        s.toLowerCase() == "null" ||
        s.toLowerCase() == "nan" ||
        s.toLowerCase() == "none") {
      return "";
    }
    return s;
  }

  // Try AuthService first, fallback to SharedPreferences
  Future<void> _loadUserDetails() async {
    try {
      cid = await AuthService.getCid();
      lt = await AuthService.getLt();
      ln = await AuthService.getLn();
      deviceId = await AuthService.getDeviceId();
      uid = (await AuthService.getUid())?.toString();

      // Fallback if AuthService returns null/empty
      if (cid == null || cid!.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        cid = prefs.getString('cid') ?? cid;
        lt = prefs.getString('lt') ?? lt;
        ln = prefs.getString('ln') ?? ln;
        deviceId = prefs.getString('device_id') ?? deviceId;
        uid = prefs.getInt('uid')?.toString() ?? uid;
      }

      debugPrint("RootAudit: cid=$cid lt=$lt ln=$ln deviceId=$deviceId uid=$uid");

      await _fetchChitList();
    } catch (e) {
      _showSnack("Error loading user details: $e");
      debugPrint("Error in _loadUserDetails: $e");
    }
  }

  Future<void> _fetchChitList() async {
    if (cid == null || lt == null || ln == null || deviceId == null) {
      debugPrint("Skipping fetchChitList because user details missing");
      return;
    }
    try {
      final resp = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '98',
          'cid': cid ?? '',
          'lt': lt ?? '',
          'ln': ln ?? '',
          'device_id': deviceId ?? '',
        },
      );
      debugPrint("fetchChitList status: ${resp.statusCode}");
      if (resp.statusCode == 200) {
        final j = json.decode(resp.body);
        debugPrint("fetchChitList response: $j");
        if (j['status'] == 'success' && j['data'] != null) {
          setState(() {
            chitList = List<Map<String, dynamic>>.from(
                (j['data'] as List).map((e) => Map<String, dynamic>.from(e)));
          });
          debugPrint("Loaded ${chitList.length} chit items");
        } else {
          debugPrint("fetchChitList failed message: ${j['message']}");
        }
      } else {
        debugPrint("fetchChitList server error ${resp.statusCode}");
      }
    } catch (e) {
      debugPrint('Error fetching chit list: $e');
    }
  }

  // Helper picks first non-empty key or value
  String _pickString(Map<String, dynamic> item, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      if (item.containsKey(k) && item[k] != null && item[k].toString().trim().isNotEmpty) {
        return item[k].toString();
      }
    }
    for (final v in item.values) {
      if (v != null && v.toString().trim().isNotEmpty) return v.toString();
    }
    return fallback;
  }

  List<Map<String, dynamic>> _filterByIdOrName(List<Map<String, dynamic>> source, String q,
      {required List<String> idKeys, required List<String> nameKeys}) {
    final ql = q.toLowerCase().trim();
    if (ql.isEmpty) return [];
    return source.where((item) {
      final id = _pickString(item, idKeys).toLowerCase();
      final name = _pickString(item, nameKeys).toLowerCase();
      return id.contains(ql) || name.contains(ql);
    }).toList();
  }

  Future<void> _addImage() async {
    final XFile? pickedFile =
    await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (pickedFile != null && mounted) {
      setState(() {
        _images.add(File(pickedFile.path));
      });
    }
  }

  void _removeImage(int index) {
    if (mounted) {
      setState(() {
        _images.removeAt(index);
      });
    }
  }

  Future<void> insertRootAudit() async {
    if (_isSubmitting) return;

    if (cid == null || lt == null || ln == null || deviceId == null || uid == null) {
      _showSnack("User details not loaded properly");
      return;
    }

    if (_images.length < 2) {
      _showSnack("Please capture at least two images");
      return;
    }

    if (chitIdController.text.isEmpty ||
        ledgerNameController.text.isEmpty ||
        mobileController.text.isEmpty ||
        addressController.text.isEmpty ||
        selectedStatus == null) {
      _showSnack("Please fill all fields");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final req = http.MultipartRequest('POST', Uri.parse("https://chitsoft.in/wapp/api/chit_api/"));
      req.fields.addAll({
        "type": "101",
        "cid": cid!,
        "lt": lt!,
        "ln": ln!,
        "device_id": deviceId!,
        "uid": uid!,
        "chit_id": chitIdController.text.trim(),
        "ledger_name": ledgerNameController.text.trim(),
        "mobile": mobileController.text.trim(),
        "address": addressController.text.trim(),
        "status": selectedStatus!.toLowerCase(),
        "date": currentDate,
      });

      req.files.add(await http.MultipartFile.fromPath(
          'selfie', _images[0].path,
          filename: path.basename(_images[0].path)));
      req.files.add(await http.MultipartFile.fromPath(
          'verification', _images[1].path,
          filename: path.basename(_images[1].path)));

      final streamed = await req.send();
      final resp = await http.Response.fromStream(streamed);
      final jsonData = json.decode(resp.body);

      if (resp.statusCode == 200 && jsonData["status"] == "success") {
        _showSnack("✅ ${jsonData["message"]}");
        chitIdController.clear();
        ledgerNameController.clear();
        mobileController.clear();
        addressController.clear();
        _chitAutocompleteController.clear();
        setState(() {
          selectedStatus = null;
          _images.clear();
        });
        // don't rely on a delayed pop in case caller expects different behavior
        if (mounted) Navigator.pop(context);
      } else {
        _showSnack("❌ Failed: ${jsonData["message"] ?? 'Unknown error'}");
      }
    } catch (e) {
      _showSnack("Error: $e");
      debugPrint("insertRootAudit error: $e");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  // ------------------ UI ------------------
  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final height = mediaQuery.size.height;
    final width = mediaQuery.size.width;
    final isTablet = width > 600;

    double fontSize = isTablet ? 18 : 14;
    double fieldSpacing = height * 0.02;
    double horizontalPadding = isTablet ? width * 0.15 : width * 0.08;
    double buttonHeight = height * 0.06;
    final double iconSize = isTablet ? 120.0 : 100.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Root Audit",
          style: TextStyle(
            color: const Color(0xff1A237E),
            fontWeight: FontWeight.w600,
            fontSize: fontSize + 2,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: fieldSpacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              readOnly: true,
              initialValue: currentDate,
              decoration: _inputDecoration(labelText: "Date"),
              style: TextStyle(fontSize: fontSize),
            ),
            SizedBox(height: fieldSpacing),

            // ✅ Autocomplete for chit list - IMPORTANT: use the provided controller
            Autocomplete<Map<String, dynamic>>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return const Iterable<Map<String, dynamic>>.empty();
                }
                final query = textEditingValue.text.toLowerCase();
                return _filterByIdOrName(
                  chitList,
                  query,
                  idKeys: ['chit_id', 'id'],
                  nameKeys: ['chit_name', 'name', 'ledger_name'],
                );
              },
              displayStringForOption: (option) {
                final id = _pickString(option, ['chit_id', 'id']);
                final name = _pickString(option, ['chit_name', 'name', 'ledger_name']);
                return '$id - $name';
              },

              // Use the controller passed by Autocomplete so optionsBuilder sees the same text
              fieldViewBuilder: (context, providedController, focusNode, onEditingComplete) {
                // keep our local controller synced for other logic
                providedController.addListener(() {
                  // sync local copy
                  if (_chitAutocompleteController.text != providedController.text) {
                    _chitAutocompleteController.text = providedController.text;
                  }
                });

                return TextFormField(
                  controller: providedController,
                  focusNode: focusNode,
                  style: TextStyle(fontSize: fontSize),
                  decoration: _inputDecoration(labelText: "Chit ID / Name"),
                  onEditingComplete: onEditingComplete,
                );
              },

              onSelected: (option) {
                final id = _pickString(option, ['chit_id', 'id']);
                final name = _pickString(option, ['chit_name', 'name', 'ledger_name']);
                final mobile = _pickString(option, ['mobile', 'phone', 'contact']);
                final address = _pickString(option, ['address', 'addr', 'location']);
                setState(() {
                  chitIdController.text = id;
                  ledgerNameController.text = name;
                  mobileController.text = mobile;
                  addressController.text = address;
                  _chitAutocompleteController.text = id;
                });
              },
            ),
            SizedBox(height: fieldSpacing),
            _buildTextField("Ledger Name", ledgerNameController, fontSize),
            SizedBox(height: fieldSpacing),
            _buildTextField("Mobile Number", mobileController, fontSize,
                keyboardType: TextInputType.phone),
            SizedBox(height: fieldSpacing),
            _buildTextField("Address", addressController, fontSize, maxLines: 2),
            SizedBox(height: fieldSpacing),
            DropdownButtonFormField<String>(
              value: selectedStatus,
              decoration: _inputDecoration(labelText: "Status"),
              items: ["Pending", "Verified", "Rejected"]
                  .map((status) => DropdownMenuItem(
                value: status,
                child: Text(status, style: TextStyle(fontSize: fontSize)),
              ))
                  .toList(),
              onChanged: (value) => setState(() => selectedStatus = value),
            ),
            SizedBox(height: fieldSpacing),

            const Text(
              'Capture Image for Root Audit',
              style: TextStyle(
                  fontSize: 16,
                  color: Color(0xff1A237E),
                  fontWeight: FontWeight.w500),
            ),
            SizedBox(height: fieldSpacing),

            if (_images.isNotEmpty)
              SizedBox(
                height: iconSize + 20,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  itemBuilder: (context, i) {
                    return Container(
                      margin: const EdgeInsets.only(right: 12),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(_images[i],
                                width: iconSize,
                                height: iconSize,
                                fit: BoxFit.cover),
                          ),
                          Positioned(
                            right: 8,
                            top: 4,
                            child: GestureDetector(
                              onTap: () => _removeImage(i),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.red,
                                child: Icon(Icons.close,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 4,
                            bottom: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'img${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            if (_images.isEmpty)
              Center(
                child: Image.asset(
                  'assets/name.png',
                  height: iconSize,
                  width: iconSize,
                  fit: BoxFit.contain,
                ),
              ),
            SizedBox(height: fieldSpacing * 1.5),
            _btn('Camera', Icons.camera_alt, _addImage, buttonHeight, fontSize),
            SizedBox(height: fieldSpacing),
            RichText(
              text: TextSpan(
                text: '+ Additional image required for Root Audit. Please ',
                style: TextStyle(fontSize: fontSize - 1, color: Colors.black),
                children: [
                  TextSpan(
                    text: 'Click to take another picture',
                    style: const TextStyle(
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                        fontWeight: FontWeight.w500),
                    recognizer: TapGestureRecognizer()..onTap = _addImage,
                  ),
                ],
              ),
            ),
            SizedBox(height: fieldSpacing * 2),
            SizedBox(
              width: double.infinity,
              height: buttonHeight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff1A237E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isSubmitting ? null : insertRootAudit,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                  "Save",
                  style: TextStyle(
                      fontSize: fontSize + 1,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn(String text, IconData icon, VoidCallback onTap, double h, double fs) =>
      SizedBox(
        height: h,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff1A237E),
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(icon, color: Colors.white),
          label: Text(text,
              style: TextStyle(
                  fontSize: fs + 1,
                  color: Colors.white,
                  fontWeight: FontWeight.bold)),
          onPressed: onTap,
        ),
      );

  InputDecoration _inputDecoration({String? labelText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(color: Colors.grey),
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xff1A237E), width: 1.2),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xff1A237E), width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller,
      double fontSize,
      {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(fontSize: fontSize),
      decoration: _inputDecoration(labelText: label),
    );
  }
}