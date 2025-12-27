import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/Goldloan/goldloan2_details.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class GoldDetailsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;

  const GoldDetailsScreen({super.key, this.leadId, this.customerMobile});

  @override
  State<GoldDetailsScreen> createState() => _GoldDetailsScreenState();
}

class _GoldDetailsScreenState extends State<GoldDetailsScreen> {
  bool goldTypeExpanded = false;
  bool purityExpanded = false;

  String selectedGoldType = "Select Gold Type";
  String selectedPurity = "Gold Purity";
  String hallmark = "Yes";

  // Controllers for text fields
  final TextEditingController noOfItemsController = TextEditingController();
  final TextEditingController grossWeightController = TextEditingController();
  final TextEditingController netWeightController = TextEditingController();
  final TextEditingController stoneWeightController = TextEditingController();

  // Store IDs along with names
  List<Map<String, dynamic>> goldTypes = [];
  List<Map<String, dynamic>> purityList = [];

  String? selectedGoldTypeId;
  String? selectedPurityId;

  // Loading states
  bool isLoadingGoldTypes = false;
  bool isLoadingPurity = false;

  // Variables to store values from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;

  @override
  void initState() {
    super.initState();
    loadSharedPreferences();

    grossWeightController.addListener(calculateNetWeight);
    stoneWeightController.addListener(calculateNetWeight);
  }

