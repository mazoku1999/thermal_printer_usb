package com.mazoku.thermal_printer_usb

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.Test
import org.mockito.ArgumentMatchers.anyString
import org.mockito.ArgumentMatchers.eq
import org.mockito.ArgumentMatchers.isNull
import org.mockito.Mockito.mock
import org.mockito.Mockito.verify

/*
 * Run with `./gradlew :thermal_printer_usb:testDebugUnitTest` in `example/android/`,
 * after building the example app once.
 */
internal class ThermalPrinterUsbPluginTest {
    private val result: MethodChannel.Result = mock(MethodChannel.Result::class.java)

    private fun encode(text: String, charset: String?) {
        ThermalPrinterUsbPlugin()
            .onMethodCall(MethodCall("encodeText", mapOf("text" to text, "charset" to charset)), result)
    }

    @Test
    fun encodeText_defaultsToCp850() {
        encode("éñ", null)
        verify(result).success(byteArrayOf(0x82.toByte(), 0xA4.toByte()))
    }

    @Test
    fun encodeText_usesTheRequestedCharset() {
        encode("é€", "Cp1252")
        verify(result).success(byteArrayOf(0xE9.toByte(), 0x80.toByte()))
    }

    @Test
    fun encodeText_reportsUnsupportedCharsets() {
        encode("é", "nope")
        verify(result).error(eq("UNSUPPORTED_CHARSET"), anyString(), isNull())
    }

    @Test
    fun unknownMethod_isNotImplemented() {
        ThermalPrinterUsbPlugin().onMethodCall(MethodCall("unknown", null), result)
        verify(result).notImplemented()
    }
}
