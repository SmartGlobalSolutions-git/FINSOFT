// attendance.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:microfinsoft_flutter/models/Service/attendance_api.dart';
import 'package:microfinsoft_flutter/models/attendance_model.dart';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart'; // For UID generation

class Attendance extends StatefulWidget {
  const Attendance({super.key});

  @override
  State<Attendance> createState() => _AttendanceState();
}

class _AttendanceState extends State<Attendance> {
  final Color primaryColor = const Color(0xFF1A237E);
  final Color orangeColor = const Color(0xFFF8981D);
  bool isCheckIn = true; // Controlled by _isCheckedIn state
  TextEditingController kmController = TextEditingController(text: "0000");
  TextEditingController dateController = TextEditingController();
  TextEditingController timeController = TextEditingController();
  TextEditingController locationController = TextEditingController();

  File? selfieImage;
  File? vehicleImage;
  final ImagePicker _picker = ImagePicker();

  bool _isCheckedIn = false;
  AttendanceRecord? _currentAttendance;
  List<AttendanceRecord> _attendanceRecords = [];

  // Location variables
  bool _isGettingLocation = false;
  Position? _currentPosition;
  String _locationAddress = "";

  // Location type dropdown
  String? _selectedLocationType;
  final List<String> _locationTypes = [
    'Office',
    'Work From Home',
    'Field Work'
  ];

  // Break timer variables
  Timer? _breakTimer;
  Duration _breakDuration = Duration.zero;
  bool _isOnBreak = false;
  DateTime? _breakStartTime;
  static const int maxBreakDurationSeconds = 2 * 60 * 60; // 2 hours in seconds

  // API related variables
  bool _isLoading = false;
  Map<String, String> _userData = {};

