import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GroupAssignScreen extends StatefulWidget {
  const GroupAssignScreen({super.key});

  @override
  State<GroupAssignScreen> createState() => _GroupAssignScreenState();
}

class _GroupAssignScreenState extends State<GroupAssignScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _chitIdController = TextEditingController();
  final _schemeController = TextEditingController();
  final _groupNo1Controller = TextEditingController();
  final _groupNo2Controller = TextEditingController();
  final _ticketNo1Controller = TextEditingController(text: "1"); // Default 1
  final _ticketNo2Controller = TextEditingController();
  final _ticketQtyController = TextEditingController(text: "1"); // Default 1
  final _cdDateController = TextEditingController(
      text:
          "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}"); // Today
  final _tdDateController = TextEditingController(
      text:
          "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}"); // Today

  List<Map<String, dynamic>> subscribers = [];
  List<Map<String, dynamic>> nameSuggestions = [];
  List<Map<String, dynamic>> groupOptions = [];
  String? selectedGroup;

  bool isLoading = true;
  bool isGroupLoading = false;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchSubscribers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _chitIdController.dispose();
    _schemeController.dispose();
    _groupNo1Controller.dispose();
    _groupNo2Controller.dispose();
    _ticketNo1Controller.dispose();
    _ticketNo2Controller.dispose();
    _ticketQtyController.dispose();
    _cdDateController.dispose();
    _tdDateController.dispose();
    super.dispose();
  }

  /// ✅ Fetch Subscribers
  Future<void> _fetchSubscribers() async {
    final cid = await AuthService.getCid() ?? "21472147";
    final deviceId = await AuthService.getDeviceId() ?? "12345";
    final ln = await AuthService.getLn() ?? "123";
    final lt = await AuthService.getLt() ?? "123";

    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
    try {
      final response = await http.post(url, body: {
        "device_id": deviceId,
        "ln": ln,
        "lt": lt,
        "type": "70",
        "cid": cid,
      });

      final data = json.decode(response.body);
      if (data["error"] == false && data["subscriber"]?["data"] != null) {
        final subscriberData = data["subscriber"]["data"] as List<dynamic>;
        setState(() {
          subscribers = subscriberData.map((e) {
            return {
              "uid": e["uid"],
              "chit_id": e["chit_id"]?.toString().trim() ?? "",
              "name": e["name"]?.toString().trim() ?? "",
              "address": e["address"]?.toString().trim() ?? "",
              "mobile":
                  (e["mobile"]?.toString().trim() ?? "").replaceAll(" ", ""),
              "scheme": e["scheme"]?.toString().trim() ?? "",
            };
          }).toList();

          nameSuggestions = subscribers
              .map<Map<String, dynamic>>((e) => {
                    "display": "${e["chit_id"]} - ${e["name"]}",
                    "name": e["name"],
                    "chit_id": e["chit_id"],
                  })
              .toList();

          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("❌ Error fetching subscribers: $e");
      setState(() => isLoading = false);
    }
  }

  void _fillSubscriberDetails(String selectedName) {
    final subscriber = subscribers.firstWhere(
      (e) => e["name"].toString().toLowerCase() == selectedName.toLowerCase(),
      orElse: () => {},
    );
    if (subscriber.isNotEmpty) {
      _phoneController.text = subscriber["mobile"] ?? '';
      _addressController.text = subscriber["address"] ?? '';
      _chitIdController.text = subscriber["chit_id"] ?? '';
      _schemeController.text = subscriber["scheme"] ?? '';
      _fetchGroups(subscriber["scheme"] ?? "");
    } else {
      _clearForm();
    }
  }

  void _clearForm() {
    _phoneController.clear();
    _addressController.clear();
    _chitIdController.clear();
    _schemeController.clear();
    setState(() {
      groupOptions = [];
      selectedGroup = null;
    });
  }

  /// ✅ Fetch Groups
  Future<void> _fetchGroups(String scheme) async {
    setState(() {
      isGroupLoading = true;
      groupOptions = [];
      selectedGroup = null;
    });

    final cid = await AuthService.getCid() ?? "21472147";
    final deviceId = await AuthService.getDeviceId() ?? "12345";
    final ln = await AuthService.getLn() ?? "123";
    final lt = await AuthService.getLt() ?? "123";

    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
    try {
      final response = await http.post(url, body: {
        "cid": cid,
        "device_id": deviceId,
        "ln": ln,
        "lt": lt,
        "type": "93",
        "ch_type": scheme,
      });

      final data = json.decode(response.body);
      if (data["error"] == false && data["groups"]?["data"] != null) {
        final groupData = data["groups"]["data"] as List<dynamic>;
        setState(() {
          groupOptions = groupData.map((e) {
            return {"value": e["value"] ?? "", "label": e["label"] ?? ""};
          }).toList();
          isGroupLoading = false;
        });
      } else {
        setState(() => isGroupLoading = false);
      }
    } catch (e) {
      debugPrint("❌ Error fetching groups: $e");
      setState(() => isGroupLoading = false);
    }
  }

  /// ✅ Save Group Assign
  Future<void> _saveGroupAssign() async {
    if (selectedGroup == null || selectedGroup!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please select a group!"),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => isSaving = true);

    final cid = await AuthService.getCid() ?? "21472147";
    final deviceId = await AuthService.getDeviceId() ?? "12345";
    final ln = await AuthService.getLn() ?? "123";
    final lt = await AuthService.getLt() ?? "123";

    final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
    final bodyData = {
      "device_id": deviceId,
      "ln": ln,
      "lt": lt,
      "type": "75",
      "cid": cid,
      "chit_id": _chitIdController.text,
      "grp_id": selectedGroup ?? "",
      "grp_no": _groupNo1Controller.text,
      "t_no": _ticketNo1Controller.text,
      "ticket_no2": _ticketNo2Controller.text,
      "cd": _cdDateController.text,
      "td": _tdDateController.text,
      "atype": "2",
      "sub_name": _nameController.text,
      "mobile": _phoneController.text,
      "address": _addressController.text,
      "ch_type": _schemeController.text,
    };

    try {
      debugPrint("📤 Sending 75 Request Body: $bodyData");

      final response = await http.post(url, body: bodyData);

      debugPrint("📥 75 API Raw Response: ${response.body}");
      final data = json.decode(response.body);

     if (data["status"] == "success") {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
          "${data["message"]}\n📌 Due: ${data["records_created"]["due_records"]}, Ledger: ${data["records_created"]["ledger_records"]}"),
      backgroundColor: Colors.green,
      duration: const Duration(seconds: 2),
    ),
  );

  // ⏳ Wait 2 seconds so user sees the success message, then navigate
  await Future.delayed(const Duration(seconds: 2));

  // 🔙 Go back to Dashboard
  Navigator.of(context).pop();
} else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(data["message"] ?? "Failed to assign group."),
              backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      debugPrint("❌ Error in 75 API: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => isSaving = false);
    }
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      controller.text =
          "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
    }
  }

  Widget _buildTextField({
    required String hintText,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        readOnly: readOnly,
        validator: (value) =>
            value == null || value.isEmpty ? "$hintText cannot be empty" : null,
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.nunito(color: Colors.grey[600], fontSize: 15),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey[300]!)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.deepPurple)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Autocomplete<Map<String, dynamic>>(
        optionsBuilder: (textEditingValue) {
          if (textEditingValue.text.isEmpty || nameSuggestions.isEmpty) {
            return const Iterable<Map<String, dynamic>>.empty();
          }
          return nameSuggestions.where((n) => n["display"]
              .toLowerCase()
              .contains(textEditingValue.text.toLowerCase()));
        },
        displayStringForOption: (option) => option["display"],
        onSelected: (selection) {
          _nameController.text = selection["name"];
          _chitIdController.text = selection["chit_id"];
          _fillSubscriberDetails(selection["name"]);
        },
        fieldViewBuilder:
            (context, fieldController, focusNode, onFieldSubmitted) {
          fieldController.text = _nameController.text;
          return TextFormField(
            controller: fieldController,
            focusNode: focusNode,
            decoration: InputDecoration(
              hintText: "Name",
              hintStyle:
                  GoogleFonts.nunito(color: Colors.grey[600], fontSize: 15),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey[300]!)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey[300]!)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.deepPurple)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
            validator: (value) =>
                value == null || value.isEmpty ? "Name cannot be empty" : null,
          );
        },
      ),
    );
  }

  Widget _buildGroupDropdown() {
    if (isGroupLoading) {
      return const Padding(
          padding: EdgeInsets.all(16), child: CircularProgressIndicator());
    }
    if (groupOptions.isEmpty) return Container();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey[300]!)),
      child: DropdownButtonFormField<String>(
        initialValue: selectedGroup,
        items: groupOptions
            .map((g) =>
                DropdownMenuItem<String>(value: g["value"], child: Text(g["label"])))
            .toList(),
        onChanged: (val) {
          setState(() {
            selectedGroup = val;
            _groupNo1Controller.text = val ?? "";
          });
        },
        decoration: const InputDecoration(
            border: InputBorder.none, hintText: "Select Group"),
        validator: (value) =>
            value == null || value.isEmpty ? "Group cannot be empty" : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF1A237E)),
            onPressed: () => Navigator.of(context).pop()),
        title: Text('Group assign',
            style: GoogleFonts.nunito(
                color: const Color(0xFF1A237E),
                fontSize: 22,
                fontWeight: FontWeight.w600)),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 12),
              _buildNameField(),
              _buildTextField(
                  hintText: "Phone",
                  controller: _phoneController,
                  keyboardType: TextInputType.phone),
              _buildTextField(
                  hintText: "Address",
                  controller: _addressController,
                  maxLines: 3),
              _buildTextField(hintText: "Chit ID", controller: _chitIdController),
              _buildTextField(hintText: "Scheme", controller: _schemeController),
              _buildGroupDropdown(),
              _buildTextField(
                  hintText: "Group No", controller: _groupNo1Controller, keyboardType: TextInputType.number
                  ),
              _buildTextField(
                  hintText: "Ticket No", controller: _ticketNo1Controller, keyboardType: TextInputType.number),
              _buildTextField(
                  hintText: "Ticket QTY",
                  controller: _ticketQtyController,
                  keyboardType: TextInputType.number),
              GestureDetector(
                  onTap: () => _selectDate(context, _cdDateController),
                  child: AbsorbPointer(
                      child: _buildTextField(
                          hintText: "CD Date",
                          controller: _cdDateController,
                          readOnly: true))),
              GestureDetector(
                  onTap: () => _selectDate(context, _tdDateController),
                  child: AbsorbPointer(
                      child: _buildTextField(
                          hintText: "TD Date",
                          controller: _tdDateController,
                          readOnly: true))),
              const SizedBox(height: 30),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          if (_formKey.currentState!.validate()) {
                            _saveGroupAssign();
                          }
                        },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0),
                  child: isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text('Save',
                          style: GoogleFonts.nunito(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
