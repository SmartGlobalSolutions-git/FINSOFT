import 'package:flutter/material.dart';

class AttendanceRecord {
  final String id;
  final DateTime checkInDate;
  final TimeOfDay checkInTime;
  TimeOfDay? checkOutTime;
  final double startingKm;
  double? endingKm;
  final String kmPhotoPath; // Stores URL from API
  final String selfiePhotoPath; // Stores URL from API
  String? checkOutKmPhotoPath; // Stores URL from API
  String? checkOutSelfiePath;
  final String location;
  final String locationType;
  String? checkOutLocation;
  String? checkOutLocationType;
  final double? latitude;
  final double? longitude;

  // Break tracking
  bool isOnBreak;
  DateTime? currentBreakStartTime;
  int totalBreakTime; // in seconds
  List<BreakRecord> breakRecords;

  AttendanceRecord({
    required this.id,
    required this.checkInDate,
    required this.checkInTime,
    this.checkOutTime,
    required this.startingKm,
    this.endingKm,
    required this.kmPhotoPath,
    required this.selfiePhotoPath,
    this.checkOutKmPhotoPath,
    this.checkOutSelfiePath,
    required this.location,
    required this.locationType,
    this.checkOutLocation,
    this.checkOutLocationType,
    this.latitude,
    this.longitude,
    this.isOnBreak = false,
    this.currentBreakStartTime,
    this.totalBreakTime = 0,
    this.breakRecords = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'checkInDate': checkInDate.millisecondsSinceEpoch,
      'checkInTime': {
        'hour': checkInTime.hour,
        'minute': checkInTime.minute,
      },
      'checkOutTime': checkOutTime != null
          ? {
        'hour': checkOutTime!.hour,
        'minute': checkOutTime!.minute,
      }
          : null,
      'startingKm': startingKm,
      'endingKm': endingKm,
      'kmPhotoPath': kmPhotoPath,
      'selfiePhotoPath': selfiePhotoPath,
      'checkOutKmPhotoPath': checkOutKmPhotoPath ?? '',
      'checkOutSelfiePath': checkOutSelfiePath ?? '',
      'location': location,
      'locationType': locationType,
      'checkOutLocation': checkOutLocation ?? '',
      'checkOutLocationType': checkOutLocationType ?? '',
      'latitude': latitude,
      'longitude': longitude,
      'isOnBreak': isOnBreak,
      'currentBreakStartTime': currentBreakStartTime?.millisecondsSinceEpoch,
      'totalBreakTime': totalBreakTime,
      'breakRecords': breakRecords.map((br) => br.toMap()).toList(),
    };
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) {
    return AttendanceRecord(
      id: map['id'] ?? '',
      checkInDate: DateTime.fromMillisecondsSinceEpoch(map['checkInDate']),
      checkInTime: TimeOfDay(
        hour: map['checkInTime']['hour'],
        minute: map['checkInTime']['minute'],
      ),
      checkOutTime: map['checkOutTime'] != null
          ? TimeOfDay(
        hour: map['checkOutTime']['hour'],
        minute: map['checkOutTime']['minute'],
      )
          : null,
      startingKm: map['startingKm']?.toDouble() ?? 0.0,
      endingKm: map['endingKm']?.toDouble(),
      kmPhotoPath: map['kmPhotoPath'] ?? '',
      selfiePhotoPath: map['selfiePhotoPath'] ?? '',
      checkOutKmPhotoPath: map['checkOutKmPhotoPath'],
      checkOutSelfiePath: map['checkOutSelfiePath'],
      location: map['location'] ?? '',
      locationType: map['locationType'] ?? '',
      checkOutLocation: map['checkOutLocation'],
      checkOutLocationType: map['checkOutLocationType'],
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      isOnBreak: map['isOnBreak'] ?? false,
      currentBreakStartTime: map['currentBreakStartTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['currentBreakStartTime'])
          : null,
      totalBreakTime: map['totalBreakTime'] ?? 0,
      breakRecords: map['breakRecords'] != null
          ? (map['breakRecords'] as List)
          .map((br) => BreakRecord.fromMap(br))
          .toList()
          : [],
    );
  }
}

class BreakRecord {
  final DateTime startTime;
  final DateTime endTime;
  final String startLocation;
  final String endLocation;
  final String locationType;

  BreakRecord({
    required this.startTime,
    required this.endTime,
    required this.startLocation,
    required this.endLocation,
    required this.locationType,
  });

  Map<String, dynamic> toMap() {
    return {
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime.millisecondsSinceEpoch,
      'startLocation': startLocation,
      'endLocation': endLocation,
      'locationType': locationType,
    };
  }

  factory BreakRecord.fromMap(Map<String, dynamic> map) {
    return BreakRecord(
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime']),
      endTime: DateTime.fromMillisecondsSinceEpoch(map['endTime']),
      startLocation: map['startLocation'] ?? '',
      endLocation: map['endLocation'] ?? '',
      locationType: map['locationType'] ?? '',
    );
  }

  int get durationInSeconds => endTime.difference(startTime).inSeconds;
}