// lib/staff/menu_screens/REPORT/tempidreport.dart
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TempIDReportScreen extends StatefulWidget {
  const TempIDReportScreen({super.key});

  @override
  State<TempIDReportScreen> createState() => _TempIDReportScreenState();
}

class _TempIDReportScreenState extends State<TempIDReportScreen> {
  List<Map<String, dynamic>> allTempIdList = [];
  List<Map<String, dynamic>> tempIdList = [];
  List<Map<String, dynamic>> collectionTypes = [];
  bool isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  // SharedPreferences values
  String? cid;
  String? lt;
  String? ln;
  String? deviceId;
  String? uid;

  // Selected value from type=79 API
  String? selectedValue;

  @override
  void initState() {
    super.initState();
    _loadSharedPrefsAndFetch();
  }

  Future<void> _loadSharedPrefsAndFetch() async {
    final allFields = await AuthService.getAllSavedFields();

    setState(() {
      cid = allFields['cid']?.toString() ?? '';
      lt = allFields['lt']?.toString() ?? '';
      ln = allFields['ln']?.toString() ?? '';
      uid = allFields['uid']?.toString() ?? '';
      deviceId = allFields['device_id']?.toString() ?? '';
    });

    debugPrint("🔑 Loaded Params from login:");
    debugPrint("cid=$cid, lt=$lt, ln=$ln, uid=$uid, deviceId=$deviceId");

    if (cid!.isNotEmpty &&
        lt!.isNotEmpty &&
        ln!.isNotEmpty &&
        deviceId!.isNotEmpty &&
        uid!.isNotEmpty) {
      await fetchCollectionTypes(); // fetch type=79
      fetchTempIDList();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Login again to refresh credentials")),
      );
    }
  }

  /// Fetch Temp ID list (type=89)
  Future<void> fetchTempIDList() async {
    setState(() => isLoading = true);

    try {
      final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final requestBody = {
        'cid': cid ?? '',
        'lt': lt ?? '',
        'ln': ln ?? '',
        'device_id': deviceId ?? '',
        'type': '89',
        'uid': uid ?? '',
      };
      debugPrint("Request Body: $requestBody");

      final response = await http.post(url, body: requestBody);

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = json.decode(response.body);
        if (data['status'] != 'error' && data['data'] != null) {
          allTempIdList =
              List<Map<String, dynamic>>.from(data['data']).map((item) {
            return {
              'chit_id': item['chit_id']?.toString() ?? 'N/A',
              'name': item['name']?.toString().trim() ?? 'N/A',
              'JOIN_date': item['JOIN_date']?.toString().trim() ?? 'N/A',
              'CL_no': item['CL_no']?.toString().trim() ?? 'N/A',
              'mobile': item['mobile']?.toString().trim() ?? 'N/A',
              'Scheme': item['Scheme']?.toString().trim() ?? 'N/A',
              'address': item['address']?.toString().trim() ?? 'N/A',
              'route': item['route']?.toString() ?? 'N/A',
              'agent_1': item['agent_1']?.toString().trim() ?? 'N/A',
              'agent_2': item['agent_2']?.toString().trim() ?? 'N/A',
              'ch_type': item['ch_type']?.toString() ?? '',
              'col_type': item['col_type']?.toString() ?? '',
              'chit_no': item['chit_no']?.toString() ?? '',
            };
          }).toList();

          setState(() => tempIdList = List.from(allTempIdList));
        } else {
          setState(() {
            allTempIdList = [];
            tempIdList = [];
          });
        }
      } else {
        debugPrint("❌ Server returned ${response.statusCode}");
        setState(() {
          allTempIdList = [];
          tempIdList = [];
        });
      }
    } catch (e) {
      debugPrint('Error: $e');
      setState(() {
        allTempIdList = [];
        tempIdList = [];
      });
    }

    setState(() => isLoading = false);
  }

  /// Fetch collection types (type=79)
  Future<void> fetchCollectionTypes() async {
    try {
      final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final body = {
        'cid': cid ?? '',
        'lt': lt ?? '',
        'ln': ln ?? '',
        'device_id': deviceId ?? '',
        'type': '79',
        'uid': uid ?? '',
      };

      final response = await http.post(url, body: body);
      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = json.decode(response.body);
        if (data['error'] == false && data['collection_type'] != null) {
          collectionTypes =
              List<Map<String, dynamic>>.from(data['collection_type']['data']);
          if (collectionTypes.isNotEmpty) {
            selectedValue = collectionTypes.first['value'].toString();
          }
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint('Error fetching collection types: $e');
    }
  }

  void _filterSearchResults(String query) {
    if (query.isEmpty) {
      setState(() => tempIdList = List.from(allTempIdList));
      return;
    }

    final filtered = allTempIdList.where((item) {
      final chitId = item['chit_id']?.toString().toLowerCase() ?? '';
      final subName = item['name']?.toString().toLowerCase() ?? '';
      return chitId.contains(query.toLowerCase()) ||
          subName.contains(query.toLowerCase());
    }).toList();

    setState(() => tempIdList = filtered);
  }

  /// Create Temp ID (type=89) with selected agent
  Future<void> _createTempID(Map<String, dynamic> item) async {
    if (selectedValue == null || selectedValue!.isEmpty) return;

    String agentId = selectedValue!.split('_').first; // extract numeric agent id

    try {
      final url = Uri.parse('https://chitsoft.in/wapp/api/chit_api/');
      final body = {
        'cid': cid ?? '',
        'lt': lt ?? '',
        'ln': ln ?? '',
        'device_id': deviceId ?? '',
        'type': '89',
        'uid': uid ?? '',
        'name': item['name'] ?? '',
        'mobile': item['mobile'] ?? '',
        'address': item['address'] ?? '',
        'ch_type': item['ch_type'] ?? '',
        'col_type': item['col_type'] ?? '',
        'agent': agentId,
        'chit_no': item['chit_no'] ?? '',
      };

      final response = await http.post(url, body: body);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint("✅ SaveTempID API Response: $data");
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(data['error_msg'] ?? "Temp ID created successfully")),
          );
        }
      } else {
        debugPrint("❌ SaveTempID API Failed: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ SaveTempID API Error: $e");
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
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Temp ID Report",
          style: GoogleFonts.nunito(
            color: const Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
        centerTitle: false,
      ),
      body: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Temp ID List",
                style: GoogleFonts.nunito(
                    fontSize: width * 0.045,
                    fontWeight: FontWeight.w600,
                    color: Colors.black)),
            SizedBox(height: height * 0.02),

            // Dropdown for type=79 selection
            if (collectionTypes.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: selectedValue,
                items: collectionTypes.map((e) {
                  return DropdownMenuItem<String>(
                    value: e['value'].toString(),
                    child: Text(e['label'].toString()),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    selectedValue = val;
                  });
                },
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),

            SizedBox(height: height * 0.02),

            // Search box
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by Name or Chit ID",
                hintStyle: GoogleFonts.nunito(),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
                prefixIcon:
                    const Icon(Icons.search, color: Color(0xff1A237E)),
              ),
              onChanged: _filterSearchResults,
            ),

            SizedBox(height: height * 0.02),
            Center(
              child: SizedBox(
                height: 45,
                width: width * 0.4,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff1A237E),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                  ),
                  onPressed: fetchTempIDList,
                  child: Text("Search",
                      style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            SizedBox(height: height * 0.02),

            // List
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : tempIdList.isEmpty
                      ? Center(
                          child: Text("No data available",
                              style: GoogleFonts.nunito(
                                  fontSize: width * 0.04, color: Colors.black)))
                      : ListView.builder(
                          itemCount: tempIdList.length,
                          itemBuilder: (context, index) {
                            var item = tempIdList[index];
                            return Card(
                              color: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side:
                                    const BorderSide(color: Colors.black, width: 1),
                              ),
                              margin: EdgeInsets.only(bottom: height * 0.015),
                              child: Padding(
                                padding: EdgeInsets.all(width * 0.04),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Chit ID: ${item["chit_id"]}",
                                        style: GoogleFonts.nunito(
                                            fontSize: width * 0.04,
                                            color: Colors.black)),
                                    SizedBox(height: height * 0.005),
                                    Row(children: [
                                      Icon(Icons.person,
                                          color: const Color(0xff1A237E),
                                          size: width * 0.05),
                                      const SizedBox(width: 6),
                                      Text(
                                          "Name: ${item["name"]}",
                                          style:
                                              GoogleFonts.nunito(fontSize: width * 0.038)),
                                    ]),
                                    SizedBox(height: height * 0.01),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () {
                                          _createTempID(item); // send API with selected agent
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  TempIDDetailView(
                                                      item: {
                                                    ...item,
                                                    'agent_1': selectedValue ?? item['agent_1']
                                                  }),
                                            ),
                                          );
                                        },
                                        child: Text("View Full Detail »",
                                            style: GoogleFonts.nunito(
                                                color: const Color(0xff1A237E),
                                                decoration:
                                                    TextDecoration.underline)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// Detail view widget
class TempIDDetailView extends StatelessWidget {
  final Map<String, dynamic> item;

  const TempIDDetailView({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: const Color(0xff1A237E),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
            onPressed: () => Navigator.pop(context)),
        title: Text("Temp ID Details",
            style: GoogleFonts.nunito(
                color: const Color(0xff1A237E), fontSize: width * 0.050)),
        centerTitle: false,
      ),
      body: Padding(
        padding:
            EdgeInsets.symmetric(horizontal: width * 0.05, vertical: height * 0.015),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Temp ID Details",
                  style: GoogleFonts.nunito(
                      fontSize: width * 0.045,
                      fontWeight: FontWeight.w600,
                      color: Colors.black)),
              SizedBox(height: height * 0.02),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: const BorderSide(color: Colors.black, width: 1),
                ),
                child: Padding(
                  padding: EdgeInsets.all(width * 0.04),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(
                          context,
                          icon: Icons.person,
                          label: "Name",
                          value: item['name']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.assignment,
                          label: "Group ID - TKT NO",
                          value: item['CL_no']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.phone,
                          label: "Mobile",
                          value: item['mobile']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.calendar_month,
                          label: "Joining Date",
                          value: item['JOIN_date']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.account_balance,
                          label: "Scheme",
                          value: item['Scheme']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.location_on,
                          label: "Address",
                          value: item['address']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.route,
                          label: "Route",
                          value: item['route']?.toString() ?? 'N/A'),
                      _buildDetailRow(
                          context,
                          icon: Icons.person_outline,
                          label: "Agent",
                          value: item['agent_1']?.toString() ?? 'N/A'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context,
      {required IconData icon, required String label, required String value}) {
    final width = MediaQuery.of(context).size.width;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: MediaQuery.of(context).size.height * 0.005),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xff1A237E), size: width * 0.05),
          const SizedBox(width: 6),
          Expanded(child: Text("$label: $value", style: GoogleFonts.nunito(fontSize: width * 0.038))),
        ],
      ),
    );
  }
}
