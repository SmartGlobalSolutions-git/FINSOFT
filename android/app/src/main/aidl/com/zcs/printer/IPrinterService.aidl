package com.zcs.printer;

/**
 * Minimal stub of ZCS printer AIDL interface.
 * Used by apps to talk to com.zcs.printer.LocalPrintService.
 */
interface IPrinterService {
    /**
     * Prints a UTF-8 string directly to the printer.
     */
    void printUnicodeText(String text);

    /**
     * Optional: cut the paper if supported by hardware.
     */
    void cutPaper();

    /**
     * Optional: check if printer is ready.
     */
    boolean isPrinterReady();
}