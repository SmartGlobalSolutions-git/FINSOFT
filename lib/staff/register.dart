import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String? _branch; // for Yes/No radio buttons

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF1A237E); // deep blue
    final Size size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: primaryColor,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              // Logo
              Center(
                child: Image.asset(
                  "assets/logo.png", // replace with your logo
                  height: 120,
                ),
              ),
              const SizedBox(height: 20),

              // Welcome texts
              Text(
                "Welcome Back!",
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                "Create a new account",
                style: GoogleFonts.nunito(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 30),

              // White card
              Container(
                width: size.width,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Company name
                    TextField(
                      style: GoogleFonts.nunito(),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.business, color: Colors.grey),
                        hintText: "Company name",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Customer name
                    TextField(
                      style: GoogleFonts.nunito(),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.person, color: Colors.grey),
                        hintText: "Customer name",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Mobile number
                    TextField(
                      style: GoogleFonts.nunito(),
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.phone_android, color: Colors.grey),
                        hintText: "Mobile number",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // GST number
                    TextField(
                      style: GoogleFonts.nunito(),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.receipt_long, color: Colors.grey),
                        hintText: "GST number",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Branch question
                    Text(
                      "Do you have any branch?",
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Radio<String>(
                          value: "Yes",
                          groupValue: _branch,
                          activeColor: Colors.deepPurple,
                          onChanged: (value) {
                            setState(() {
                              _branch = value;
                            });
                          },
                        ),
                        Text("Yes", style: GoogleFonts.nunito()),

                        const SizedBox(width: 20),

                        Radio<String>(
                          value: "No",
                          groupValue: _branch,
                          activeColor: Colors.deepPurple,
                          onChanged: (value) {
                            setState(() {
                              _branch = value;
                            });
                          },
                        ),
                        Text("No", style: GoogleFonts.nunito()),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Email ID
                    TextField(
                      style: GoogleFonts.nunito(),
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.email, color: Colors.grey),
                        hintText: "Email ID",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Address
                    TextField(
                      style: GoogleFonts.nunito(),
                      maxLines: 2,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.home, color: Colors.grey),
                        hintText: "Address",
                        hintStyle: GoogleFonts.nunito(color: Colors.grey),
                        filled: true,
                        fillColor: const Color(0xFFF5F5F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Register button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          "Register",
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