  // Timer for auto-refreshing time and auto-logout
  Timer? _timeRefreshTimer;
  Timer? _autoLogoutTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadAttendanceStatus();
    _loadAttendanceRecords();
    _setCurrentDateTime(); // Set initial date and time
    _checkLocationPermission();
    _startTimer();
    _startTimeRefresh(); // Start auto-refresh for time
    _startAutoLogoutCheck(); // Start auto-logout check
  }

  @override
  void dispose() {
    _breakTimer?.cancel();
    _timeRefreshTimer?.cancel();
    _autoLogoutTimer?.cancel(); // Cancel auto-logout timer
    kmController.dispose();
    dateController.dispose();
    timeController.dispose();
    locationController.dispose();
    super.dispose();
  }

  // Start auto-refresh timer for time
  void _startTimeRefresh() {
    _timeRefreshTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      _setCurrentDateTime();
    });
  }

  // Start auto-logout check
  void _startAutoLogoutCheck() {
    _autoLogoutTimer = Timer.periodic(Duration(minutes: 1), (timer) {
      final now = DateTime.now();
      if (_isCheckedIn && now.hour >= 22) { // 10 PM
        _autoLogout();
      }
    });
  }

  // Automatic logout function
  Future<void> _autoLogout() async {
    if (!_isCheckedIn || _currentAttendance == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final date = DateFormat('dd-MM-yyyy').format(now);
      final location = '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
      final km = kmController.text.isNotEmpty ? kmController.text : '0000';

      final request = CheckOutRequest(
        uid: _userData['uid'] ?? '128',
        cid: _userData['cid'] ?? '21472147',
        lt: _userData['lt'] ?? '1244',
        ln: _userData['ln'] ?? '4525',
        deviceId: _userData['deviceId'] ?? '1992',
        ledId: _userData['ledId'] ?? '1009',
        outTime: time,
        outKm: km,
        outLocType: _currentAttendance!.locationType.toLowerCase(),
        outLoc: location,
        outSelImg: selfieImage?.path ?? '',
        outKmImg: vehicleImage?.path ?? '',
        date: date,
      );

      final response = await AttendanceApi.checkOut(
        request,
        selfieImage: selfieImage,
        vehicleImage: vehicleImage,
      );

      if (response.status == 'success' && response.checkOutData != null) {
        final checkOutData = response.checkOutData!;
        final totalKm = (double.parse(km) - _currentAttendance!.startingKm).toStringAsFixed(2);
        final checkInDateTime = DateTime(
          _currentAttendance!.checkInDate.year,
          _currentAttendance!.checkInDate.month,
          _currentAttendance!.checkInDate.day,
          _currentAttendance!.checkInTime.hour,
          _currentAttendance!.checkInTime.minute,
        );
        final checkOutDateTime = DateTime(
          now.year,
          now.month,
          now.day,
          TimeOfDay.fromDateTime(now).hour,
          TimeOfDay.fromDateTime(now).minute,
        );
        final totalTime = checkOutDateTime.difference(checkInDateTime);
        final totalWorkTime = totalTime - Duration(seconds: _currentAttendance!.totalBreakTime);
        final totalBreakTime = Duration(seconds: _currentAttendance!.totalBreakTime);

        setState(() {
          _currentAttendance!.checkOutTime = TimeOfDay.fromDateTime(now);
          _currentAttendance!.endingKm = double.parse(km);
          _currentAttendance!.checkOutKmPhotoPath = checkOutData.outKmImg;
          _currentAttendance!.checkOutSelfiePath = checkOutData.outSelImg;
          _currentAttendance!.checkOutLocation = location;
          _currentAttendance!.checkOutLocationType = _currentAttendance!.locationType;
          _isCheckedIn = false;
          isCheckIn = true;
          selfieImage = null;
          vehicleImage = null;
          kmController.text = '0000';
          _selectedLocationType = null;
          _currentAttendance = null;
        });

        await _saveAttendanceStatus();
        await _saveAttendanceRecords();

        // Upload break time
        final breakUploadRequest = BreakUploadRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          brTime: _formatMMSS(totalBreakTime),
        );

        final breakUploadResponse = await AttendanceApi.uploadBreakTime(breakUploadRequest);

        if (breakUploadResponse.status != 'success') {
          print('Failed to upload break time: ${breakUploadResponse.message}');
        }

        // Upload total time and KM
        final totalUploadRequest = TotalUploadRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          totalTime: _formatMMSS(totalWorkTime),
          totalKm: totalKm,
        );

        final totalUploadResponse = await AttendanceApi.uploadTotals(totalUploadRequest);

        if (totalUploadResponse.status != 'success') {
          print('Failed to upload totals: ${totalUploadResponse.message}');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Automatically checked out after 10 PM')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Auto check-out failed: ${response.message}')),
        );
      }
    } catch (e) {
      print('Error during auto check-out: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error during auto check-out: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Define _setCurrentDateTime method
  void _setCurrentDateTime() {
    final now = DateTime.now();
    setState(() {
      dateController.text = DateFormat('dd-MM-yyyy').format(now);
      timeController.text = DateFormat('HH:mm').format(now);
    });
  }

  Future<void> _loadUserData() async {
    final userDataMap = await AuthService.getUserData();
    if (userDataMap != null) {
      setState(() {
        _userData = {
          'uid': userDataMap['uid']?.toString() ?? '128',
          'cid': userDataMap['cid']?.toString() ?? '21472147',
          'ledId': userDataMap['led_id']?.toString() ?? '1009',
          'lt': userDataMap['lt']?.toString() ?? '1244',
          'ln': userDataMap['ln']?.toString() ?? '4525',
          'deviceId': userDataMap['device_id']?.toString() ?? '1992',
        };
      });
    } else {
      // Fallback if no user data
      setState(() {
        _userData = {
          'uid': '128',
          'cid': '21472147',
          'ledId': '1009',
          'lt': '1244',
          'ln': '4525',
          'deviceId': '1992',
        };
      });
    }
    print('=== LOADED USER DATA ===');
    print('User Data: $_userData');
  }

  Future<void> _loadAttendanceRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final recordsJson = prefs.getString('attendanceRecords');
    if (recordsJson != null) {
      try {
        final List<dynamic> recordsList = json.decode(recordsJson);
        setState(() {
          _attendanceRecords = recordsList
              .map((data) => AttendanceRecord.fromMap(Map<String, dynamic>.from(data)))
              .toList();
        });
      } catch (e) {
        print('Error loading attendance records: $e');
      }
    }
  }

  Future<void> _saveAttendanceRecords() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'attendanceRecords',
      json.encode(_attendanceRecords.map((record) => record.toMap()).toList()),
    );
  }

  Future<void> _saveAttendanceStatus() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isCheckedIn', _isCheckedIn);
    if (_currentAttendance != null) {
      await prefs.setString(
        'currentAttendance',
        json.encode(_currentAttendance!.toMap()),
      );
    } else {
      await prefs.remove('currentAttendance');
    }
  }

  Future<void> _loadAttendanceStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final isCheckedIn = prefs.getBool('isCheckedIn') ?? false;
    final currentAttendanceJson = prefs.getString('currentAttendance');

    if (currentAttendanceJson != null) {
      try {
        final currentAttendanceMap = json.decode(currentAttendanceJson);
        final attendanceRecord = AttendanceRecord.fromMap(Map<String, dynamic>.from(currentAttendanceMap));
        setState(() {
          _isCheckedIn = isCheckedIn;
          _currentAttendance = attendanceRecord;
          if (_isCheckedIn) {
            isCheckIn = false; // Switch to Check Out area if checked in
            if (_currentAttendance!.isOnBreak && _currentAttendance!.currentBreakStartTime != null) {
              _isOnBreak = true;
              _breakStartTime = _currentAttendance!.currentBreakStartTime;
              _breakDuration = DateTime.now().difference(_breakStartTime!);
              // Check if break exceeds 2 hours
              if (_breakDuration.inSeconds >= maxBreakDurationSeconds) {
                _endBreakDueToLimit();
              }
            }
          }
        });
      } catch (e) {
        print('Error loading current attendance: $e');
        setState(() {
          _isCheckedIn = false;
          isCheckIn = true;
        });
        await prefs.remove('currentAttendance');
      }
    } else {
      setState(() {
        _isCheckedIn = isCheckedIn;
        if (_isCheckedIn) {
          isCheckIn = false; // Switch to Check Out area if checked in
        }
      });
    }
  }

  void _startTimer() {
    _breakTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_isOnBreak && _breakStartTime != null) {
        setState(() {
          _breakDuration = DateTime.now().difference(_breakStartTime!);
          // Check if break exceeds 2 hours
          if (_breakDuration.inSeconds >= maxBreakDurationSeconds) {
            _endBreakDueToLimit();
          }
        });
      }
    });
  }

  // Automatically end break if it exceeds 2 hours
  Future<void> _endBreakDueToLimit() async {
    if (!_isOnBreak || _currentAttendance == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final location = '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
      final duration = _breakDuration.inSeconds;

      final request = BreakEndRequest(
        uid: _userData['uid'] ?? '128',
        cid: _userData['cid'] ?? '21472147',
        lt: _userData['lt'] ?? '1244',
        ln: _userData['ln'] ?? '4525',
        deviceId: _userData['deviceId'] ?? '1992',
        ledId: _userData['ledId'] ?? '1009',
        eLoc: location,
        eLocType: _currentAttendance!.locationType.toLowerCase(),
        eTime: time,
        brTime: _formatMMSS(Duration(seconds: duration)),
        breakTime: _formatMMSS(Duration(seconds: duration)),
        duration: duration,
      );

      final response = await AttendanceApi.endBreak(request);

      if (response.status == 'success') {
        final breakRecord = BreakRecord(
          startTime: _breakStartTime!,
          endTime: now,
          startLocation: _currentAttendance!.location,
          endLocation: location,
          locationType: _currentAttendance!.locationType,
        );

        setState(() {
          _isOnBreak = false;
          _currentAttendance!.isOnBreak = false;
          _currentAttendance!.currentBreakStartTime = null;
          _currentAttendance!.totalBreakTime += duration;
          _currentAttendance!.breakRecords = [
            ..._currentAttendance!.breakRecords,
            breakRecord,
          ];
          _breakDuration = Duration.zero;
          _breakStartTime = null;
        });

        await _saveAttendanceStatus();
        await _saveAttendanceRecords();

        final breakUploadRequest = BreakUploadRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          brTime: _formatMMSS(Duration(seconds: duration)),
        );

        final breakUploadResponse = await AttendanceApi.uploadBreakTime(breakUploadRequest);

        if (breakUploadResponse.status != 'success') {
          print('Failed to upload break time: ${breakUploadResponse.message}');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Break ended automatically after 2 hours')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to end break: ${response.message}')),
        );
      }
    } catch (e) {
      print('Error during break auto-end: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error during break auto-end: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location permissions are denied.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location permissions are permanently denied.'),
          action: SnackBarAction(
            label: 'Open Settings',
            onPressed: () {
              openAppSettings();
            },
          ),
        ),
      );
      return;
    }

    await _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _currentPosition = position;
        locationController.text = '${position.latitude}, ${position.longitude}';
        _locationAddress = placemarks.isNotEmpty
            ? '${placemarks[0].name}, ${placemarks[0].locality}, ${placemarks[0].country}'
            : 'Unknown location';
      });
    } catch (e) {
      print('Error getting location: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error getting location: $e')),
      );
    } finally {
      setState(() {
        _isGettingLocation = false;
      });
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatMMSS(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _pickImage(bool isSelfie) async {
    try {
      final cameraStatus = await Permission.camera.request();
      if (cameraStatus.isDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera permission is required to take photos.')),
        );
        return;
      }
      if (cameraStatus.isPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera permission is permanently denied.'),
            action: SnackBarAction(
              label: 'Open Settings',
              onPressed: () {
                openAppSettings();
              },
            ),
          ),
        );
        return;
      }

      final pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
      );

      if (pickedFile != null) {
        setState(() {
          if (isSelfie) {
            selfieImage = File(pickedFile.path);
          } else {
            vehicleImage = File(pickedFile.path);
          }
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No photo selected.')),
        );
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<bool> _checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      return connectivityResult != ConnectivityResult.none;
    } catch (e) {
      print('Error checking connectivity: $e');
      return false;
    }
  }

  Future<void> _toggleBreak() async {
    if (!_isCheckedIn || _currentAttendance == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You must be checked in to take a break.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final location = '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';

      if (!_isOnBreak) {
        // Start Break
        final request = BreakStartRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          sTime: time,
          sLocType: _currentAttendance!.locationType.toLowerCase(),
          sLoc: location,
        );

        final response = await AttendanceApi.startBreak(request);

        if (response.status == 'success') {
          setState(() {
            _isOnBreak = true;
            _breakStartTime = now;
            _currentAttendance!.isOnBreak = true;
            _currentAttendance!.currentBreakStartTime = now;
          });
          await _saveAttendanceStatus();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Break started successfully')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to start break: ${response.message}')),
          );
        }
      } else {
        // End Break
        final breakEndTime = DateTime.now();
        final duration = breakEndTime.difference(_breakStartTime!).inSeconds;
        final request = BreakEndRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          eLoc: location,
          eLocType: _currentAttendance!.locationType.toLowerCase(),
          eTime: time,
          brTime: _formatMMSS(Duration(seconds: duration)),
          breakTime: _formatMMSS(Duration(seconds: duration)),
          duration: duration,
        );

        final response = await AttendanceApi.endBreak(request);

        if (response.status == 'success') {
          final breakRecord = BreakRecord(
            startTime: _breakStartTime!,
            endTime: breakEndTime,
            startLocation: _currentAttendance!.location,
            endLocation: location,
            locationType: _currentAttendance!.locationType,
          );

          setState(() {
            _isOnBreak = false;
            _currentAttendance!.isOnBreak = false;
            _currentAttendance!.currentBreakStartTime = null;
            _currentAttendance!.totalBreakTime += duration;
            _currentAttendance!.breakRecords = [
              ..._currentAttendance!.breakRecords,
              breakRecord,
            ];
            _breakDuration = Duration.zero;
            _breakStartTime = null;
          });

          await _saveAttendanceStatus();
          await _saveAttendanceRecords();

          final breakUploadRequest = BreakUploadRequest(
            uid: _userData['uid'] ?? '128',
            cid: _userData['cid'] ?? '21472147',
            lt: _userData['lt'] ?? '1244',
            ln: _userData['ln'] ?? '4525',
            deviceId: _userData['deviceId'] ?? '1992',
            ledId: _userData['ledId'] ?? '1009',
            brTime: _formatMMSS(Duration(seconds: duration)),
          );

          final breakUploadResponse = await AttendanceApi.uploadBreakTime(breakUploadRequest);

          if (breakUploadResponse.status != 'success') {
            print('Failed to upload break time: ${breakUploadResponse.message}');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to upload break time: ${breakUploadResponse.message}')),
            );
          } else {
            print('Break time upload response: ${breakUploadResponse.message}');
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Break ended successfully')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to end break: ${response.message}')),
          );
        }
      }
    } catch (e) {
      print('Error during break toggle: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error during break toggle: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _submitAttendance() async {
    // Check if current time is after 9 AM for check-in
    final now = DateTime.now();
    if (isCheckIn && now.hour < 9) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Check-in is only allowed after 9 AM')),
      );
      return;
    }

    if (_isOnBreak) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cannot submit while on break.')),
      );
      return;
    }

    if (_selectedLocationType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a location type.')),
      );
      return;
    }

    if (selfieImage == null || vehicleImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please capture both selfie and vehicle meter images.')),
      );
      return;
    }

    if (kmController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter the KM reading.')),
      );
      return;
    }

    final hasConnection = await _checkConnectivity();
    if (!hasConnection) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No internet connection. Please try again later.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final time = DateFormat('HH:mm').format(now);
      final date = DateFormat('dd-MM-yyyy').format(now);
      final location = '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
      final km = kmController.text;

      if (isCheckIn) {
        // Check In
        final request = CheckInRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          inTime: time,
          inKm: km,
          inLocType: _selectedLocationType!.toLowerCase(),
          inLoc: location,
          inSelImg: selfieImage!.path,
          inKmImg: vehicleImage!.path,
          date: date,
        );

        final response = await AttendanceApi.checkIn(
          request,
          selfieImage: selfieImage,
          vehicleImage: vehicleImage,
        );

        if (response.status == 'success' && response.checkInData != null) {
          final checkInData = response.checkInData!;
          final attendanceRecord = AttendanceRecord(
            id: Uuid().v4(),
            checkInDate: now,
            checkInTime: TimeOfDay.fromDateTime(now),
            startingKm: double.parse(km),
            kmPhotoPath: checkInData.inKmImg ?? '',
            selfiePhotoPath: checkInData.inSelImg ?? '',
            location: location,
            locationType: _selectedLocationType!,
            latitude: _currentPosition?.latitude,
            longitude: _currentPosition?.longitude,
          );

          setState(() {
            _isCheckedIn = true;
            isCheckIn = false;
            _currentAttendance = attendanceRecord;
            _attendanceRecords = [..._attendanceRecords, attendanceRecord];
            selfieImage = null;
            vehicleImage = null;
            kmController.text = '0000';
            _selectedLocationType = null;
          });

          await _saveAttendanceStatus();
          await _saveAttendanceRecords();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Check-in successful')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Check-in failed: ${response.message}')),
          );
        }
      } else {
        // Check Out
        final request = CheckOutRequest(
          uid: _userData['uid'] ?? '128',
          cid: _userData['cid'] ?? '21472147',
          lt: _userData['lt'] ?? '1244',
          ln: _userData['ln'] ?? '4525',
          deviceId: _userData['deviceId'] ?? '1992',
          ledId: _userData['ledId'] ?? '1009',
          outTime: time,
          outKm: km,
          outLocType: _selectedLocationType!.toLowerCase(),
          outLoc: location,
          outSelImg: selfieImage!.path,
          outKmImg: vehicleImage!.path,
          date: date,
        );

        final response = await AttendanceApi.checkOut(
          request,
          selfieImage: selfieImage,
          vehicleImage: vehicleImage,
        );

        if (response.status == 'success' && response.checkOutData != null) {
          final checkOutData = response.checkOutData!;
          final totalKm = (double.parse(km) - _currentAttendance!.startingKm).toStringAsFixed(2);
          final checkInDateTime = DateTime(
            _currentAttendance!.checkInDate.year,
            _currentAttendance!.checkInDate.month,
            _currentAttendance!.checkInDate.day,
            _currentAttendance!.checkInTime.hour,
            _currentAttendance!.checkInTime.minute,
          );
          final checkOutDateTime = DateTime(
            now.year,
            now.month,
            now.day,
            TimeOfDay.fromDateTime(now).hour,
            TimeOfDay.fromDateTime(now).minute,
          );
          final totalTime = checkOutDateTime.difference(checkInDateTime);
          final totalWorkTime = totalTime - Duration(seconds: _currentAttendance!.totalBreakTime);
          final totalBreakTime = Duration(seconds: _currentAttendance!.totalBreakTime);

          setState(() {
            _currentAttendance!.checkOutTime = TimeOfDay.fromDateTime(now);
            _currentAttendance!.endingKm = double.parse(km);
            _currentAttendance!.checkOutKmPhotoPath = checkOutData.outKmImg;
            _currentAttendance!.checkOutSelfiePath = checkOutData.outSelImg;
            _currentAttendance!.checkOutLocation = location;
            _currentAttendance!.checkOutLocationType = _selectedLocationType;
            _isCheckedIn = false;
            isCheckIn = true;
            selfieImage = null;
            vehicleImage = null;
            kmController.text = '0000';
            _selectedLocationType = null;
            _currentAttendance = null;
          });

          await _saveAttendanceStatus();
          await _saveAttendanceRecords();

          // Upload break time
          final breakUploadRequest = BreakUploadRequest(
            uid: _userData['uid'] ?? '128',
            cid: _userData['cid'] ?? '21472147',
            lt: _userData['lt'] ?? '1244',
            ln: _userData['ln'] ?? '4525',
            deviceId: _userData['deviceId'] ?? '1992',
            ledId: _userData['ledId'] ?? '1009',
            brTime: _formatMMSS(totalBreakTime),
          );

          final breakUploadResponse = await AttendanceApi.uploadBreakTime(breakUploadRequest);

          if (breakUploadResponse.status != 'success') {
            print('Failed to upload break time: ${breakUploadResponse.message}');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to upload break time: ${breakUploadResponse.message}')),
            );
          } else {
            print('Break time upload response: ${breakUploadResponse.message}');
          }

          // Upload total time and KM (API type 47)
          final totalUploadRequest = TotalUploadRequest(
            uid: _userData['uid'] ?? '128',
            cid: _userData['cid'] ?? '21472147',
            lt: _userData['lt'] ?? '1244',
            ln: _userData['ln'] ?? '4525',
            deviceId: _userData['deviceId'] ?? '1992',
            ledId: _userData['ledId'] ?? '1009',
            totalTime: _formatMMSS(totalWorkTime),
            totalKm: totalKm,
          );
          print('=== TOTALS UPLOAD API CALL ===');
          print('Params: ${totalUploadRequest.toMap()}');

          try {
            final totalUploadResponse = await AttendanceApi.uploadTotals(totalUploadRequest);
            print('Total upload response: ${totalUploadResponse.status}, ${totalUploadResponse.message}');
            if (totalUploadResponse.status != 'success') {
              print('Failed to upload totals: ${totalUploadResponse.message}');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Warning: Failed to upload total time and KM. Check-out completed.')),
              );
            } else {
              print('Totals upload response: ${totalUploadResponse.message}');
            }
          } catch (e) {
            print('Error during totals upload: $e');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Warning: Failed to upload total time and KM due to server error. Check-out completed.')),
            );
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Check-out successful')),
          );

          // Show checkout summary in a popup
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(
                'Checkout Summary',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Work Time: ${_formatMMSS(totalWorkTime)}',
                    style: GoogleFonts.nunito(fontSize: 16),
                  ),
                  Text(
                    'Total Break Time: ${_formatMMSS(totalBreakTime)}',
                    style: GoogleFonts.nunito(fontSize: 16),
                  ),
                  Text(
                    'Total KM: $totalKm',
                    style: GoogleFonts.nunito(fontSize: 16),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'OK',
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Check-out failed: ${response.message}')),
          );
        }
      }
    } catch (e) {
      print('Error during attendance submission: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error during attendance submission: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar( 
          leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Attendance',
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: primaryColor,
          ),
        ),
        centerTitle: false,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date field
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Date',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                  Text(
                    dateController.text,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            // Check In / Check Out toggle
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (!_isCheckedIn) {
                        setState(() {
                          isCheckIn = true;
                        });
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isCheckIn ? primaryColor : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(8),
                          bottomLeft: Radius.circular(8),
                        ),
                        border: Border.all(color: primaryColor),
                      ),
                      child: Center(
                        child: Text(
                          'Check In',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            color: isCheckIn ? Colors.white : primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_isCheckedIn) {
                        setState(() {
                          isCheckIn = false;
                        });
                      }
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !isCheckIn ? primaryColor : Colors.white,
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(8),
                          bottomRight: Radius.circular(8),
                        ),
                        border: Border.all(color: primaryColor),
                      ),
                      child: Center(
                        child: Text(
                          'Check Out',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            color: !isCheckIn ? Colors.white : primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),

            // In Time field
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'In Time',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _setCurrentDateTime, // Refresh time on tap
                    child: Text(
                      timeController.text,
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),

            // Location field
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.location_on, color: primaryColor, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      locationController.text.isNotEmpty
                          ? locationController.text
                          : 'Location',
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        color: locationController.text.isNotEmpty
                            ? Colors.black87
                            : Colors.grey[600],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_isGettingLocation)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: _getCurrentLocation,
                      child: Icon(Icons.refresh, color: primaryColor, size: 20),
                    ),
                ],
              ),
            ),
            SizedBox(height: 16),

            // Location Type dropdown
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedLocationType,
                  hint: Row(
                    children: [
                      Icon(Icons.location_on, color: primaryColor, size: 20),
                      SizedBox(width: 12),
                      Text(
                        'Location Type',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                  isExpanded: true,
                  items: _locationTypes.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(
                        value,
                        style: GoogleFonts.nunito(fontSize: 16),
                      ),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedLocationType = newValue;
                    });
                  },
                  icon: Icon(Icons.keyboard_arrow_down, color: primaryColor),
                ),
              ),
            ),
            SizedBox(height: 16),

            // Break toggle (only show when checked in)
            if (_isCheckedIn)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, color: primaryColor, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Break (${_formatMMSS(_breakDuration)} / 2:00:00)',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _isLoading ? null : _toggleBreak,
                      child: Container(
                        width: 50,
                        height: 28,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: _isOnBreak ? primaryColor : Colors.grey[300],
                        ),
                        child: AnimatedAlign(
                          duration: Duration(milliseconds: 200),
                          alignment: _isOnBreak ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            width: 24,
                            height: 24,
                            margin: EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            SizedBox(height: 24),

            // Starting KM field
            Text(
              _isCheckedIn ? 'Ending KM' : 'Starting KM',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: primaryColor),
              ),
              child: TextField(
                controller: kmController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: '12490',
                  hintStyle: GoogleFonts.nunito(
                    fontSize: 16,
                    color: Colors.grey[400],
                  ),
                ),
                style: GoogleFonts.nunito(fontSize: 16),
              ),
            ),
            SizedBox(height: 24),

            // Take selfie section
            Text(
              'Take selfie',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            GestureDetector(
              onTap: () => _pickImage(true),
              child: Container(
                width: double.infinity,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: primaryColor,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
                child: selfieImage != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    selfieImage!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image,
                      size: 40,
                      color: Colors.grey[400],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Image',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),

            // Vehicle Meter Image section
            Text(
              'Vehicle Meter Image',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            GestureDetector(
              onTap: () => _pickImage(false),
              child: Container(
                width: double.infinity,
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: primaryColor,
                    style: BorderStyle.solid,
                    width: 1,
                  ),
                ),
                child: vehicleImage != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    vehicleImage!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image,
                      size: 40,
                      color: Colors.grey[400],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Image',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading || _isOnBreak ? null : _submitAttendance,
                style: ElevatedButton.styleFrom(
                  backgroundColor: orangeColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : Text(
                  'Save',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Status information (if checked in)
            if (_isCheckedIn) ...[
              SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _isOnBreak ? orangeColor.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isOnBreak ? orangeColor : Colors.green,
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isOnBreak ? 'On Break' : 'Checked In',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _isOnBreak ? orangeColor : Colors.green[700],
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Check-in Time: ${_currentAttendance!.checkInTime.format(context)}',
                      style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[700]),
                    ),
                    if (_currentAttendance!.totalBreakTime > 0)
                      Text(
                        'Total Break Time: ${_formatMMSS(Duration(seconds: _currentAttendance!.totalBreakTime))}',
                        style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[700]),
                      ),
                    if (_isOnBreak)
                      Text(
                        'Current Break: ${_formatMMSS(_breakDuration)} / 2:00:00',
                        style: GoogleFonts.nunito(fontSize: 14, color: orangeColor),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}