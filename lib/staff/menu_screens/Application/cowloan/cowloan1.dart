import 'package:flutter/material.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/Application/cowloan/cowloan2.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class FarmDetailsScreen extends StatefulWidget {
  final String? leadId;
  final String? customerMobile;
  final String? customerName;
  final String? customerId;
  
  const FarmDetailsScreen({
    super.key, 
    this.leadId, 
    this.customerMobile,
    this.customerName,
    this.customerId, String? cid, String? uid,
  });

  @override
  State<FarmDetailsScreen> createState() => _FarmDetailsScreenState();
}

class _FarmDetailsScreenState extends State<FarmDetailsScreen> {
  // Controllers for text fields
  final TextEditingController farmNameController = TextEditingController();
  final TextEditingController registrationNoController = TextEditingController();
  final TextEditingController numberOfCowsController = TextEditingController();
  final TextEditingController cowBreedController = TextEditingController();
  final TextEditingController annualIncomeController = TextEditingController();
  final TextEditingController farmLocationController = TextEditingController();
  final TextEditingController experienceController = TextEditingController();
  
  // Dropdown states
  String selectedLandType = "Land Type";
  String selectedWaterSource = "Water Source";
  String selectedFodderAvailability = "Fodder Availability";
  String selectedVeterinaryFacility = "Veterinary Facility Access";
  
  // Store IDs along with names
  List<Map<String, dynamic>> landTypeOptions = [];
  List<Map<String, dynamic>> waterSourceOptions = [];
  List<Map<String, dynamic>> fodderAvailabilityOptions = [
    {"id": "1", "name": "Own"},
    {"id": "2", "name": "Purchased"},
  ];
  List<Map<String, dynamic>> veterinaryFacilityOptions = [];
  
  // Selected IDs
  String? selectedLandTypeId;
  String? selectedWaterSourceId;
  String? selectedFodderAvailabilityId = "1"; // Default to "Own"
  String? selectedVeterinaryFacilityId;
  
  // Loading states
  bool isLoadingLandTypes = false;
  bool isLoadingWaterSources = false;
  bool isLoadingVeterinaryFacility = false;
  
  // Variables to store values from SharedPreferences
  String? cid;
  String? ln;
  String? lt;
  String? deviceId;
  String? uid;

  @override
  void initState() {
    super.initState();
    // Load data from SharedPreferences and fetch dropdowns
    loadSharedPreferences();
  }

  Future<void> loadSharedPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      setState(() {
        cid = prefs.getString('cid') ?? '21472147';
        ln = prefs.getString('ln') ?? '13';
        lt = prefs.getString('lt') ?? '278';
        deviceId = prefs.getString('device_id') ?? '9292';
        uid = prefs.getString('uid') ?? '122';
      });
      
