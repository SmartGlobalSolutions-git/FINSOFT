import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;

class passbookcheck extends StatefulWidget {
  const passbookcheck({super.key});

  @override
  State<passbookcheck> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<passbookcheck> {
  // Controllers
  final TextEditingController chitIdController = TextEditingController();
  final TextEditingController loanIdController = TextEditingController();
  final TextEditingController ledgerNameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();

  String? selectedStatus;
  String currentDate = DateFormat('dd-MM-yyyy').format(DateTime.now());

  // Shared prefs
  String? _uid, _cid, _lt, _ln, _deviceId;

  // Data lists
  List<Map<String, dynamic>> chitList = [];
  List<Map<String, dynamic>> loanList = [];

  // Images
  final ImagePicker _picker = ImagePicker();
  List<File> _images = [];

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadPrefsAndFetch();
  }

  @override
  void dispose() {
    chitIdController.dispose();
    loanIdController.dispose();
    ledgerNameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    remarkController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefsAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _uid = prefs.getInt('uid')?.toString() ?? '1234345';
      _cid = prefs.getString('cid') ?? '21472147';
      _lt = prefs.getString('lt') ?? '145';
      _ln = prefs.getString('ln') ?? '145';
      _deviceId = prefs.getString('device_id') ?? '12345';
    });
    await _fetchChitList();
    await _fetchLoanList();
  }

  Future<void> _fetchChitList() async {
    try {
      final resp = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '98',
          'cid': _cid ?? '',
          'lt': _lt ?? '',
          'ln': _ln ?? '',
          'device_id': _deviceId ?? '',
        },
      );
      if (resp.statusCode == 200) {
        final j = json.decode(resp.body);
        if (j['status'] == 'success' && j['data'] != null) {
          setState(() {
            chitList = List<Map<String, dynamic>>.from(
                j['data'].map((e) => Map<String, dynamic>.from(e)));
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching chit list: $e');
    }
  }

  Future<void> _fetchLoanList() async {
    try {
      final resp = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '99',
          'cid': _cid ?? '21472147',
          'lt': _lt ?? '',
          'ln': _ln ?? '',
          'device_id': _deviceId ?? '',
        },
      );
      if (resp.statusCode == 200) {
        final j = json.decode(resp.body);
        if (j['status'] == 'success' && j['data'] != null) {
          setState(() {
            loanList = List<Map<String, dynamic>>.from(
                j['data'].map((e) => Map<String, dynamic>.from(e)));
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching loan list: $e');
    }
  }

  String _pickString(Map<String, dynamic> item, List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      if (item.containsKey(k) && item[k] != null) {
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
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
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

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (_images.length < 2) {
      _showSnack('Please capture at least two images');
      return;
    }
    if (selectedStatus == null) {
      _showSnack('Please select a status');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final req = http.MultipartRequest('POST', Uri.parse('https://chitsoft.in/wapp/api/chit_api/'));
      req.fields.addAll({
        'type': '102',
        'cid': _cid ?? '',
        'lt': _lt ?? '',
        'ln': _ln ?? '',
        'device_id': _deviceId ?? '',
        'uid': _uid ?? '',
        'chit_id': chitIdController.text.trim(),
        'loan_id': loanIdController.text.trim(),
        'name': ledgerNameController.text.trim(),
        'mobile': mobileController.text.trim(),
        'address': addressController.text.trim(),
        'remark': remarkController.text.trim(),
        'status': selectedStatus!.toLowerCase(),
        'date': currentDate,
      });

      req.files.add(await http.MultipartFile.fromPath(
          'selfie', _images[0].path, filename: path.basename(_images[0].path)));
      req.files.add(await http.MultipartFile.fromPath(
          'verification', _images[1].path, filename: path.basename(_images[1].path)));

      final streamed = await req.send();
      final response = await http.Response.fromStream(streamed);

      print('\n[RESPONSE] Status Code: ${response.statusCode}');
      print('- [RESPONSE] Body: ${response.body}');

      final j = json.decode(response.body);

      if (j['status'] == 'success') {
        _showSnack(j['message'] ?? 'Submitted successfully');

        // Clear fields
        setState(() {
          chitIdController.clear();
          loanIdController.clear();
          ledgerNameController.clear();
          mobileController.clear();
          addressController.clear();
          remarkController.clear();
          selectedStatus = null;
          _images.clear();
        });

        // Delay for showing message, then navigate back and trigger refresh
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) Navigator.pop(context, true); // ✅ Pass true to previous screen
      } else {
        _showSnack(j['message'] ?? 'Submission failed');
      }
    } catch (e) {
      _showSnack('Upload error: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final fontSize = isTablet ? 18.0 : 14.0;
    final iconSize = isTablet ? 120.0 : 100.0;
    final btnH = isTablet ? 55.0 : 48.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Passbook check', style: TextStyle(color: Color(0xff1A237E))),
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextFormField(
            initialValue: currentDate,
            readOnly: true,
            style: TextStyle(fontSize: fontSize),
            decoration: _dec('Date'),
          ),
          _gap(),

          // Chit Autocomplete
          Autocomplete<Map<String, dynamic>>(
            optionsBuilder: (TextEditingValue tv) {
              if (tv.text.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
              return _filterByIdOrName(
                chitList,
                tv.text,
                idKeys: ['chit_id', 'id'],
                nameKeys: ['chit_name', 'name', 'ledger_name'],
              );
            },
            displayStringForOption: (opt) {
              final id = _pickString(opt, ['chit_id', 'id']);
              final name = _pickString(opt, ['chit_name', 'name', 'ledger_name']);
              return '$id - $name';
            },
            onSelected: (opt) {
              final id = _pickString(opt, ['chit_id', 'id']);
              final name = _pickString(opt, ['chit_name', 'name', 'ledger_name']);
              final mobile = _pickString(opt, ['mobile', 'phone', 'contact']);
              final address = _pickString(opt, ['address', 'addr', 'location']);
              setState(() {
                chitIdController.text = id;
                ledgerNameController.text = name;
                mobileController.text = mobile;
                addressController.text = address;
              });
            },
            fieldViewBuilder: (context, fieldTextController, focusNode, onEditingComplete) {
              return TextField(
                controller: fieldTextController,
                focusNode: focusNode,
                style: TextStyle(fontSize: fontSize),
                decoration: _dec('Chit ID / Name'),
                onEditingComplete: onEditingComplete,
              );
            },
          ),

          _gap(),

          // Loan Autocomplete
          Autocomplete<Map<String, dynamic>>(
            optionsBuilder: (TextEditingValue tv) {
              if (tv.text.isEmpty) return const Iterable<Map<String, dynamic>>.empty();
              return _filterByIdOrName(
                loanList,
                tv.text,
                idKeys: ['loan_id', 'id'],
                nameKeys: ['loan_name', 'name', 'ledger_name'],
              );
            },
            displayStringForOption: (opt) {
              final id = _pickString(opt, ['loan_id', 'id']);
              final name = _pickString(opt, ['loan_name', 'name', 'ledger_name']);
              return '$id - $name';
            },
            onSelected: (opt) {
              final id = _pickString(opt, ['loan_id', 'id']);
              final name = _pickString(opt, ['loan_name', 'name', 'ledger_name']);
              final mobile = _pickString(opt, ['mobile', 'phone', 'contact']);
              final address = _pickString(opt, ['address', 'addr', 'location']);
              setState(() {
                loanIdController.text = id;
                ledgerNameController.text = name;
                mobileController.text = mobile;
                addressController.text = address;
              });
            },
            fieldViewBuilder: (context, fieldTextController, focusNode, onEditingComplete) {
              return TextField(
                controller: fieldTextController,
                focusNode: focusNode,
                style: TextStyle(fontSize: fontSize),
                decoration: _dec('Loan ID / Name'),
                onEditingComplete: onEditingComplete,
              );
            },
          ),

          _gap(),
          _field('Ledger Name', ledgerNameController, fontSize),
          _gap(),
          _field('Mobile Number', mobileController, fontSize, keyboard: TextInputType.phone),
          _gap(),
          _field('Address', addressController, fontSize),
          _gap(),
          _field('Remark', remarkController, fontSize),
          _gap(),

          DropdownButtonFormField<String>(
            decoration: _dec('Status'),
            value: selectedStatus,
            items: ['Pending', 'Verified', 'Rejected']
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => selectedStatus = v),
          ),
          _gap(1.5),

          const Text(
            'Capture Passbook Image for Verification',
            style: TextStyle(fontSize: 16, color: Color(0xff1A237E), fontWeight: FontWeight.w500),
          ),
          _gap(),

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
                              width: iconSize, height: iconSize, fit: BoxFit.cover),
                        ),
                        Positioned(
                          right: 8,
                          top: 4,
                          child: GestureDetector(
                            onTap: () => _removeImage(i),
                            child: const CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.red,
                              child: Icon(Icons.close, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 2,
                          top: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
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
          _gap(1.5),

          Center(
            child: _btn('Camera', Icons.camera_alt, _addImage, btnH, fontSize),
          ),
          _gap(),

          RichText(
            text: TextSpan(
              text: '+ Additional image required for verification. Please ',
              style: TextStyle(fontSize: fontSize - 1, color: Colors.black),
              children: [
                TextSpan(
                  text: 'Click to take another picture',
                  style: const TextStyle(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.w500,
                  ),
                  recognizer: TapGestureRecognizer()..onTap = _addImage,
                ),
              ],
            ),
          ),
          _gap(2),

          SizedBox(
            width: double.infinity,
            height: btnH,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1A237E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text('SUBMIT',
                      style: TextStyle(
                          fontSize: fontSize + 2,
                          color: Colors.white,
                          fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      ),
    );
  }

  // ───── Helpers ─────
  Widget _gap([double mul = 1]) => SizedBox(height: 12 * mul);

  Widget _field(String label, TextEditingController ctrl, double fs,
          {TextInputType keyboard = TextInputType.text, bool readOnly = false}) =>
      TextFormField(
        controller: ctrl,
        readOnly: readOnly,
        keyboardType: keyboard,
        style: TextStyle(fontSize: fs),
        decoration: _dec(label),
      );

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.indigo.shade100, width: 1.2),
            borderRadius: BorderRadius.circular(6)),
        focusedBorder: OutlineInputBorder(
            borderSide: const BorderSide(color: Colors.indigo, width: 1.4),
            borderRadius: BorderRadius.circular(6)),
      );

  Widget _btn(String text, IconData icon, VoidCallback onTap, double h, double fs) => SizedBox(
        width: double.infinity,
        height: h,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff1A237E),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(icon, color: Colors.white),
          label: Text(text,
              style: TextStyle(
                  fontSize: fs + 1, color: Colors.white, fontWeight: FontWeight.bold)),
          onPressed: onTap,
        ),
      );

  void _showSnack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
}
