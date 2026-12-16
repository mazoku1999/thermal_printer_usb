import 'package:flutter_test/flutter_test.dart';
import 'package:thermal_printer_usb/thermal_printer_usb.dart';

void main() {
  group('PrinterStatus', () {
    test('an empty map means an unsupported printer without errors', () {
      final status = PrinterStatus.fromMap({});

      expect(status.supported, isFalse);
      expect(status.hasAnyError, isFalse);
      expect(status.paperWarning, PaperWarning.ok);
      expect(status.summaryText, 'OK');
    });

    test('paper near its end is a warning, not an error', () {
      final status = PrinterStatus.fromMap({
        'supported': true,
        'paperNearEnd': true,
      });

      expect(status.hasAnyError, isFalse);
      expect(status.paperWarning, PaperWarning.nearEnd);
      expect(status.summaryText, 'Paper near end');
    });

    test('summaryText lists every problem', () {
      final status = PrinterStatus.fromMap({
        'supported': true,
        'paperOk': false,
        'paperNearEnd': true,
        'coverClosed': false,
        'autoCutterError': true,
      });

      expect(status.hasAnyError, isTrue);
      expect(status.paperWarning, PaperWarning.empty);
      expect(status.summaryText, 'NO PAPER • COVER OPEN • CUTTER ERROR');
    });
  });

  group('UsbPrinterDevice', () {
    test('fills in defaults for missing optional fields', () {
      final device = UsbPrinterDevice.fromMap({
        'deviceId': 1,
        'vendorId': 1208,
        'productId': 514,
      });

      expect(device.productName, 'USB Device');
      expect(device.hasPermission, isFalse);
    });

    test('equality ignores deviceId, which changes on every re-plug', () {
      UsbPrinterDevice device(int deviceId, int productId) =>
          UsbPrinterDevice.fromMap({
            'deviceId': deviceId,
            'vendorId': 1208,
            'productId': productId,
          });

      expect(device(1, 514), device(2, 514));
      expect(device(1, 514).hashCode, device(2, 514).hashCode);
      expect(device(1, 514), isNot(device(1, 515)));
    });
  });

  group('PrinterLogEntry', () {
    test('keeps its timestamp through JSON', () {
      final entry = PrinterLogEntry(
        operation: 'print',
        success: true,
        details: 'receipt',
        transferTimeMs: 12,
        timestamp: DateTime(2026, 1, 2, 3, 4, 5),
      );

      final restored = PrinterLogEntry.fromJson(entry.toJson());

      expect(restored.timestamp, DateTime(2026, 1, 2, 3, 4, 5));
      expect(restored.toJson(), entry.toJson());
    });

    test('tolerates entries without a timestamp', () {
      final entry = PrinterLogEntry.fromJson({'op': 'connect', 'ok': false});

      expect(entry.operation, 'connect');
      expect(entry.success, isFalse);
    });
  });
}