      // Now fetch all dropdowns with the loaded values
      fetchLandTypes();
      fetchWaterSources();
      fetchVeterinaryFacilityOptions();
    } catch (e) {
      print('Error loading SharedPreferences: $e');
      setState(() {
        cid = '21472147';
        ln = '13';
        lt = '278';
        deviceId = '9292';
        uid = '122';
      });
      fetchLandTypes();
      fetchWaterSources();
      fetchVeterinaryFacilityOptions();
    }
  }

  Future<void> fetchLandTypes() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      print('Missing required parameters from SharedPreferences');
      return;
    }

    setState(() {
      isLoadingLandTypes = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '150', // Land Type API
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false) {
          final List<dynamic> list = data['data']['list'];
          final fetchedOptions = list.map<Map<String, dynamic>>((item) {
            return {
              'id': item['id'].toString(),
              'name': item['name'].toString(),
            };
          }).toList();

          setState(() {
            landTypeOptions = fetchedOptions;
          });
        }
      }
    } catch (e) {
      print('Error fetching land types: $e');
    } finally {
      setState(() {
        isLoadingLandTypes = false;
      });
    }
  }

  Future<void> fetchWaterSources() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      print('Missing required parameters from SharedPreferences');
      return;
    }

    setState(() {
      isLoadingWaterSources = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '151', // Water Source API
          'ln': ln!,
          'lt': lt!, 
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false) {
          final List<dynamic> list = data['data']['list'];
          final fetchedOptions = list.map<Map<String, dynamic>>((item) {
            return {
              'id': item['id'].toString(),
              'name': item['name'].toString(),
            };
          }).toList();

          setState(() {
            waterSourceOptions = fetchedOptions;
          });
        }
      }
    } catch (e) {
      print('Error fetching water sources: $e');
    } finally {
      setState(() {
        isLoadingWaterSources = false;
      });
    }
  }

  Future<void> fetchVeterinaryFacilityOptions() async {
    if (cid == null || ln == null || lt == null || deviceId == null) {
      print('Missing required parameters from SharedPreferences');
      return;
    }

    setState(() {
      isLoadingVeterinaryFacility = true;
    });

    try {
      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      final response = await http.post(
        url,
        body: {
          'cid': cid!,
          'type': '156', // Veterinary Facility API
          'ln': ln!,
          'lt': lt!,
          'device_id': deviceId!,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['error'] == false) {
          final List<dynamic> list = data['data']['list'];
          final fetchedOptions = list.map<Map<String, dynamic>>((item) {
            return {
              'id': item['id'].toString(),
              'name': item['name'].toString(),
            };
          }).toList();

          setState(() {
            veterinaryFacilityOptions = fetchedOptions;
          });
        }
      }
    } catch (e) {
      print('Error fetching veterinary facility options: $e');
    } finally {
      setState(() {
        isLoadingVeterinaryFacility = false;
      });
    }
  }

  void navigateToNextScreen() {
    // Validate required fields
    if (farmNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter farm name')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoanDetailScreen(
          leadId: widget.leadId,
          customerMobile: widget.customerMobile,
          customerName: widget.customerName,
          customerId: widget.customerId,
          cid: cid,
          uid: uid,
          deviceId: deviceId,
          ln: ln,
          lt: lt,
          farmName: farmNameController.text,
          registrationNo: registrationNoController.text,
          numberOfCows: numberOfCowsController.text,
          cowBreed: cowBreedController.text,
          annualIncome: annualIncomeController.text,
          farmLocation: farmLocationController.text,
          experience: experienceController.text,
          landTypeId: selectedLandTypeId ?? '',
          landTypeName: selectedLandType == "Land Type" ? '' : selectedLandType,
          waterSourceId: selectedWaterSourceId ?? '',
          waterSourceName: selectedWaterSource == "Water Source" ? '' : selectedWaterSource,
          fodderAvailabilityId: selectedFodderAvailabilityId ?? '1',
          fodderAvailabilityName: selectedFodderAvailability == "Fodder Availability" ? 'Own' : selectedFodderAvailability,
          veterinaryFacilityId: selectedVeterinaryFacilityId ?? '',
          veterinaryFacilityName: selectedVeterinaryFacility == "Veterinary Facility Access" ? '' : selectedVeterinaryFacility,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

    // 🔹 Responsive helpers
    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    const purple = Color(0xFF7A4AA5);
    const borderColor = Color(0xFFDCCCF2);

    // ---------- LABEL (BOLD + RESPONSIVE) ----------
    Widget label(String text) {
      return Padding(
        padding: EdgeInsets.only(bottom: h(0.004)),
        child: Text(
          "$text:",
          style: TextStyle(
            fontSize: sp(0.033),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    // ---------- TEXTFIELD DECORATION ----------
    InputDecoration inputDecoration() {
      return InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: w(0.04),
          vertical: h(0.016),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(7),
          borderSide: const BorderSide(color: purple, width: 1.2),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,

      // ---------- APP BAR ----------
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2.5,
        shadowColor: Colors.black.withOpacity(0.18),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Colors.black,
            size: w(0.06),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "DAIRY COW LOAN APPLICATION FORM",
          style: TextStyle(
            fontSize: sp(0.038),
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          w(0.055),
          h(0.02),
          w(0.055),
          h(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------- SECTION HEADER ----------
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: h(0.013),
                horizontal: w(0.04),
              ),
              decoration: BoxDecoration(
                color: purple,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                "Farm Details",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: sp(0.037),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            SizedBox(height: h(0.018)),

            label("Farm Name"),
            TextField(
              controller: farmNameController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Registration No (like Udyam / other)"),
            TextField(
              controller: registrationNoController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Number of Cows"),
            TextField(
              controller: numberOfCowsController,
              decoration: inputDecoration(),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.012)),

            label("Cow Breed"),
            TextField(
              controller: cowBreedController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Annual Income"),
            TextField(
              controller: annualIncomeController,
              decoration: inputDecoration(),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: h(0.012)),

            label("Farm Location"),
            TextField(
              controller: farmLocationController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            label("Experience in Dairy Farming"),
            TextField(
              controller: experienceController,
              decoration: inputDecoration(),
            ),
            SizedBox(height: h(0.012)),

            // ---------- DROPDOWNS ----------
            // Land Type Dropdown
            ExpandableDropdown(
              hint: "Land Type",
              options: landTypeOptions,
              borderColor: borderColor,
              purple: purple,
              isLoading: isLoadingLandTypes,
              selectedValue: selectedLandType,
              onChanged: (id, name) {
                setState(() {
                  selectedLandType = name;
                  selectedLandTypeId = id;
                });
              },
            ),
            SizedBox(height: h(0.012)),

            // Water Source Dropdown
            ExpandableDropdown(
              hint: "Water Source",
              options: waterSourceOptions,
              borderColor: borderColor,
              purple: purple,
              isLoading: isLoadingWaterSources,
              selectedValue: selectedWaterSource,
              onChanged: (id, name) {
                setState(() {
                  selectedWaterSource = name;
                  selectedWaterSourceId = id;
                });
              },
            ),
            SizedBox(height: h(0.012)),

            // Fodder Availability Dropdown
            ExpandableDropdown(
              hint: "Fodder Availability",
              options: fodderAvailabilityOptions,
              borderColor: borderColor,
              purple: purple,
              selectedValue: selectedFodderAvailability,
              onChanged: (id, name) {
                setState(() {
                  selectedFodderAvailability = name;
                  selectedFodderAvailabilityId = id;
                });
              },
            ),
            SizedBox(height: h(0.012)),

            // Veterinary Facility Access Dropdown
            ExpandableDropdown(
              hint: "Veterinary Facility Access",
              options: veterinaryFacilityOptions,
              borderColor: borderColor,
              purple: purple,
              isLoading: isLoadingVeterinaryFacility,
              selectedValue: selectedVeterinaryFacility,
              onChanged: (id, name) {
                setState(() {
                  selectedVeterinaryFacility = name;
                  selectedVeterinaryFacilityId = id;
                });
              },
            ),
          ],
        ),
      ),

      // ---------- SAVE BUTTON ----------
      bottomNavigationBar: Padding(
        padding: EdgeInsets.all(w(0.05)),
        child: SizedBox(
          height: h(0.058),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: navigateToNextScreen,
            child: Text(
              "SAVE & NEXT",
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

//////////////////////////////////////////////////////////
/// UPDATED EXPANDABLE DROPDOWN (WITH ID SUPPORT)
//////////////////////////////////////////////////////////

class ExpandableDropdown extends StatefulWidget {
  final String hint;
  final List<Map<String, dynamic>> options;
  final Color borderColor;
  final Color purple;
  final bool isLoading;
  final String selectedValue;
  final Function(String id, String name) onChanged;

  const ExpandableDropdown({
    super.key,
    required this.hint,
    required this.options,
    required this.borderColor,
    required this.purple,
    this.isLoading = false,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  State<ExpandableDropdown> createState() => _ExpandableDropdownState();
}

class _ExpandableDropdownState extends State<ExpandableDropdown> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    double w(double v) => size.width * v;
    double h(double v) => size.height * v;
    double sp(double v) => size.width * v;

    return Column(
      children: [
        GestureDetector(
          onTap: () {
            if (!widget.isLoading) {
              setState(() => expanded = !expanded);
            }
          },
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: w(0.04),
              vertical: h(0.016),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: expanded ? widget.purple : widget.borderColor,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (widget.isLoading)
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
                          color: widget.purple,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    widget.selectedValue == widget.hint ? widget.hint : widget.selectedValue,
                    style: TextStyle(
                      fontSize: sp(0.034),
                      fontWeight: FontWeight.bold,
                      color: widget.selectedValue == widget.hint ? Colors.grey[600] : Colors.black,
                    ),
                  ),
                Icon(
                  expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  color: widget.isLoading ? Colors.grey : Colors.black,
                  size: w(0.06),
                ),
              ],
            ),
          ),
        ),

        if (expanded && !widget.isLoading) ...[
          SizedBox(height: h(0.01)),
          ...widget.options.map(
            (option) => GestureDetector(
              onTap: () {
                widget.onChanged(option['id']!, option['name']!);
                setState(() => expanded = false);
              },
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.only(bottom: h(0.01)),
                padding: EdgeInsets.symmetric(
                  horizontal: w(0.04),
                  vertical: h(0.016),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: widget.purple),
                ),
                child: Text(
                  option['name']!,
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
}