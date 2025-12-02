import 'package:microfinsoft_flutter/models/printer_service.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrinterSetupScreen extends StatefulWidget {
  const PrinterSetupScreen({super.key});

  @override
  _PrinterSetupScreenState createState() => _PrinterSetupScreenState();
}

class _PrinterSetupScreenState extends State<PrinterSetupScreen> {
  List<BluetoothInfo> _devices = [];
  String? _selectedMac;
  String? _selectedName;

  /// Stored as 58 (2-inch) or 80 (3-inch)
  int? _selectedPaperSize;

  String _statusMessage = "";

  @override
  void initState() {
    super.initState();
    _loadSavedPrinter();
    _scanDevices();
  }

  // ------------------------------------------------------------------
  // Load saved printer from SharedPreferences
  // ------------------------------------------------------------------
  Future<void> _loadSavedPrinter() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedMac = prefs.getString("printer_mac");
      _selectedName = prefs.getString("printer_name");
      _selectedPaperSize = prefs.getInt("receipt_size"); // 58 or 80
    });

    if (_selectedMac != null && _selectedPaperSize != null) {
      PrinterService.instance.setMac(_selectedMac!);
      PrinterService.instance.paperSize =
          _selectedPaperSize == 80 ? PaperSize.mm80 : PaperSize.mm58;
    }
  }

  // ------------------------------------------------------------------
  // Save printer selection
  // ------------------------------------------------------------------
  Future<void> _savePrinter(String name, String mac, int paperSize) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString("printer_mac", mac);
    await prefs.setString("printer_name", name);

    /// Store 58 for 2-inch, 80 for 3-inch
    await prefs.setInt("receipt_size", paperSize);

    PrinterService.instance.setMac(mac);
    PrinterService.instance.paperSize =
        (paperSize == 80) ? PaperSize.mm80 : PaperSize.mm58;
  }

  // ------------------------------------------------------------------
  // Permissions
  // ------------------------------------------------------------------
  Future<void> _checkPermissions() async {
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();
  }

  // ------------------------------------------------------------------
  // Scan paired devices
  // ------------------------------------------------------------------
  Future<void> _scanDevices() async {
    await _checkPermissions();

    bool isOn = await PrintBluetoothThermal.bluetoothEnabled;
    if (!isOn) {
      setState(() => _statusMessage = "Please enable Bluetooth");
      return;
    }

    final list = await PrintBluetoothThermal.pairedBluetooths;
    setState(() {
      _devices = list ?? [];
    });
  }

  // ------------------------------------------------------------------
  // Connect to printer
  // ------------------------------------------------------------------
  Future<void> _connectPrinter() async {
    if (_selectedPaperSize == null) {
      setState(() => _statusMessage = "Please select paper size first ❌");
      return;
    }
    if (_selectedMac == null) {
      setState(() => _statusMessage = "No printer selected ❌");
      return;
    }

    PrinterService.instance.paperSize =
        _selectedPaperSize == 80 ? PaperSize.mm80 : PaperSize.mm58;

    await PrinterService.instance.disconnect();
    bool ok = await PrinterService.instance.connect(_selectedMac!);

    if (ok) {
      await _savePrinter(_selectedName ?? "", _selectedMac!, _selectedPaperSize!);
    }

    setState(() {
      _statusMessage = ok ? "Printer Connected ✅" : "Failed to connect ❌";
    });
  }

  // ------------------------------------------------------------------
  // Disconnect printer
  // ------------------------------------------------------------------
  Future<void> _disconnectPrinter() async {
    await PrinterService.instance.disconnect();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove("printer_mac");
    await prefs.remove("printer_name");
    await prefs.remove("receipt_size");

    setState(() {
      _selectedMac = null;
      _selectedName = null;
      _selectedPaperSize = null;
      _statusMessage = "Printer disconnected ❌";
    });
  }

  // ------------------------------------------------------------------
  // Printer list bottom sheet
  // ------------------------------------------------------------------
  void _showDeviceSelector() {
    if (_devices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No paired devices found")),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (_) {
        return ListView(
          children: _devices
              .map((d) => ListTile(
                    leading: const Icon(Icons.print),
                    title: Text(d.name),
                    subtitle: Text(d.macAdress),
                    onTap: () {
                      setState(() {
                        _selectedMac = d.macAdress;
                        _selectedName = d.name;
                      });
                      Navigator.pop(context);
                    },
                  ))
              .toList(),
        );
      },
    );
  }

  // ------------------------------------------------------------------
  // UI button for paper size
  // ------------------------------------------------------------------
  Widget _paperSizeButton(String label, int size) {
    final selected = _selectedPaperSize == size;

    return GestureDetector(
      onTap: () async {
        setState(() => _selectedPaperSize = size);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt("receipt_size", size);

        PrinterService.instance.paperSize =
            size == 80 ? PaperSize.mm80 : PaperSize.mm58;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Paper size set: $label")),
        );
      },
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xff1A237E) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Printer Setup"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: const [
              Icon(Icons.bluetooth),
              SizedBox(width: 8),
              Text("Paired Device", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))
            ]),

            const SizedBox(height: 8),

            GestureDetector(
              onTap: _showDeviceSelector,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  (_selectedName != null && _selectedMac != null)
                      ? "${_selectedName!} (${_selectedMac!})"
                      : "Select Device",
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff1A237E)),
                    onPressed: _connectPrinter,
                    child: const Text("Connect", style: TextStyle(color: Colors.white)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff1A237E)),
                    onPressed: _disconnectPrinter,
                    child: const Text("Disconnect", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text("Receipt Printer", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),

            const SizedBox(height: 12),

            Row(
              children: [
                _paperSizeButton("2 inch", 58),
                const SizedBox(width: 20),
                _paperSizeButton("3 inch", 80),
              ],
            ),

            const SizedBox(height: 20),

            if (_statusMessage.isNotEmpty)
              Text(
                _statusMessage,
                style: TextStyle(
                  color: _statusMessage.contains("✅") ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
