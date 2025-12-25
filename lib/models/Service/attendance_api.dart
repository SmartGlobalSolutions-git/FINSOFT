// attendance_api.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class CheckInRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  final String inTime;
  final String inKm;
  final String inLocType;
  final String inLoc;
  final String inSelImg;
  final String inKmImg;
  final String date;

  CheckInRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.inTime,
    required this.inKm,
    required this.inLocType,
    required this.inLoc,
    required this.inSelImg,
    required this.inKmImg,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '131',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      'in_time': inTime,
      'in_km': inKm,
      'in_loc_type': inLocType,
      'in_loc': inLoc,
      'in_sel_img': inSelImg,
      'in_km_img': inKmImg,
      'date': date,
    };
  }
}

class CheckOutRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  final String outTime;
  final String outKm;
  final String outLocType;
  final String outLoc;
  final String outSelImg;
  final String outKmImg;
  final String date;

  CheckOutRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.outTime,
    required this.outKm,
    required this.outLocType,
    required this.outLoc,
    required this.outSelImg,
    required this.outKmImg,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '132',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      'out_time': outTime,
      'out_km': outKm,
      'out_loc_type': outLocType,
      'out_loc': outLoc,
      'out_sel_img': outSelImg,
      'out_km_img': outKmImg,
      'date': date,
    };
  }
}

class BreakStartRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  final String sTime;
  final String sLocType;
  final String sLoc;

  BreakStartRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.sTime,
    required this.sLocType,
    required this.sLoc,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '134',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      's_time': sTime,
      's_loc_type': sLocType,
      's_loc': sLoc,
    };
  }
}

class BreakEndRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  
  final String eLoc;
  final String eLocType;
  final String eTime;
  final String brTime;
  final String breakTime;
  final int duration;

  BreakEndRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.eLoc,
    required this.eLocType,
    required this.eTime,
    required this.brTime,
    required this.breakTime,
    required this.duration,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '135',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      'e_loc': eLoc,
      'e_loc_type': eLocType,
      'e_time': eTime,
      'br_time': brTime,
      'break_time': breakTime,
      'duration': duration.toString(),
    };
  }
}

class BreakUploadRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  final String brTime;

  BreakUploadRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.brTime,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '137',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      'br_time': brTime,
    };
  }
}

class TotalUploadRequest {
  final String uid; // Prioritized as first field
  final String cid;
  final String lt;
  final String ln;
  final String deviceId;
  final String ledId;
  final String totalTime;
  final String totalKm;

  TotalUploadRequest({
    required this.uid,
    required this.cid,
    required this.lt,
    required this.ln,
    required this.deviceId,
    required this.ledId,
    required this.totalTime,
    required this.totalKm,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid, // uid is first
      'type': '136',
      'cid': cid,
      'lt': lt,
      'ln': ln,
      'device_id': deviceId,
      'led_id': ledId,
      'total_time': totalTime,
      'total_km': totalKm,
    };
  }
}

class AttendanceResponse {
  final String status;
  final String message;
  final CheckInData? checkInData;
  final CheckOutData? checkOutData;

  AttendanceResponse({
    required this.status,
    required this.message,
    this.checkInData,
    this.checkOutData,
  });

  factory AttendanceResponse.fromJson(Map<String, dynamic> json) {
    return AttendanceResponse(
      status: json['status'] ?? 'error',
      message: json['message'] ?? 'No message',
      checkInData: json['data'] != null && json['data']['in_time'] != null
          ? CheckInData.fromJson(json['data'])
          : null,
      checkOutData: json['data'] != null && json['data']['out_time'] != null
          ? CheckOutData.fromJson(json['data'])
          : null,
    );
  }
}

class CheckInData {
  final String? uid;
  final String? cid;
  final String? ledId;
  final String? inTime;
  final String? inKm;
  final String? inLocType;
  final String? inLoc;
  final String? date;
  final String? inKmImg;
  final String? inSelImg;

  CheckInData({
    this.uid,
    this.cid,
    
    this.ledId,
    this.inTime,
    this.inKm,
    this.inLocType,
    this.inLoc,
    this.date,
    this.inKmImg,
    this.inSelImg,
  });

  factory CheckInData.fromJson(Map<String, dynamic> json) {
    return CheckInData(
      uid: json['uid'],
      cid: json['cid'],
      ledId: json['led_id'],
      inTime: json['in_time'],
      inKm: json['in_km'],
      inLocType: json['in_loc_type'],
      inLoc: json['in_loc'],
      date: json['date'],
      inKmImg: json['in_km_img'],
      inSelImg: json['in_sel_img'],
    );
  }
}

class CheckOutData {
  final String? uid;
  final String? cid;
  final String? ledId;
  final String? outTime;
  final String? outKm;
  final String? outLocType;
  final String? outLoc;
  final String? date;
  final String? outKmImg;
  final String? outSelImg;

  CheckOutData({
    this.uid,
    this.cid,
    this.ledId,
    this.outTime,
    this.outKm,
    this.outLocType,
    this.outLoc,
    this.date,
    this.outKmImg,
    this.outSelImg,
  });

