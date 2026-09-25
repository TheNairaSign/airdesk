import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:air_desk/pages/data_page/qr_data_page.dart';
import 'package:air_desk/providers/view_provider.dart';
import 'package:air_desk/utils/desk_code.dart';
import 'dart:io';

class QrScanner extends ConsumerStatefulWidget {
  const QrScanner({super.key});

  @override
  ConsumerState<QrScanner> createState() => _QrScannerState();
}

class _QrScannerState extends ConsumerState<QrScanner> {
  MobileScannerController controller = MobileScannerController();
  Barcode? result;
  bool _handled = false;

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _resume() {
    _handled = false;
    controller.start();
  }

  Future<void> _handleScan(String raw) async {
    debugPrint('QR scanned: $raw');
    final parsed = DeskCode.parse(raw);
    final viewNotifier = ref.read(viewProvider.notifier);

    switch (parsed.type) {
      case DeskCodeType.view:
        final result = await viewNotifier.fetchData(parsed.value);
        if (!mounted) return;
        result.fold(
          (failure) {
            _showError(failure.message);
            _resume();
          },
          (data) {
            Navigator.of(context).pushReplacement(MaterialPageRoute(
              builder: (context) => QrDataPage(
                content: data.text,
                files: data.images,
                data: data.code,
                createdAt: data.createdAt ?? DateTime.now(),
              ),
            ));
          },
        );
      case DeskCodeType.edit:
        ref.read(sendCodeControllerProvider).text = parsed.value;
        final result = await viewNotifier.editDesk();
        if (!mounted) return;
        result.fold(
          (failure) {
            ref.read(sendCodeControllerProvider).clear();
            _showError('Invalid edit code or the desk has expired');
            _resume();
          },
          (_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Edit mode enabled"), backgroundColor: Colors.green),
            );
            Navigator.of(context).pop();
          },
        );
      case DeskCodeType.myDesk:
        ref.read(sendCodeControllerProvider).text = parsed.value;
        viewNotifier.deskNameListener();
        Navigator.of(context).pop();
      case DeskCodeType.unknown:
        _showError('This QR code is not an AirDesk code');
        _resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: MobileScanner(
              controller: controller,
              onDetect: (capture) {
                if (_handled) return;
                final raw = capture.barcodes
                    .map((b) => b.rawValue)
                    .firstWhere((v) => v != null && v.isNotEmpty, orElse: () => null);
                if (raw == null) return;

                _handled = true;
                controller.stop();
                setState(() => result = capture.barcodes.first);
                _handleScan(raw);
              },
            ),
          ),
          Expanded(
            flex: 1,
            child: Center(
              child: (result != null)
                ? Text(
                    'Barcode Type: ${result!.type} Data: ${result!.rawValue}',
                    style: Theme.of(context).textTheme.bodyLarge
                  )
                : Text(
                    'Scan a code',
                    style: Theme.of(context).textTheme.bodyLarge
                  ),
            ),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void reassemble() {
    super.reassemble();
    if (Platform.isAndroid) {
      controller.stop();
    }
    controller.start();
  }
}