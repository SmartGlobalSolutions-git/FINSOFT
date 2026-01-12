// FULL UPDATED CODE WITH CLEARING + NAVIGATION ADDED

import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:geolocator/geolocator.dart';

class VerificationloanScreen extends StatefulWidget {
  const VerificationloanScreen({super.key});

  @override
  State<VerificationloanScreen> createState() => _VerificationloanScreenState();
}

class _VerificationloanScreenState extends State<VerificationloanScreen> {
  final TextEditingController chitIdController = TextEditingController();
  final TextEditingController loanIdController = TextEditingController();
  final TextEditingController ledgerNameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController remarkController = TextEditingController();
  final TextEditingController ltController = TextEditingController();
  final TextEditingController lnController = TextEditingController();

  String? selectedStatus;

  String currentDate = DateFormat('dd-MM-yyyy').format(DateTime.now());
  String currentTime = DateFormat('hh:mm:ss a').format(DateTime.now());

  String? _uid, _cid, _ltSt, _lnSt, _deviceId;

  List<Map<String, dynamic>> chitList = [];
  List<Map<String, dynamic>> loanList = [];
  final ImagePicker _picker = ImagePicker();

  final List<File> _images = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadPrefsAndFetch();
    _updateTime();
  }

  void _updateTime() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        currentTime = DateFormat('hh:mm:ss a').format(DateTime.now());
      });
    });
  }

  dynamic _safeJsonDecode(String body) {
    try {
      return json.decode(body);
    } catch (_) {
      return {"status": "error", "message": body};
    }
  }

  Future<void> _loadPrefsAndFetch() async {
    final prefs = await SharedPreferences.getInstance();

    _uid = prefs.getInt('uid')?.toString() ?? '';
    _cid = prefs.getString('cid') ?? '';
    _ltSt = prefs.getString('lt') ?? '';
    _lnSt = prefs.getString('ln') ?? '';
    _deviceId = prefs.getString('device_id') ?? '';

    await _getLocationWithFallback();

    dynamic u = prefs.get("user_data");

    try {
      if (u != null) {
        if (u is String) u = json.decode(u);

        if (u is Map<String, dynamic>) {
          ledgerNameController.text = u["name"]?.toString() ?? "";
        } else if (u is List && u.isNotEmpty) {
          ledgerNameController.text = u.first["name"]?.toString() ?? "";
        }
      }
    } catch (_) {}

    await _fetchChitList();
    await _fetchLoanList();
  }

  Future<void> _getLocationWithFallback() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      _showSnack("Location is OFF. Enable location to continue.");
      await Geolocator.openLocationSettings();
      return;
    }

    LocationPermission perm = await Geolocator.checkPermission();

    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) {
        _useStoredOrError("Location permission denied");
        return;
      }
    }

    if (perm == LocationPermission.deniedForever) {
      _showSnack("Location permanently disabled. Enable manually.");
      await Geolocator.openLocationSettings();
      return;
    }

    try {
      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      ltController.text = pos.latitude.toString();
      lnController.text = pos.longitude.toString();
    } catch (_) {
      _useStoredOrError("GPS error");
    }
  }

  void _useStoredOrError(String msg) {
    if ((_ltSt ?? "").isNotEmpty && (_lnSt ?? "").isNotEmpty) {
      ltController.text = _ltSt!;
      lnController.text = _lnSt!;
    } else {
      ltController.text = "";
      lnController.text = "";
      _showSnack("$msg & no stored location");
    }
  }

  Future<void> _fetchChitList() async {
    try {
      final resp = await http.post(
        Uri.parse('https://chitsoft.in/wapp/api/chit_api/'),
        body: {
          'type': '98',
          'cid': _cid ?? '',
          'lt': ltController.text,
          'ln': lnController.text,
          'device_id': _deviceId ?? '',
        },
      );

      final j = _safeJsonDecode(resp.body);

      if (j["status"] == "success") {
        chitList = List<Map<String, dynamic>>.from(j["data"]);
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  Future<void> _fetchLoanList() async {
    try {
      final resp = await http.post(
        Uri.parse('https://microfinsoft.com/wapp/api/mobile/'),
        body: {
          'type': '102',
          'cid': _cid ?? '',
          'lt': ltController.text,
          'ln': lnController.text,
          'device_id': _deviceId ?? '',
        },
      );

      final j = _safeJsonDecode(resp.body);

      if (j["status"] == "success") {
        loanList = List<Map<String, dynamic>>.from(j["data"]);
        if (mounted) setState(() {});
      }
    } catch (_) {}
  }

  String _pick(Map<String, dynamic> item, List<String> keys) {
    for (final k in keys) {
      if (item[k] != null && item[k].toString().trim().isNotEmpty) {
        return item[k].toString();
      }
    }
    return "";
  }

  List<Map<String, dynamic>> _search(
      List<Map<String, dynamic>> src, String q,
      {required List<String> ids, required List<String> names}) {
    final l = q.toLowerCase();
    return src.where((e) {
      return _pick(e, ids).toLowerCase().contains(l) ||
          _pick(e, names).toLowerCase().contains(l);
    }).toList();
  }

  Future<void> _addImage() async {
    final XFile? f =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);

    if (f != null) {
      setState(() => _images.add(File(f.path)));
    }
  }

  void _removeImage(int index) {
    setState(() => _images.removeAt(index));
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (_images.isEmpty) {
      _showSnack("Please capture at least one image");
      return;
    }
    if (selectedStatus == null) {
      _showSnack("Please select a status");
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final req = http.MultipartRequest(
        "POST",
        Uri.parse("https://microfinsoft.com/wapp/api/mobile/"),
      );

      req.fields.addAll({
        "type": "144",
        "cid": _cid ?? "",
        "lt": ltController.text,
        "ln": lnController.text,
        "device_id": _deviceId ?? "",
        "uid": _uid ?? "",
        "chit_id": chitIdController.text,
        "loan_id": loanIdController.text,
        "name": ledgerNameController.text,
        "mobile": mobileController.text,
        "address": addressController.text,
        "remark": remarkController.text,
        "status": selectedStatus!.toLowerCase(),
        "date": currentDate,
        "time": currentTime,
      });

      req.files.add(await http.MultipartFile.fromPath(
        "selfie",
        _images[0].path,
        filename: path.basename(_images[0].path),
      ));

      if (_images.length > 1) {
        req.files.add(await http.MultipartFile.fromPath(
          "verification",
          _images[1].path,
          filename: path.basename(_images[1].path),
        ));
      }

      final streamed = await req.send();
      final resp = await http.Response.fromStream(streamed);
      final j = _safeJsonDecode(resp.body);

      if (j["status"] == "success") {
        _showSnack("Submitted Successfully");

        /// CLEAR ALL FIELDS + IMAGES BEFORE NAVIGATION
        chitIdController.clear();
        loanIdController.clear();
        ledgerNameController.clear();
        mobileController.clear();
        addressController.clear();
        remarkController.clear();
        selectedStatus = null;
        _images.clear();
        setState(() {});

        if (!mounted) return;

        Navigator.pop(context); // Go to previous screen
        return;
      } else {
        _showSnack(j["message"] ?? "Submission failed");
      }
    } catch (e) {
      _showSnack("Error: $e");
    }

    if (mounted) setState(() => _isSubmitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final bool isTablet = size.width > 600;
    final double fontSize = isTablet ? 18.0 : 14.0;
    final double iconSize = isTablet ? 120.0 : 100.0;
    final double btnH = isTablet ? 55.0 : 48.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Verification",
          style: TextStyle(color: Color(0xff1A237E)),
        ),
        elevation: 1,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          _readonly("Date", currentDate, fontSize),
          _gap(),
          _readonly("Current Time", currentTime, fontSize),
          _gap(),

          // Chit Autocomplete
          // Autocomplete<Map<String, dynamic>>(
          //   optionsBuilder: (tv) {
          //     if (tv.text.isEmpty) return const Iterable.empty();
          //     return _search(
          //       chitList,
          //       tv.text,
          //       ids: ["chit_id", "id"],
          //       names: ["chit_name", "ledger_name"],
          //     );
          //   },
          //   displayStringForOption: (opt) =>
          //       "${_pick(opt, ["chit_id"])} - ${_pick(opt, ["chit_name", "ledger_name"])}",
          //   onSelected: (opt) {
          //     chitIdController.text = _pick(opt, ["chit_id"]);
          //     ledgerNameController.text =
          //         _pick(opt, ["chit_name", "ledger_name"]);
          //     mobileController.text = _pick(opt, ["mobile"]);
          //     addressController.text = _pick(opt, ["address"]);
          //   },
          //   fieldViewBuilder: (_, ctrl, node, __) => TextField(
          //     controller: ctrl,
          //     focusNode: node,
          //     style: TextStyle(fontSize: fontSize),
          //     decoration: _dec("Chit ID / Name"),
          //   ),
          // ),

          _gap(),

          // Loan Autocomplete
          Autocomplete<Map<String, dynamic>>(
            optionsBuilder: (tv) {
              if (tv.text.isEmpty) return const Iterable.empty();
              return _search(
                loanList,
                tv.text,
                ids: ["loan_id"],
                names: ["loan_name", "ledger_name"],
              );
            },
            displayStringForOption: (opt) =>
                "${_pick(opt, ["loan_id"])} - ${_pick(opt, ["loan_name", "ledger_name"])}",
            onSelected: (opt) {
              loanIdController.text = _pick(opt, ["loan_id"]);
              ledgerNameController.text =
                  _pick(opt, ["loan_name", "ledger_name"]);
              mobileController.text = _pick(opt, ["mobile"]);
              addressController.text = _pick(opt, ["address"]);
            },
            fieldViewBuilder: (_, ctrl, node, __) => TextField(
              controller: ctrl,
              focusNode: node,
              style: TextStyle(fontSize: fontSize),
              decoration: _dec("Loan ID / Name"),
            ),
          ),

          _gap(),

          _field("Latitude", ltController, fontSize, readOnly: true),
          _gap(),
          _field("Longitude", lnController, fontSize, readOnly: true),
          _gap(),

          _field("Agent", ledgerNameController, fontSize),
          _gap(),
          _field("Mobile Number", mobileController, fontSize,
              keyboard: TextInputType.phone),
          _gap(),
          _field("Address", addressController, fontSize),
          _gap(),
          _field("Remark", remarkController, fontSize),
          _gap(),

          DropdownButtonFormField<String>(
            decoration: _dec("Status"),
            value: selectedStatus,
            items: ["Pending", "Verified", "Rejected"]
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) {
              setState(() => selectedStatus = v);
            },
          ),

          _gap(1.5),

          const Text(
            "Capture Image for Verification",
            style: TextStyle(
                fontSize: 16,
                color: Color(0xff1A237E),
                fontWeight: FontWeight.w600),
          ),

          _gap(),

          _images.isNotEmpty
              ? SizedBox(
                  height: iconSize + 20.0,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _images.length,
                    itemBuilder: (_, i) => Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              _images[i],
                              width: iconSize,
                              height: iconSize,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 5,
                          right: 18,
                          child: GestureDetector(
                            onTap: () => _removeImage(i),
                            child: const CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.red,
                              child: Icon(Icons.close,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                        )
                      ],
                    ),
                  ),
                )
              : Center(
                  child: Image.asset(
                    "assets/name.png",
                    width: iconSize,
                    height: iconSize,
                  ),
                ),

          _gap(),

          _button("Camera", Icons.camera_alt, _addImage, btnH, fontSize),

          _gap(),

          RichText(
            text: TextSpan(
              text: "+ Additional image optional. You may ",
              style: TextStyle(fontSize: fontSize - 1, color: Colors.black),
              children: [
                TextSpan(
                  text: "click here",
                  style: const TextStyle(
                      color: Colors.blue,
                      decoration: TextDecoration.underline),
                  recognizer: TapGestureRecognizer()..onTap = _addImage,
                )
              ],
            ),
          ),

          _gap(2),

          SizedBox(
            width: double.infinity,
            height: btnH,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xff1A237E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: _isSubmitting
                  ? const CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2)
                  : Text(
                      "SUBMIT",
                      style: TextStyle(
                          fontSize: fontSize + 2,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                    ),
            ),
          )
        ]),
      ),
    );
  }

  Widget _readonly(String label, String value, double fs) {
    return TextFormField(
      initialValue: value,
      readOnly: true,
      style: TextStyle(fontSize: fs),
      decoration: _dec(label),
    );
  }

  Widget _field(String label, TextEditingController c, double fs,
      {bool readOnly = false, TextInputType keyboard = TextInputType.text}) {
    return TextFormField(
      controller: c,
      readOnly: readOnly,
      keyboardType: keyboard,
      style: TextStyle(fontSize: fs),
      decoration: _dec(label),
    );
  }

  Widget _gap([double m = 1]) => SizedBox(height: 14 * m);

  InputDecoration _dec(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black54),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.indigo.shade100, width: 1.1),
        borderRadius: BorderRadius.circular(6),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.indigo, width: 1.3),
      ),
    );
  }

  Widget _button(
      String text, IconData icon, VoidCallback onTap, double h, double fs) {
    return SizedBox(
      height: h,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          text,
          style: TextStyle(
              fontSize: fs + 1,
              color: Colors.white,
              fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xff1A237E),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