  void calculateNetWeight() {
    final gross = double.tryParse(grossWeightController.text) ?? 0;
    final stone = double.tryParse(stoneWeightController.text) ?? 0;

    final net = gross - stone;

    netWeightController.text = net > 0 ? net.toStringAsFixed(2) : "0";
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      setState(() {
        cid = prefs.get('cid')?.toString() ?? '2147219947';
        ln = prefs.get('ln')?.toString() ?? '13';
        lt = prefs.get('lt')?.toString() ?? '278';
        deviceId = prefs.get('device_id')?.toString() ?? '9292';
        uid = prefs.get('uid')?.toString() ?? '690';
      });

      fetchGoldTypes();
      fetchGoldPurity();
    } catch (e) {
      print('Error loading SharedPreferences: $e');

      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '690';
      });

      fetchGoldTypes();
      fetchGoldPurity();
    }
  }

  Future<void> fetchGoldTypes() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      print('Missing required parameters from SharedPreferences');
      return;
    }

    setState(() {
      isLoadingGoldTypes = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '157', // Gold Type API
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Gold Types API Response: $data');

        if (data['error'] == false) {
          final List<dynamic> list = data['data']['list'];
          final fetchedOptions = list.map<Map<String, dynamic>>((item) {
            return {
              'id': item['id'].toString(),
              'name': item['name'].toString(),
            };
          }).toList();

          setState(() {
            goldTypes = fetchedOptions;
          });
        } else {
          print('Gold Types API returned error: ${data['error_msg']}');
        }
      } else {
        print(
          'Gold Types API request failed with status: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error fetching gold types: $e');
    } finally {
      setState(() {
        isLoadingGoldTypes = false;
      });
    }
  }

  Future<void> fetchGoldPurity() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      print('Missing required parameters from SharedPreferences');
      return;
    }

    setState(() {
      isLoadingPurity = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '158', // Gold Purity API
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Gold Purity API Response: $data');

        if (data['error'] == false) {
          final List<dynamic> list = data['data']['list'];
          final fetchedOptions = list.map<Map<String, dynamic>>((item) {
            return {
              'id': item['id'].toString(),
              'name': item['name'].toString(),
            };
          }).toList();

          setState(() {
            purityList = fetchedOptions;
          });
        } else {
          print('Gold Purity API returned error: ${data['error_msg']}');
        }
      } else {
        print(
          'Gold Purity API request failed with status: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error fetching gold purity: $e');
    } finally {
      setState(() {
        isLoadingPurity = false;
      });
    }
  }

  void navigateToNextScreen() {
    // Validate required fields
    if (selectedGoldType == "Select Gold Type" || selectedGoldTypeId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please select gold type')));
      return;
    }

    if (selectedPurity == "Gold Purity" || selectedPurityId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Please select gold purity')));
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GoldLoanDetailsScreen(
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          cid: cid,
          uid: uid,
          deviceId: deviceId,
          ln: ln,
          lt: lt,
          goldTypeId: selectedGoldTypeId!,
          goldTypeName: selectedGoldType,
          noOfItems: noOfItemsController.text,
          grossWeight: grossWeightController.text,
          stoneWeight: stoneWeightController.text,
          netWeight: netWeightController.text,
          purityId: selectedPurityId!,
          purityName: selectedPurity,
          hallmark: hallmark,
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

    Widget label(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.006)),
        child: Text(
          text,
          style: TextStyle(fontSize: sp(0.034), fontWeight: FontWeight.bold),
        ),
      );
    }

    InputDecoration inputDecoration() {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.016),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: purple, width: 1.2),
        ),
      );
    }

    // ---------- CUSTOM DROPDOWN ----------
    Widget expandableDropdown({
      required String value,
      required bool expanded,
      required List<Map<String, dynamic>> items,
      required bool isLoading,
      required VoidCallback onTap,
      required Function(String id, String name) onSelect,
    }) {
      return Column(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: w(0.04),
                vertical: h(0.016),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: purple),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (isLoading)
                    Row(
                      children: [
                        Text(
                          "Loading...",
                          style: TextStyle(
                            fontSize: sp(0.034),
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(width: w(0.02)),
                        SizedBox(
                          width: w(0.04),
                          height: w(0.04),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: purple,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: sp(0.034),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: w(0.06),
                    color: isLoading ? Colors.grey : Colors.black,
                  ),
                ],
              ),
            ),
          ),

          if (expanded && !isLoading) ...[
            SizedBox(height: h(0.01)),
            ...items.map(
              (item) => GestureDetector(
                onTap: () => onSelect(item['id']!, item['name']!),
                child: Container(
                  width: double.infinity,
                  margin: EdgeInsets.only(bottom: h(0.01)),
                  padding: EdgeInsets.symmetric(
                    horizontal: w(0.04),
                    vertical: h(0.016),
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: purple),
                  ),
                  child: Text(
                    item['name']!,
                    style: TextStyle(
                      fontSize: sp(0.034),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: w(0.055), color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Gold Loan",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(w(0.055), h(0.02), w(0.055), h(0.12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              child: Text(
                "Gold Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.038),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.02)),

            expandableDropdown(
              value: selectedGoldType,
              expanded: goldTypeExpanded,
              items: goldTypes,
              isLoading: isLoadingGoldTypes,
              onTap: () {
                if (!isLoadingGoldTypes) {
                  setState(() => goldTypeExpanded = !goldTypeExpanded);
                }
              },
              onSelect: (id, name) {
                setState(() {
                  selectedGoldType = name;
                  selectedGoldTypeId = id;
                  goldTypeExpanded = false;
                });
              },
            ),

            SizedBox(height: h(0.012)),

            label("Number Of Items:"),
            TextField(
              controller: noOfItemsController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Gross Weight (Grams):"),
            TextField(
              controller: grossWeightController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Stone Weight (Grams):"),
            TextField(
              controller: stoneWeightController,
              keyboardType: TextInputType.number,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Net Weight (Grams):"),
            TextField(
              controller: netWeightController,
              keyboardType: TextInputType.number,
              readOnly: true,
              decoration: inputDecoration().copyWith(
                fillColor: Colors.grey.shade100,
                filled: true,
              ),
            ),

            SizedBox(height: h(0.014)),

            expandableDropdown(
              value: selectedPurity,
              expanded: purityExpanded,
              items: purityList,
              isLoading: isLoadingPurity,
              onTap: () {
                if (!isLoadingPurity) {
                  setState(() => purityExpanded = !purityExpanded);
                }
              },
              onSelect: (id, name) {
                setState(() {
                  selectedPurity = name;
                  selectedPurityId = id;
                  purityExpanded = false;
                });
              },
            ),

            SizedBox(height: h(0.02)),

            label("Hallmark:"),
            Row(
              children: [
                Radio<String>(
                  value: "Yes",
                  groupValue: hallmark,
                  activeColor: purple,
                  onChanged: (v) => setState(() => hallmark = v!),
                ),
                const Text("Yes"),
                SizedBox(width: w(0.1)),
                Radio<String>(
                  value: "No",
                  groupValue: hallmark,
                  activeColor: purple,
                  onChanged: (v) => setState(() => hallmark = v!),
                ),
                const Text("No"),
              ],
            ),
          ],
        ),
      ),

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
            onPressed: navigateToNextScreen,
            child: Text(
              "SAVE & NEXT",
              style: TextStyle(
                fontSize: sp(0.039),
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
