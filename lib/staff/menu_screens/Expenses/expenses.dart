// lib/staff/expense_screen.dart
import 'dart:io';
import 'dart:convert';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

// ------------------ Expense Model ------------------
class ExpenseOption {
  final String value;
  final String label;

  ExpenseOption({required this.value, required this.label});

  factory ExpenseOption.fromJson(Map<String, dynamic> json) {
    return ExpenseOption(
      value: json['value'].toString(),
      label: json['label'].toString(),
    );
  }
}

// ------------------ PayType Model ------------------
class PayTypeOption {
  final String id;
  final String name;

  PayTypeOption({required this.id, required this.name});

  factory PayTypeOption.fromJson(Map<String, dynamic> json) {
    return PayTypeOption(
      id: json['id'].toString(),
      name: json['name'].toString(),
    );
  }
}

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  late String todayDate;

  // Controllers
  final TextEditingController expenseController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  String? payTypeId; // store numeric value
  File? image1;

  // SharedPreferences values
  String? cid, deviceId, uName;
  int? uid;
  String? lt, ln;

  bool _isLoading = false;

  // Expense dropdown list
  List<ExpenseOption> expenseSuggestions = [];
  ExpenseOption? selectedExpense;

  // PayType dropdown list
  List<PayTypeOption> payTypeOptions = [];
  PayTypeOption? selectedPayType;

  @override
  void initState() {
    super.initState();
    todayDate = DateFormat('dd-MM-yyyy').format(DateTime.now());
    _loadSharedPrefs();
  }

  Future<void> _loadSharedPrefs() async {
    try {
      cid = await AuthService.getCid();
      deviceId = await AuthService.getDeviceId();
      uid = (await AuthService.getUid()) as int?;
      uName = (await AuthService.getUserData())?['name'] ?? '';
      lt = await AuthService.getLt();
      ln = await AuthService.getLn();

      if (uid == null || cid == null || cid!.isEmpty || deviceId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("⚠️ Login data not found! Please login again."),
            ),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        }
      } else {
        _fetchExpenseSuggestions();
        _fetchPayTypes();
      }
    } catch (e) {
      debugPrint("Error loading shared prefs: $e");
    }
  }

  // -------- Fetch Expense Suggestions API --------
  Future<void> _fetchExpenseSuggestions() async {
    try {
      final uri = Uri.parse("https://microfinsoft.com/wapp/api/mobile/");
      final response = await http.post(uri, body: {
        "cid": cid ?? "",
        "lt": lt ?? "",
        "ln": ln ?? "",
        "device_id": deviceId ?? "",
        "type": "141",
        "uid": uid?.toString() ?? "",
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["error"] == false && data["dropdown"] != null) {
          setState(() {
            expenseSuggestions = (data["dropdown"] as List)
                .map((e) => ExpenseOption.fromJson(e as Map<String, dynamic>))
                .toList();
          });
        }
      }
    } catch (e) {
      debugPrint("❌ Error fetching expense suggestions: $e");
    }
  }

  // -------- Fetch PayType API --------