  factory CheckOutData.fromJson(Map<String, dynamic> json) {
    return CheckOutData(
      uid: json['uid'],
      cid: json['cid'],
      ledId: json['led_id'],
      outTime: json['out_time'],
      outKm: json['out_km'],
      outLocType: json['out_loc_type'],
      outLoc: json['out_loc'],
      date: json['date'],
      outKmImg: json['out_km_img'],
      outSelImg: json['out_sel_img'],
    );
  }
}

class AttendanceApi {
  static const String _baseUrl = 'https://microfinsoft.com/wapp/api/mobile/';

  static Future<AttendanceResponse> checkIn(
      CheckInRequest request, {
        File? selfieImage,
        File? vehicleImage,
      }) async {
    try {
      print('=== CHECKIN API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');
      print('Files: ${[if (selfieImage != null) 'in_sel_img', if (vehicleImage != null) 'in_km_img']}');

      final uri = Uri.parse(_baseUrl);
      final multipartRequest = http.MultipartRequest('POST', uri);

      // Add form fields
      multipartRequest.fields.addAll(
        request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      // Add files
      if (selfieImage != null) {
        multipartRequest.files.add(
          await http.MultipartFile.fromPath(
            'in_sel_img',
            selfieImage.path,
            filename: selfieImage.path.split('/').last,
          ),
        );
      }
      if (vehicleImage != null) {
        multipartRequest.files.add(
          await http.MultipartFile.fromPath(
            'in_km_img',
            vehicleImage.path,
            filename: vehicleImage.path.split('/').last,
          ),
        );
      }

      // Send request
      final streamedResponse = await multipartRequest.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Response in Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return AttendanceResponse.fromJson(jsonDecode(response.body));
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to check in: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during check-in: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to check in: $e',
      );
    }
  }

  static Future<AttendanceResponse> checkOut(
      CheckOutRequest request, {
        File? selfieImage,
        File? vehicleImage,
      }) async {
    try {
      print('=== CHECKOUT API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');
      print('Files: ${[if (selfieImage != null) 'out_sel_img', if (vehicleImage != null) 'out_km_img']}');

      final uri = Uri.parse(_baseUrl);
      final multipartRequest = http.MultipartRequest('POST', uri);

      // Add form fields
      multipartRequest.fields.addAll(
        request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      // Add files
      if (selfieImage != null) {
        multipartRequest.files.add(
          await http.MultipartFile.fromPath(
            'out_sel_img',
            selfieImage.path,
            filename: selfieImage.path.split('/').last,
          ),
        );
      }
      if (vehicleImage != null) {
        multipartRequest.files.add(
          await http.MultipartFile.fromPath(
            'out_km_img',
            vehicleImage.path,
            filename: vehicleImage.path.split('/').last,
          ),
        );
      }

      // Send request
      final streamedResponse = await multipartRequest.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('Responsejjj Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return AttendanceResponse.fromJson(jsonDecode(response.body));
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to check out: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during check-out: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to check out: $e',
      );
    }
  }

  static Future<AttendanceResponse> startBreak(BreakStartRequest request) async {
    try {
      print('=== BREAK START API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');

      final uri = Uri.parse(_baseUrl);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return AttendanceResponse.fromJson(jsonDecode(response.body));
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to start break: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during break start: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to start break: $e',
      );
    }
  }

  static Future<AttendanceResponse> endBreak(BreakEndRequest request) async {
    try {
      print('=== BREAK END API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');

      final uri = Uri.parse(_baseUrl);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        return AttendanceResponse.fromJson(jsonDecode(response.body));
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to end break: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during break end: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to end break: $e',
      );
    }
  }

  static Future<AttendanceResponse> uploadBreakTime(BreakUploadRequest request) async {
    try {
      print('=== BREAK UPLOAD API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');

      final uri = Uri.parse(_baseUrl);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        if (response.body.isNotEmpty) {
          return AttendanceResponse.fromJson(jsonDecode(response.body));
        } else {
          return AttendanceResponse(
            status: 'success',
            message: 'Break time uploaded, no response body',
          );
        }
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to upload break time: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during break time upload: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to upload break time: $e',
      );
    }
  }

  static Future<AttendanceResponse> uploadTotals(TotalUploadRequest request) async {
    try {
      print('=== TOTALS UPLOAD API CALL ===');
      print('URL: $_baseUrl');
      print('Params: ${request.toMap()}');

      final uri = Uri.parse(_baseUrl);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: request.toMap().map((key, value) => MapEntry(key, value.toString())),
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        if (response.body.isNotEmpty) {
          return AttendanceResponse.fromJson(jsonDecode(response.body));
        } else {
          return AttendanceResponse(
            status: 'success',
            message: 'Totals uploaded, no response body',
          );
        }
      } else {
        return AttendanceResponse(
          status: 'error',
          message: 'Failed to upload totals: Status ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error during totals upload: $e');
      return AttendanceResponse(
        status: 'error',
        message: 'Failed to upload totals: $e',
      );
    }
  }
}