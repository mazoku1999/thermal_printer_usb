import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thermal_printer_usb/thermal_printer_usb.dart';

const _channel = MethodChannel('test/method');

const _device = {
  'deviceId': 1,
  'vendorId': 1208,
  'productId': 514,
  'productName': 'TM-T20IIIL',
  'hasPermission': true,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late ThermalPrinterUsb printer;
  late List<MethodCall> calls;
  late Map<String, Object? Function(MethodCall)> native;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    native = {
      'getDevices': (_) => [_device],
      'connect': (_) => {'success': true, 'deviceName': 'TM-T20IIIL'},
      'disconnect': (_) => null,
      'isConnected': (_) => {'connected': true},
      'getPrinterStatus': (_) => {'supported': true},
      'printBytes': (_) => {'success': true, 'transferTimeMs': 5},
    };
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return native[call.method]?.call(call);
    });
    printer = ThermalPrinterUsb.custom(
      methodChannelName: 'test/method',
      eventChannelName: 'test/events',
    );
  });

  // Also stops the status polling timer started by connect().
  tearDown(() => printer.disconnect());

  Future<void> connect() async {
    final devices = await printer.getDevices();
    expect(await printer.connect(devices.single), isTrue);
    calls.clear();
  }

  List<MethodCall> printCalls() =>
      calls.where((c) => c.method == 'printBytes').toList();

  test('connect() sends the device id and remembers the printer', () async {
    final device = (await printer.getDevices()).single;

    expect(await printer.connect(device), isTrue);

    expect(printer.isConnected, isTrue);
    final call = calls.singleWhere((c) => c.method == 'connect');
    expect(call.arguments, {'deviceId': 1});
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('thermal_printer_usb_vid'), 1208);
    expect(prefs.getInt('thermal_printer_usb_pid'), 514);
  });

  test('connect() returns false when the native side fails', () async {
    native['connect'] = (_) => throw PlatformException(code: 'NO_PERMISSION');
    final device = (await printer.getDevices()).single;

    expect(await printer.connect(device), isFalse);
    expect(printer.isConnected, isFalse);
  });

  test('printRaw() resets the printer before sending the data', () async {
    await connect();

    expect(await printer.printRaw(Uint8List.fromList([0x41, 0x0A])), isTrue);

    final bytes = printCalls().single.arguments['bytes'] as Uint8List;
    expect(bytes.sublist(0, 2), [0x1B, 0x40]);
    expect(bytes.sublist(bytes.length - 2), [0x41, 0x0A]);
  });

  test('printRaw() is blocked and warns when there is no paper', () async {
    await connect();
    native['getPrinterStatus'] = (_) => {'supported': true, 'paperOk': false};
    final warning = printer.paperWarningStream.first;

    expect(await printer.printRaw(Uint8List.fromList([0x41])), isFalse);

    expect(await warning, PaperWarning.empty);
    expect(printCalls(), isEmpty);
  });

  test('printRaw() queues the job while the printer is unplugged', () async {
    await connect();
    native['isConnected'] = (_) => {'connected': false};
    native['getDevices'] = (_) => [];

    expect(await printer.printRaw(Uint8List.fromList([0x41])), isFalse);

    expect(printCalls(), isEmpty);
    expect(printer.pendingJobCount, 1);
  });

  testWidgets('polling alerts once per change while the printer is idle', (
    tester,
  ) async {
    await connect();
    final alerts = <PrinterAlertType>[];
    final subscription = printer.printerAlertStream.listen(
      (alert) => alerts.add(alert.type),
    );
    addTearDown(subscription.cancel);

    Future<void> poll(Map<String, Object> status) async {
      native['getPrinterStatus'] = (_) => {'supported': true, ...status};
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
    }

    await poll({'paperOk': true});
    expect(alerts, isEmpty);

    await poll({'paperOk': false});
    await poll({'paperOk': false});
    expect(alerts, [PrinterAlertType.noPaper]);

    await poll({'coverClosed': false});
    expect(alerts.skip(1), [
      PrinterAlertType.coverOpen,
      PrinterAlertType.paperOk,
    ]);

    await poll({});
    expect(alerts.last, PrinterAlertType.coverClosed);

    // Stops the polling timer before the test checks for pending timers.
    await printer.disconnect();
  });

  test('encodeText() uses CP850 by default and returns the bytes', () async {
    native['encodeText'] = (_) => Uint8List.fromList([0x82]);

    expect(await printer.encodeText('é'), [0x82]);
    expect(calls.single.arguments, {'text': 'é', 'charset': 'Cp850'});
  });
}
