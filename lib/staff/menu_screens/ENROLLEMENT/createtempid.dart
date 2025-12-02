import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AuthService {
  // Replace these with SharedPreferences values from login API later
  static Future<String?> getLt() async => '12345';
  static Future<String?> getLn() async => '12345';
  static Future<String?> getDeviceId() async => '1234';
  static Future<String?> getCid() async => '21472147';
  static Future<int?> getUid() async => 128;
  static Future<String?> getLedId() async => '1001';
}

class CreateTempIDScreen extends StatefulWidget {
  const CreateTempIDScreen({super.key});

  @override
  State<CreateTempIDScreen> createState() => _CreateTempIDScreenState();
}

class _CreateTempIDScreenState extends State<CreateTempIDScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _clNoController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String? _agent1Value;
  String? _schemeValue;
  String? _colType;

  List<Map<String, dynamic>> subscribers = [];
  List<Map<String, dynamic>> agents = [];
  List<Map<String, dynamic>> schemes = [];
  List<Map<String, dynamic>> collectionTypes = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDropdowns();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clNoController.dispose();
    _mobileController.dispose();
    _dateController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  /// Fetch all dropdown data (subscriber, scheme, agent, collection type)
  Future<void> fetchDropdowns() async {
    await Future.wait([
      fetchSubscribers(),
      fetchSchemes(),
      fetchAgents(),
      fetchCollectionTypes(),
    ]);
    setState(() => isLoading = false);
  }

  /// Fetch Subscribers (type 79)
  Future<void> fetchSubscribers() async {
    try {
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final cid = await AuthService.getCid() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final params = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'type': '79',
        'uid': uid,
      };

      final uri = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final response = await http.post(uri, body: params);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['error'] == false &&
            jsonResponse['subscriber']?['data'] != null) {
          setState(() {
            subscribers =
                List<Map<String, dynamic>>.from(jsonResponse['subscriber']['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Subscribers API Error: $e");
    }
  }

  /// Fetch Schemes (type 90)
  Future<void> fetchSchemes() async {
    try {
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final cid = await AuthService.getCid() ?? '';
      final ledId = await AuthService.getLedId() ?? '';

      final params = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'led_id': ledId,
        'type': '90',
      };

      final uri = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final response = await http.post(uri, body: params);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['error'] == false &&
            jsonResponse['scheme']?['data'] != null) {
          setState(() {
            schemes = List<Map<String, dynamic>>.from(jsonResponse['scheme']['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Schemes API Error: $e");
    }
  }

  /// Fetch Agents (type 91)
  Future<void> fetchAgents() async {
    try {
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final cid = await AuthService.getCid() ?? '';
      final ledId = await AuthService.getLedId() ?? '';

      final params = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'led_id': ledId,
        'type': '91',
      };

      final uri = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final response = await http.post(uri, body: params);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['error'] == false &&
            jsonResponse['agent']?['data'] != null) {
          setState(() {
            agents = List<Map<String, dynamic>>.from(jsonResponse['agent']['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("Agents API Error: $e");
    }
  }

  /// Fetch Collection Types (type 92)
  Future<void> fetchCollectionTypes() async {
    try {
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final cid = await AuthService.getCid() ?? '';

      final params = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'type': '92',
      };

      final uri = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final response = await http.post(uri, body: params);

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['error'] == false &&
            jsonResponse['collection_type']?['data'] != null) {
          setState(() {
            collectionTypes = List<Map<String, dynamic>>.from(
                jsonResponse['collection_type']['data']);
          });
        }
      }
    } catch (e) {
      debugPrint("CollectionTypes API Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Create Temp ID / Chit ID",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.05,
                vertical: height * 0.02,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Create Temp ID Information",
                      style: GoogleFonts.nunito(
                        fontSize: width * 0.045,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: height * 0.02),

                    /// Subscriber Autocomplete
                    Autocomplete<String>(
                      optionsMaxHeight: 200,
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text.isEmpty ||
                            subscribers.isEmpty) {
                          return const Iterable<String>.empty();
                        }
                        return subscribers
                            .where((map) => map['label']
                                .toString()
                                .toLowerCase()
                                .contains(textEditingValue.text.toLowerCase()))
                            .take(5)
                            .map((map) =>
                                '${map['value']}-${map['label']} (${map['mobile']})');
                      },
                      fieldViewBuilder:
                          (context, controller, focusNode, onFieldSubmitted) {
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: "Name",
                            labelStyle: GoogleFonts.nunito(color: Colors.black),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onFieldSubmitted: (value) => onFieldSubmitted(),
                        );
                      },
                      onSelected: (String selection) {
                        final selectedValue = selection.split('-')[0];
                        final selected = subscribers.firstWhere(
                          (map) => map['value'].toString() == selectedValue,
                          orElse: () => {},
                        );
                        setState(() {
                          _nameController.text = selected['label'] ?? '';
                          _addressController.text = selected['address'] ?? '';
                          _mobileController.text = selected['mobile'] ?? '';
                        });
                      },
                    ),
                    SizedBox(height: height * 0.015),

                    _buildTextField("CL No", width,
                        controller: _clNoController),
                    SizedBox(height: height * 0.015),
                    _buildTextField("Enter Mobile Number*", width,
                        controller: _mobileController,
                        keyboardType: TextInputType.phone),
                    SizedBox(height: height * 0.015),

                    /// Scheme Dropdown
                    _buildDropdown(
                      "Scheme / Value",
                      schemes
                          .map((s) => '${s['value']}-${s['label']}')
                          .toList(),
                      width,
                      value: _schemeValue,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _schemeValue = val.split('-')[0]);
                        }
                      },
                    ),
                    SizedBox(height: height * 0.015),

                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (pickedDate != null) {
                          setState(() {
                            _dateController.text =
                                DateFormat("dd/MM/yyyy").format(pickedDate);
                          });
                        }
                      },
                      decoration: InputDecoration(
                        labelText: "Joining Date",
                        labelStyle: GoogleFonts.nunito(color: Colors.black),
                        suffixIcon: const Icon(Icons.calendar_month,
                            color: Color(0xff1A237E)),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    SizedBox(height: height * 0.015),
                    _buildTextField("Address", width,
                        controller: _addressController, maxLines: 2),
                    SizedBox(height: height * 0.015),

                    /// Agent 1
                    _buildDropdown(
                      "Agent",
                      agents
                          .map((a) => '${a['value']}-${a['label']}')
                          .toList(),
                      width,
                      value: _agent1Value,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _agent1Value = val.split('-')[0]);
                        }
                      },
                    ),
                    SizedBox(height: height * 0.015),

                    /// Collection Type (from API 92)
                    _buildDropdown(
                      "Collection Type",
                      collectionTypes
                          .map((c) => '${c['value']}-${c['label']}')
                          .toList(),
                      width,
                      value: _colType,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _colType = val.split('-')[0]);
                        }
                      },
                    ),
                    SizedBox(height: height * 0.04),

                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        width: 130,
                        height: 40,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          onPressed: _saveTempId,
                          child: Text(
                            "Save",
                            style: GoogleFonts.nunito(
                                color: Colors.white, fontSize: 16),
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(String label, double width,
      {required TextEditingController controller,
      TextInputType keyboardType = TextInputType.text,
      int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.nunito(color: Colors.black),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      validator: (value) {
        if (label.contains('*') && (value == null || value.isEmpty)) {
          return "This field is required";
        }
        return null;
      },
    );
  }

  Widget _buildDropdown(String label, List<String> items, double width,
      {String? value, required ValueChanged<String?> onChanged}) {
    return DropdownButtonFormField<String>(
      initialValue: (value != null && items.any((e) => e.startsWith(value)))
          ? items.firstWhere((e) => e.startsWith(value))
          : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.nunito(color: const Color(0xff1A237E)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      menuMaxHeight: 200,
      items: items
          .map((item) => DropdownMenuItem(
                value: item,
                child: Text(
                  item,
                  style: GoogleFonts.nunito(color: const Color(0xff1A237E)),
                ),
              ))
          .toList(),
      onChanged: onChanged,
    );
  }

  Future<void> _saveTempId() async {
    if (_formKey.currentState!.validate()) {
      final lt = await AuthService.getLt() ?? '';
      final ln = await AuthService.getLn() ?? '';
      final deviceId = await AuthService.getDeviceId() ?? '';
      final cid = await AuthService.getCid() ?? '';
      final uid = (await AuthService.getUid())?.toString() ?? '';

      final params = {
        'lt': lt,
        'ln': ln,
        'device_id': deviceId,
        'cid': cid,
        'type': '69',
        'uid': uid,
        'name': _nameController.text,
        'chit_no': _clNoController.text,
        'mobile': _mobileController.text,
        'ch_type': _schemeValue ?? '',
        'date': _dateController.text,
        'address': _addressController.text,
        'agent': _agent1Value ?? '',
        'col_type': _colType ?? '',
      };

      final uri = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');

      try {
        final response = await http.post(uri, body: params);
          debugPrint("SaveTempID API Response: ${response.body}");
        final jsonResponse = jsonDecode(response.body);

        if (jsonResponse['error'] == false) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('temp_id_response', response.body);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Temp ID saved successfully")),
            );
          }
        } else {
          debugPrint('Error: ${jsonResponse['error_msg']}');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(jsonResponse['error_msg'] ?? "Error")),
            );
          }
        }
      } catch (e) {
        debugPrint('Save API Error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Something went wrong!")),
          );
        }
      }
    }
  }
}
