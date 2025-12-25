// services/autocomplete_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AutocompleteService {
  static Future<List<CustomerSuggestion>> fetchCustomerSuggestions(
    String searchTerm,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final cid = prefs.getString('cid') ?? '21472147';
      final ln = prefs.getString('ln') ?? '13';
      final lt = prefs.getString('lt') ?? '278';
      final deviceId = prefs.getString('device_id') ?? '9292';

      final url = Uri.parse('https://microfinsoft.com/wapp/api/mobile/');
      
      print('🔍 API Call - Search: "$searchTerm"');
      print('📋 Params: cid=$cid, type=146, ln=$ln, lt=$lt, device_id=$deviceId, cus_name=$searchTerm');

      final response = await http.post(
        url,
        body: {
          'cid': cid,
          'type': '146',
          'ln': ln,
          'lt': lt,
          'device_id': deviceId,
          'cus_name': searchTerm,
        },
      ).timeout(Duration(seconds: 30));

      print('📡 Response Status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('✅ API Response Structure: ${data.keys}');
        
        // IMPORTANT: Check the actual response structure
        if (data.containsKey('status') && data['status'] == true) {
          final customers = data['data'] as List?;
          print('👥 Found customers: ${customers?.length ?? 0}');
          
          if (customers != null && customers.isNotEmpty) {
            final suggestions = customers.map((customer) {
              print('📋 Customer: ${customer['cus_name']}, ID: ${customer['id']}');
              return CustomerSuggestion(
                displayText: '${customer['cus_name']} (ID: ${customer['id']})',
                customerName: customer['cus_name'].toString(),
                customerId: customer['id'].toString(),
                mobile: customer['mobile']?.toString() ?? '',
                fullData: customer,
              );
            }).toList();
            
            print('✨ Generated ${suggestions.length} suggestions');
            return suggestions;
          }
        } else if (data.containsKey('error') && data['error'] == false) {
          // Alternative response structure check
          if (data.containsKey('data') && data['data'] != null) {
            final listData = data['data'];
            if (listData is Map && listData.containsKey('list')) {
              final customers = listData['list'] as List;
              print('👥 Found customers (alternative format): ${customers.length}');
              
              final suggestions = customers.map((customer) {
                return CustomerSuggestion(
                  displayText: '${customer['name']} (ID: ${customer['id']})',
                  customerName: customer['name'].toString(),
                  customerId: customer['id'].toString(),
                  mobile: '', // Not available in this format
                  fullData: customer,
                );
              }).toList();
              
              print('✨ Generated ${suggestions.length} suggestions (alt format)');
              return suggestions;
            }
          }
        }
        
        print('⚠️ No customers found or unexpected response structure');
        return [];
      } else {
        print('❌ HTTP Error: ${response.statusCode}');
        print('Response body: ${response.body}');
        return [];
      }
    } catch (e) {
      print('❌ Exception in fetchCustomerSuggestions: $e');
      print('Stack trace: ${e.toString()}');
      return [];
    }
  }
}

class CustomerSuggestion {
  final String displayText;
  final String customerName;
  final String customerId;
  final String mobile;
  final Map<String, dynamic> fullData;

  CustomerSuggestion({
    required this.displayText,
    required this.customerName,
    required this.customerId,
    required this.mobile,
    required this.fullData,
  });
}