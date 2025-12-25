import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:microfinsoft_flutter/models/Service/attendance_api.dart';
import 'package:microfinsoft_flutter/models/attendance_model.dart';
import 'package:microfinsoft_flutter/staff/loginscreen.dart';
import 'package:microfinsoft_flutter/staff/menu_screens/HOME/staffdashboard.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';
import 'package:easy_localization/easy_localization.dart';

class Attendance extends StatefulWidget {
  final String token;
  final String uid;
  final String cid;
  final String name;
  final String mobile;

  const Attendance({
    super.key,
    required this.token,
    required this.uid,
    required this.cid,
    required this.name,
    required this.mobile,
  });

  @override
  State<Attendance> createState() => _AttendanceState();
}

class _AttendanceState extends State<Attendance> {
  final Color primaryColor = const Color(0xFF1A237E);
  final Color orangeColor = const Color(0xFF704398);
  bool isCheckIn = true;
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
    'Field Work',
  ];

  // Break timer variables
  Timer? _breakTimer;
  Duration _breakDuration = Duration.zero;
  bool _isOnBreak = false;
  DateTime? _breakStartTime;
  static const int maxBreakDurationSeconds = 2 * 60 * 60;

  // API related variables
  bool _isLoading = false;
  Map<String, String> _userData = {};

  // Timer for auto-refreshing time and auto-logout
  Timer? _timeRefreshTimer;
  Timer? _autoLogoutTimer;

  @override
  void initState() {
    super.initState();
    print('📱 Attendance Screen Initialized');
    print('Token: ${widget.token}');
    print('UID: ${widget.uid}');
    print('CID: ${widget.cid}');
    print('Name: ${widget.name}');
    print('Mobile: ${widget.mobile}');

    _loadUserData();
    _loadAttendanceStatus();
    _loadAttendanceRecords();
    _setCurrentDateTime();
    _checkLocationPermission();
    _startTimer();
    _startTimeRefresh();
    _startAutoLogoutCheck();
  }

  @override
  void dispose() {
    _breakTimer?.cancel();
    _timeRefreshTimer?.cancel();
    _autoLogoutTimer?.cancel();
    kmController.dispose();
    dateController.dispose();
    timeController.dispose();
    locationController.dispose();
    super.dispose();
  }

  void _startTimeRefresh() {
    _timeRefreshTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      _setCurrentDateTime();
    });
  }

  void _startAutoLogoutCheck() {
    _autoLogoutTimer = Timer.periodic(Duration(minutes: 1), (timer) {
      final now = DateTime.now();
      if (_isCheckedIn && now.hour >= 22) {
        _autoLogout();
      }
    });
  }

  Future<void> _autoLogout() async {
    if (!_isCheckedIn || _currentAttendance == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final date = DateFormat('dd-MM-yyyy').format(now);
      final location =
          '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
      final km = kmController.text.isNotEmpty ? kmController.text : '0000';

      final request = CheckOutRequest(
        uid: _userData['uid'] ?? '',
        cid: _userData['cid'] ?? '',
        lt: _userData['lt'] ?? '',
        ln: _userData['ln'] ?? '',
        deviceId: _userData['deviceId'] ?? '',
        ledId: _userData['ledId'] ?? '',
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
        final totalKm = (double.parse(km) - _currentAttendance!.startingKm)
            .toStringAsFixed(2);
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
        final totalWorkTime =
            totalTime - Duration(seconds: _currentAttendance!.totalBreakTime);
        final totalBreakTime = Duration(
          seconds: _currentAttendance!.totalBreakTime,
        );

        setState(() {
          _currentAttendance!.checkOutTime = TimeOfDay.fromDateTime(now);
          _currentAttendance!.endingKm = double.parse(km);
          _currentAttendance!.checkOutKmPhotoPath = checkOutData.outKmImg;
          _currentAttendance!.checkOutSelfiePath = checkOutData.outSelImg;
          _currentAttendance!.checkOutLocation = location;
          _currentAttendance!.checkOutLocationType =
              _currentAttendance!.locationType;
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
          lt: _userData['lt'] ?? '',
          ln: _userData['ln'] ?? '',
          deviceId: _userData['deviceId'] ?? '',
          ledId: _userData['ledId'] ?? '',
          brTime: _formatMMSS(totalBreakTime),
        );

        final breakUploadResponse = await AttendanceApi.uploadBreakTime(
          breakUploadRequest,
        );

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

        final totalUploadResponse = await AttendanceApi.uploadTotals(
          totalUploadRequest,
        );

        if (totalUploadResponse.status != 'success') {
          print('Failed to upload totals: ${totalUploadResponse.message}');
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('auto_checkout_after_10pm'.tr())),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${'auto_checkout_failed'.tr()}: ${response.message}',
            ),
          ),
        );
      }
    } catch (e) {
      print('Error during auto check-out: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${'error_during_auto_checkout'.tr()}: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _setCurrentDateTime() {
    final now = DateTime.now();
    setState(() {
      dateController.text = DateFormat('dd-MM-yyyy').format(now);
      timeController.text = DateFormat('HH:mm').format(now);
    });
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataString = prefs.getString('user_data');

    if (userDataString != null) {
      try {
        final userDataMap = json.decode(userDataString);
        print('📱 Loaded user data from storage: $userDataMap');

        // Store the full user data map for Dashboard
        final fullUserData = userDataMap;

        setState(() {
          _userData = {
            'uid': widget.uid.isNotEmpty
                ? widget.uid
                : (fullUserData['uid']?.toString() ?? '128'),
            'cid': widget.cid.isNotEmpty
                ? widget.cid
                : (fullUserData['cid']?.toString() ?? '21472147'),
            'ledId': fullUserData['led_id']?.toString() ?? '1009',
            'lt': fullUserData['lt']?.toString() ?? '1244',
            'ln': fullUserData['ln']?.toString() ?? '4525',
            'deviceId': fullUserData['device_id']?.toString() ?? '1992',
            'token': widget.token.isNotEmpty
                ? widget.token
                : (fullUserData['token']?.toString() ?? ''),
            'name': widget.name.isNotEmpty
                ? widget.name
                : (fullUserData['name']?.toString() ?? ''),
            'mobile': widget.mobile.isNotEmpty
                ? widget.mobile
                : (fullUserData['mobile']?.toString() ?? ''),
            'fullData': fullUserData, // Store entire object for Dashboard
          };
        });

        print('✅ Final _userData: $_userData');
      } catch (e) {
        print('❌ Error parsing user data: $e');
        _setDefaultUserData();
      }
    } else {
      _setDefaultUserData();
    }
  }

  void _setDefaultUserData() {
    setState(() {
      _userData = {
        'uid': widget.uid.isNotEmpty ? widget.uid : '128',
        'cid': widget.cid.isNotEmpty ? widget.cid : '21472147',
        'ledId': '1009',
        'lt': '1244',
        'ln': '4525',
        'deviceId': '1992',
        'token': widget.token,
        'name': widget.name,
        'mobile': widget.mobile,
      };
    });
  }

  Future<void> _loadAttendanceRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final recordsJson = prefs.getString('attendanceRecords');
    if (recordsJson != null) {
      try {
        final List<dynamic> recordsList = json.decode(recordsJson);
        setState(() {
          _attendanceRecords = recordsList
              .map(
                (data) =>
                    AttendanceRecord.fromMap(Map<String, dynamic>.from(data)),
              )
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
        final attendanceRecord = AttendanceRecord.fromMap(
          Map<String, dynamic>.from(currentAttendanceMap),
        );
        setState(() {
          _isCheckedIn = isCheckedIn;
          _currentAttendance = attendanceRecord;
          if (_isCheckedIn) {
            isCheckIn = false;
            if (_currentAttendance!.isOnBreak &&
                _currentAttendance!.currentBreakStartTime != null) {
              _isOnBreak = true;
              _breakStartTime = _currentAttendance!.currentBreakStartTime;
              _breakDuration = DateTime.now().difference(_breakStartTime!);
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
          isCheckIn = false;
        }
      });
    }
  }

  void _startTimer() {
    _breakTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_isOnBreak && _breakStartTime != null) {
        setState(() {
          _breakDuration = DateTime.now().difference(_breakStartTime!);
          if (_breakDuration.inSeconds >= maxBreakDurationSeconds) {
            _endBreakDueToLimit();
          }
        });
      }
    });
  }

  Future<void> _endBreakDueToLimit() async {
    if (!_isOnBreak || _currentAttendance == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final location =
          '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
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

        final breakUploadResponse = await AttendanceApi.uploadBreakTime(
          breakUploadRequest,
        );

        if (breakUploadResponse.status != 'success') {
          print('Failed to upload break time: ${breakUploadResponse.message}');
        }

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('break_ended_auto_2hrs'.tr())));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${'failed_to_end_break'.tr()}: ${response.message}'),
          ),
        );
      }
    } catch (e) {
      print('Error during break auto-end: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${'error_during_break_auto_end'.tr()}: $e')),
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
        SnackBar(content: Text('location_services_disabled'.tr())),
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('location_permissions_denied'.tr())),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('location_permissions_permanently_denied'.tr()),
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
        SnackBar(content: Text('${'error_getting_location'.tr()}: $e')),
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
          SnackBar(content: Text('camera_permission_required'.tr())),
        );
        return;
      }
      if (cameraStatus.isPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('camera_permission_permanently_denied'.tr()),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('no_photo_selected'.tr())));
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${'error_picking_image'.tr()}: $e')),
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
        SnackBar(content: Text('must_be_checked_in_for_break'.tr())),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      final time = DateFormat('HH:mm').format(now);
      final location =
          '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';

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
            SnackBar(content: Text('break_started_successfully'.tr())),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${'failed_to_start_break'.tr()}: ${response.message}',
              ),
            ),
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

          final breakUploadResponse = await AttendanceApi.uploadBreakTime(
            breakUploadRequest,
          );

          if (breakUploadResponse.status != 'success') {
            print(
              'Failed to upload break time: ${breakUploadResponse.message}',
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${'failed_to_upload_break_time'.tr()}: ${breakUploadResponse.message}',
                ),
              ),
            );
          } else {
            print('Break time upload response: ${breakUploadResponse.message}');
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('break_ended_successfully'.tr())),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${'failed_to_end_break'.tr()}: ${response.message}',
              ),
            ),
          );
        }
      }
    } catch (e) {
      print('Error during break toggle: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${'error_during_break_toggle'.tr()}: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _setApprovalPendingFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_pending_approval', true);
      print('✅ Set has_pending_approval flag to TRUE');
    } catch (e) {
      print('❌ Error setting approval pending flag: $e');
    }
  }

  Future<void> _clearApprovalPendingFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_pending_approval', false);
      print('✅ Set has_pending_approval flag to FALSE');
    } catch (e) {
      print('❌ Error clearing approval pending flag: $e');
    }
  }

  Future<void> _submitAttendance() async {
    // Check if current time is after 9 AM for check-in
    final now = DateTime.now();
    if (isCheckIn && now.hour < 9) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('checkin_only_after_9am'.tr())));
      return;
    }

    if (_isOnBreak) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('cannot_submit_on_break'.tr())));
      return;
    }

    if (_selectedLocationType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('please_select_location_type'.tr())),
      );
      return;
    }

    if (selfieImage == null || vehicleImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('please_capture_selfie_and_meter'.tr())),
      );
      return;
    }

    if (kmController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('please_enter_km_reading'.tr())));
      return;
    }

    final hasConnection = await _checkConnectivity();
    if (!hasConnection) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('no_internet_connection'.tr())));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final time = DateFormat('HH:mm').format(now);
      final date = DateFormat('dd-MM-yyyy').format(now);
      final location =
          '${_currentPosition?.latitude ?? 0},${_currentPosition?.longitude ?? 0}';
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

          // Set approval pending flag when check-in is successful
          await _setApprovalPendingFlag();

          // Show success popup based on API response
          _showCheckInSuccessPopup(response.message ?? 'Check-in successful');
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${'checkin_failed'.tr()}: ${response.message}'),
            ),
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
          final totalKm = (double.parse(km) - _currentAttendance!.startingKm)
              .toStringAsFixed(2);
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
          final totalWorkTime =
              totalTime - Duration(seconds: _currentAttendance!.totalBreakTime);
          final totalBreakTime = Duration(
            seconds: _currentAttendance!.totalBreakTime,
          );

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

          // Clear approval pending flag when checking out
          await _clearApprovalPendingFlag();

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

          final breakUploadResponse = await AttendanceApi.uploadBreakTime(
            breakUploadRequest,
          );

          if (breakUploadResponse.status != 'success') {
            print(
              'Failed to upload break time: ${breakUploadResponse.message}',
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  '${'failed_to_upload_break_time'.tr()}: ${breakUploadResponse.message}',
                ),
              ),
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
            final totalUploadResponse = await AttendanceApi.uploadTotals(
              totalUploadRequest,
            );
            print(
              'Total upload response: ${totalUploadResponse.status}, ${totalUploadResponse.message}',
            );
            if (totalUploadResponse.status != 'success') {
              print('Failed to upload totals: ${totalUploadResponse.message}');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('warning_failed_upload_time_km'.tr())),
              );
            } else {
              print('Totals upload response: ${totalUploadResponse.message}');
            }
          } catch (e) {
            print('Error during totals upload: $e');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('warning_failed_upload_server_error'.tr()),
              ),
            );
          }

          // Show checkout success popup
          _showCheckOutSuccessPopup(totalWorkTime, totalBreakTime, totalKm);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${'checkout_failed'.tr()}: ${response.message}'),
            ),
          );
        }
      }
    } catch (e) {
      print('Error during attendance submission: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'error_during_attendance_submission'.tr()}: $e'),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Show check-in success popup based on API response
  void _showCheckInSuccessPopup(String message) {
    final bool needsApproval =
        message.toLowerCase().contains('approval') ||
        message.toLowerCase().contains('pending') ||
        message.toLowerCase().contains('waiting');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          title: Text(
            needsApproval ? 'Check-In Submitted' : 'Check-In Successful',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.bold,
              color: needsApproval ? Colors.orange : Colors.green,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                needsApproval ? Icons.timer : Icons.check_circle,
                size: 48,
                color: needsApproval ? Colors.orange : Colors.green,
              ),
              SizedBox(height: 16),
              Text(
                needsApproval
                    ? 'Your attendance has been submitted successfully and is pending admin approval.'
                    : 'Your check-in was successful!',
                style: GoogleFonts.nunito(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              if (needsApproval) ...[
                SizedBox(height: 8),
                Text(
                  'Please wait for admin approval to continue using the app.',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();

                // Extract the full user data for Dashboard
                final fullUserData = _userData['fullData'] ?? {};

                // Navigate back to Dashboard with proper parameters
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => Dashboard(
                      token: _userData['token'] ?? widget.token,
                      name: _userData['name'] ?? widget.name,
                      uid: _userData['uid'] ?? widget.uid,
                      userData: fullUserData is Map
                          ? fullUserData
                          : {'uid': widget.uid, 'cid': widget.cid},
                      mobile: _userData['mobile'] ?? widget.mobile,
                      cid: _userData['cid'] ?? widget.cid,
                    ),
                  ),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Text(
                'OK',
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Show checkout success popup
  void _showCheckOutSuccessPopup(
    Duration totalWorkTime,
    Duration totalBreakTime,
    String totalKm,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Check-Out Successful',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.check_circle, size: 48, color: Colors.green),
            SizedBox(height: 16),
            Text(
              'Total Work Time: ${_formatMMSS(totalWorkTime)}',
              style: GoogleFonts.nunito(fontSize: 16),
            ),
            Text(
              'Total Break Time: ${_formatMMSS(totalBreakTime)}',
              style: GoogleFonts.nunito(fontSize: 16),
            ),
            Text('Total KM: $totalKm', style: GoogleFonts.nunito(fontSize: 16)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);

              // Extract the full user data for Dashboard
              final fullUserData = _userData['fullData'] ?? {};

              // Navigate back to Dashboard with proper parameters
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(
                  builder: (context) => Dashboard(
                    token: _userData['token'] ?? widget.token,
                    name: _userData['name'] ?? widget.name,
                    uid: _userData['uid'] ?? widget.uid,
                    userData: fullUserData is Map
                        ? fullUserData
                        : {'uid': widget.uid, 'cid': widget.cid},
                    mobile: _userData['mobile'] ?? widget.mobile,
                    cid: _userData['cid'] ?? widget.cid,
                  ),
                ),
                (route) => false,
              );
            },
            child: Text(
              'OK',
              style: GoogleFonts.nunito(fontSize: 16, color: primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () {
            // Navigate back to Dashboard with proper parameters
            // final fullUserData = _userData['fullData'] ?? {};
            // Navigator.of(context).pushAndRemoveUntil(
            //   MaterialPageRoute(
            //     builder: (context) => Dashboard(
            //       token: _userData['token'] ?? widget.token,
            //       name: _userData['name'] ?? widget.name,
            //       uid: _userData['uid'] ?? widget.uid,
            //       userData: fullUserData is Map ? fullUserData : {'uid': widget.uid, 'cid': widget.cid},
            //       mobile: _userData['mobile'] ?? widget.mobile,
            //       cid: _userData['cid'] ?? widget.cid,
            //     ),
            //   ),
            //   (route) => false,
            // );

            Navigator.pop(context);
          },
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: isCheckIn
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFFBC5EBE),
                                  const Color(0xFF6E4297),
                                ],
                              )
                            : null,
                        color: isCheckIn ? null : Colors.white,
                        borderRadius: const BorderRadius.only(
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
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: !isCheckIn
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFFBC5EBE),
                                  const Color(0xFF6E4297),
                                ],
                              )
                            : null,
                        color: !isCheckIn ? null : Colors.white,
                        borderRadius: const BorderRadius.only(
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
                    onTap: _setCurrentDateTime,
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
                          alignment: _isOnBreak
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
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
                          Icon(Icons.image, size: 40, color: Colors.grey[400]),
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
                          Icon(Icons.image, size: 40, color: Colors.grey[400]),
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
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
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
                  color: _isOnBreak
                      ? orangeColor.withOpacity(0.1)
                      : Colors.green.withOpacity(0.1),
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
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    if (_currentAttendance!.totalBreakTime > 0)
                      Text(
                        'Total Break Time: ${_formatMMSS(Duration(seconds: _currentAttendance!.totalBreakTime))}',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                    if (_isOnBreak)
                      Text(
                        'Current Break: ${_formatMMSS(_breakDuration)} / 2:00:00',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: orangeColor,
                        ),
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
