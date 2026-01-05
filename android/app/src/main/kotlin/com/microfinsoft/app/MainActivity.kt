package com.microfinsoft.app

import android.text.Layout
import android.util.Log
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// ZCS SDK Imports
import com.zcs.sdk.DriverManager
import com.zcs.sdk.Printer
import com.zcs.sdk.print.PrnStrFormat
import com.zcs.sdk.print.PrnTextFont
import com.zcs.sdk.print.PrnTextStyle

class MainActivity: FlutterFragmentActivity() {

    private val CHANNEL = "zcs_printer_channel"
    private val TAG = "ZCS_PRINTER"

    private var printer: Printer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        initPrinter()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    "isZcsAvailable" -> result.success(printer != null)

                    "printText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val ok = printPlainText(text)
                        result.success(ok)
                    }

                    "printReceipt" -> {
                        val ok = printSampleReceipt()
                        result.success(ok)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun initPrinter() {
        try {
            val dm = DriverManager.getInstance()
            printer = dm.printer
            Log.d(TAG, "ZCS Printer initialized")
        } catch (e: Exception) {
            Log.e(TAG, "Printer init failed", e)
        }
    }

    /** PURE TEXT PRINTING */
    private fun printPlainText(text: String): Boolean {
        try {
            val p = printer ?: return false

            val fmt = PrnStrFormat().apply {
                setAli(Layout.Alignment.ALIGN_NORMAL)
                setFont(PrnTextFont.DEFAULT)
                setStyle(PrnTextStyle.NORMAL)
                setTextSize(22)
            }

            val lines = text.replace("\r", "").split("\n")
            for (line in lines) {
                p.setPrintAppendString(line, fmt)
            }

            p.setPrintLine(2)
            val status = p.setPrintStart()

            Log.d(TAG, "printPlainText status=$status")
            return status == 0

        } catch (e: Exception) {
            Log.e(TAG, "printPlainText error", e)
            return false
        }
    }

    /** FORMATTED RECEIPT PRINT */
    private fun printSampleReceipt(): Boolean {
        try {
            val p = printer ?: return false

            val header = PrnStrFormat().apply {
                setAli(Layout.Alignment.ALIGN_CENTER)
                setFont(PrnTextFont.DEFAULT)
                setStyle(PrnTextStyle.BOLD)
                setTextSize(22)
            }

            val body = PrnStrFormat().apply {
                setAli(Layout.Alignment.ALIGN_CENTER)
                setFont(PrnTextFont.DEFAULT)
                setStyle(PrnTextStyle.NORMAL)
                setTextSize(20)
            }

            val left = PrnStrFormat().apply {
                setAli(Layout.Alignment.ALIGN_NORMAL)
                setFont(PrnTextFont.DEFAULT)
                setStyle(PrnTextStyle.NORMAL)
                setTextSize(20)
            }

            // Header (2-line correct format)
            p.setPrintAppendString("LOGANATHAN CHITS", header)
            p.setPrintAppendString("PRIVATE LIMITED", header)

            p.setPrintAppendString("Trichy Main Road, Vaiyampatti", body)
            p.setPrintAppendString("Tiruchirappalli - 621315", body)
            p.setPrintAppendString("Ph: 8248614329", body)

            p.setPrintAppendString("--------------------------------", left)
            p.setPrintAppendString("CHIT RECEIPT", header)
            p.setPrintAppendString("--------------------------------", left)

            p.setPrintLine(3)
            val status = p.setPrintStart()

            Log.d(TAG, "printSampleReceipt status=$status")
            return status == 0

        } catch (e: Exception) {
            Log.e(TAG, "printSampleReceipt error", e)
            return false
        }
    }
}
