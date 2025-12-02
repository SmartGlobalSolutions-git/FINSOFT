import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TempIDDetailView extends StatelessWidget {
  const TempIDDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery
        .of(context)
        .size
        .height;
    final width = MediaQuery
        .of(context)
        .size
        .width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon:Icon(Icons.arrow_back, color: Color(0xff1A237E)),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          "temp ID detail view",
          style: GoogleFonts.nunito(
            color: Color(0xff1A237E),
            fontSize: width * 0.050,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(width * 0.05),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "temp ID Details",
              style: GoogleFonts.nunito(
                fontSize: width * 0.045,
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: height * 0.02),

            // Card with black outline
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: BorderSide(color: Colors.black, width: 1),
              ),
              child: Padding(
                padding: EdgeInsets.all(width * 0.04),
                child: Column(
                  children: [
                    buildDetailRow("CL NO", "5981", width),
                    buildDetailRow("Sub Name", "BASKAR V", width),
                    buildDetailRow("Address", "Sulur", width),
                    buildDetailRow("CL NO", "VJA5981", width),
                    buildDetailRow("Mobile", "8248278401", width),
                    buildDetailRow("Scheme", "VJA/46", width),
                    buildDetailRow("Join Date", "20-09-2025",width),
                    buildDetailRow("Route", "RS Puram", width),
                    buildDetailRow("Agent 1", "Selva kumar", width),
                    buildDetailRow("Agent 2", "Dinesh", width),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable Row builder
  Widget buildDetailRow(String title, String value, double width) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: width * 0.02),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black,
              ),
            ),
          ),

          Expanded(
            flex: 4,
            child: Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}