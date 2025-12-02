
import 'package:microfinsoft_flutter/models/Service/themeprovider.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  String _selectedLanguage = "English";
  bool _isDarkTheme = false; // Light theme is default
  late ThemeProvider _themeProvider;

  // Map of display language -> Locale
  final Map<String, Locale> languages = {
    "English": Locale('en'),
    "தமிழ்": Locale('ta'),
    "ಕನ್ನಡ": Locale('kn'),
    "മലയാളം": Locale('ml'),
    "తెలుగు": Locale('te'),
    "हिन्दी": Locale('hi'),
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize _themeProvider after the widget is inserted into the tree
    _themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    _isDarkTheme = _themeProvider.themeMode == ThemeMode.dark;
  }

  void _changeLanguage(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text("Select Language"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: languages.keys.map((lang) {
                return ListTile(
                  title: Text(lang),
                  onTap: () => Navigator.pop(context, lang),
                );
              }).toList(),
            ),
          ),
        );
      },
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _selectedLanguage = result;
      });

      // Set the locale dynamically
      context.setLocale(languages[result]!);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Language changed to $_selectedLanguage")),
      );
    }
  }

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          title: const Text("Select Theme"),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: const Text("Light"),
                  trailing: Switch(
                    value: !_isDarkTheme,
                    onChanged: (value) {
                      setState(() {
                        _isDarkTheme = !value;
                      });
                      _themeProvider.toggleTheme(!value);
                      Navigator.pop(context);
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _isDarkTheme = false;
                    });
                    _themeProvider.toggleTheme(false);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  title: const Text("Dark"),
                  trailing: Switch(
                    value: _isDarkTheme,
                    onChanged: (value) {
                      setState(() {
                        _isDarkTheme = value;
                      });
                      _themeProvider.toggleTheme(value);
                      Navigator.pop(context);
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _isDarkTheme = true;
                    });
                    _themeProvider.toggleTheme(true);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: Theme.of(context).appBarTheme.elevation,
        shadowColor: Theme.of(context).appBarTheme.shadowColor,
        leading: BackButton(color: Theme.of(context).iconTheme.color),
        title: Text(
          "App Settings",
          style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(fontSize: width * 0.06),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: width * 0.04,
          vertical: height * 0.015,
        ),
        child: Column(
          children: [
            // App Language
            InkWell(
              onTap: () => _changeLanguage(context),
              child: _buildSettingItem(
                context,
                icon: Icons.language,
                text: "App language ($_selectedLanguage)",
              ),
            ),
            SizedBox(height: height * 0.015),

            // Theme
            InkWell(
              onTap: () => _showThemeDialog(context),
              child: _buildSettingItem(
                context,
                icon: Icons.color_lens_sharp,
                text: "Theme (${_isDarkTheme ? 'Dark' : 'Light'})",
              ),
            ),
            SizedBox(height: height * 0.015),

            // Update
            _buildSettingItem(
              context,
              icon: Icons.system_update_alt,
              text: "Update",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingItem(BuildContext context,
      {required IconData icon, required String text, Widget? trailing}) {
    final width = MediaQuery.of(context).size.width;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.04,
        vertical: width * 0.03,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).primaryColor.withOpacity(0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).iconTheme.color),
          SizedBox(width: width * 0.03),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: width * 0.045),
            ),
          ),
          trailing ??
              Icon(Icons.arrow_forward_ios,
                  color: Theme.of(context).iconTheme.color, size: 18),
        ],
      ),
    );
  }
}