Future<void> _fetchPayTypes() async {
  try {
    final uri = Uri.parse("https://microfinsoft.com/wapp/api/mobile/");
    final response = await http.post(uri, body: {
      "cid": cid ?? "",
      "lt": lt ?? "",
      "ln": ln ?? "",
      "device_id": deviceId ?? "",
      "type": "116",
    });

    debugPrint("📥 PayType response: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data["error"] == false &&
          data["subscriber"] != null &&
          data["subscriber"]["data"] != null) {

        final List list = data["subscriber"]["data"];

        setState(() {
          payTypeOptions =
              list.map((e) => PayTypeOption.fromJson(e)).toList();
        });
      } else {
        debugPrint("❌ PayType data missing");
      }
    } else {
      debugPrint("❌ PayType API failed: ${response.statusCode}");
    }
  } catch (e) {
    debugPrint("❌ Error fetching pay types: $e");
  }
}



  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        image1 = File(pickedFile.path);
      });
    }
  }

  /// Resolve typed text into selectedExpense
  void _resolveSelectedExpenseFromText(String text) {
    final txt = text.trim();
    if (txt.isEmpty) {
      selectedExpense = null;
      return;
    }

    try {
      final parts = txt.split(RegExp(r'\s*-\s*'));
      if (parts.length == 2) {
        final idPart = parts[0];
        final match = expenseSuggestions.firstWhere((e) => e.value == idPart);
        selectedExpense = match;
        return;
      }

      final byVal =
          expenseSuggestions.firstWhere((e) => e.value == txt, orElse: () => throw 'notfound');
      selectedExpense = byVal;
    } catch (_) {
      selectedExpense = null;
    }
  }

  // -------- Submit Expense --------
  Future<void> _submitExpense() async {
    _resolveSelectedExpenseFromText(expenseController.text);

    if (cid == null ||
        cid!.isEmpty ||
        uName == null ||
        uName!.isEmpty ||
        deviceId == null ||
        uid == null ||
        selectedPayType == null ||
        amountController.text.isEmpty ||
        (selectedExpense == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("⚠️ Please fill all required fields and select an expense & pay type."),
        ),
      );
      return;
    }

    if (image1 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⚠️ Please select an image for the expense receipt.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    final uri = Uri.parse("https://microfinsoft.com/wapp/api/mobile/");
    final request = http.MultipartRequest('POST', uri);

    request.fields['cid'] = cid!;
    request.fields['lt'] = lt ?? '';
    request.fields['ln'] = ln ?? '';
    request.fields['device_id'] = deviceId!;
    request.fields['type'] = "142";
    request.fields['u_name'] = selectedExpense!.value; // expense id
    request.fields['p_type'] = selectedPayType!.id; // pay type id
    request.fields['amount'] = amountController.text;
    request.fields['uid'] = uid.toString();
    request.fields['date'] = todayDate; // ✅ pass current date to backend

    try {
      final filePart = await http.MultipartFile.fromPath('exp_url', image1!.path);
      request.files.add(filePart);
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Failed to prepare file: $e")),
        );
      }
      return;
    }

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint("📥 Status code: ${response.statusCode}");
      debugPrint("📥 Raw response: ${response.body}");

      if (response.statusCode == 200) {
        String message = "✅ Expense submitted successfully";
        try {
          final responseJson = jsonDecode(response.body);
          if (responseJson['status'] == 'error') {
            message = "❌ API Error: ${responseJson['message']}";
          }
        } catch (_) {}

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        }

        // reset form
        expenseController.clear();
        amountController.clear();
        setState(() {
          selectedExpense = null;
          selectedPayType = null;
          payTypeId = null;
          image1 = null;
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("❌ Server Error: ${response.statusCode}")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("❌ Connection Error: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
        elevation: 2,
        shadowColor: Colors.indigo,
        leading: const BackButton(color: Color(0xff1A237E)),
        title: Text(
          "Expense",
          style: GoogleFonts.nunito(color: const Color(0xff1A237E)),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.06,
          vertical: height * 0.02,
        ),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                todayDate,
                style: GoogleFonts.nunito(
                  fontSize: width * 0.045,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xff1A237E),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Expense Autocomplete
            Autocomplete<ExpenseOption>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return expenseSuggestions;
                }
                return expenseSuggestions.where((option) =>
                    option.label.toLowerCase().contains(textEditingValue.text.toLowerCase()) ||
                    option.value.contains(textEditingValue.text));
              },
              displayStringForOption: (ExpenseOption option) =>
                  "${option.value} - ${option.label}",
              onSelected: (ExpenseOption selection) {
                setState(() {
                  selectedExpense = selection;
                  expenseController.text = "${selection.value} - ${selection.label}";
                });
              },
              fieldViewBuilder: (context, fieldTextEditingController, focusNode, onEditingComplete) {
                if (fieldTextEditingController.text != expenseController.text) {
                  fieldTextEditingController.text = expenseController.text;
                  fieldTextEditingController.selection = TextSelection.fromPosition(
                      TextPosition(offset: fieldTextEditingController.text.length));
                }

                return TextField(
                  controller: fieldTextEditingController,
                  focusNode: focusNode,
                  onEditingComplete: onEditingComplete,
                  decoration: InputDecoration(
                    labelText: "Expense",
                    labelStyle: GoogleFonts.nunito(color: const Color(0xff1A237E)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (val) {
                    expenseController.text = val;
                    setState(() => selectedExpense = null);
                  },
                );
              },
            ),

            const SizedBox(height: 10),

            // Amount
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Amount",
                labelStyle: GoogleFonts.nunito(color: const Color(0xff1A237E)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 10),

            // Pay Type Dropdown (from API)
            DropdownButtonFormField<PayTypeOption>(
              initialValue: selectedPayType,
              decoration: InputDecoration(
                labelText: "Pay Type",
                labelStyle: GoogleFonts.nunito(color: const Color(0xff1A237E)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              items: payTypeOptions.map((e) {
                return DropdownMenuItem<PayTypeOption>(
                  value: e,
                  child: Text("${e.id} - ${e.name}",
                      style: GoogleFonts.nunito(color: const Color(0xff1A237E))));

              }).toList(),
              onChanged: (val) {
                setState(() {
                  selectedPayType = val;
                  payTypeId = val?.id;
                });
              },
            ),

            const SizedBox(height: 10),

            // Image Upload
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: height * 0.12,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: image1 == null
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.image, color: Colors.grey),
                            const SizedBox(width: 8),
                            Text("Upload Receipt", style: GoogleFonts.nunito()),
                          ],
                        )
                      : Image.file(image1!, fit: BoxFit.cover),
                ),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: 150,
              height: 45,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: _isLoading ? null : _submitExpense,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("Submit",
                        style: GoogleFonts.nunito(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    expenseController.dispose();
    amountController.dispose();
    super.dispose();
  }
}