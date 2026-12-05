import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/data/models/registered_qr_model.dart';
import 'package:rize/shared/widgets/rize_card.dart';
import 'package:uuid/uuid.dart';

class QrManagerScreen extends ConsumerWidget {
  const QrManagerScreen({super.key});

  static const _uuid = Uuid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qrAsync = ref.watch(qrCodesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Registered QR Codes')),
      body: qrAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Failed to load QR codes: $err')),
        data: (codes) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              RizeCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How QR Wake-Up Works',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Generate a RIZE code to print/display in another room (like your bathroom or kitchen), or scan an existing barcode/QR on a product you keep away from bed.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openGenerateDialog(context, ref),
                            icon: const Icon(Icons.qr_code_2_rounded),
                            label: const Text('Generate Code'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openScanRegisterDialog(context, ref),
                            icon: const Icon(Icons.qr_code_scanner_rounded),
                            label: const Text('Scan Existing'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (codes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Text(
                      'No QR locations registered yet.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                ...codes.map(
                  (qr) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: RizeCard(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: QrImageView(
                              data: qr.codeValue,
                              version: QrVersions.auto,
                              size: 56,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(qr.label, style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 4),
                                Text(
                                  qr.locationName.isEmpty ? 'Saved location' : qr.locationName,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'View full QR',
                            onPressed: () => _showQrPreview(context, qr),
                            icon: const Icon(Icons.fullscreen_rounded),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => ref.read(qrCodesProvider.notifier).remove(qr.id),
                            icon: const Icon(Icons.delete_outline_rounded, color: RizeColors.error),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showQrPreview(BuildContext context, RegisteredQrModel qr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(qr.label),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: qr.codeValue,
                version: QrVersions.auto,
                size: 200,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Location: ${qr.locationName}\nScreenshot or print this code and place it away from your bed.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _openGenerateDialog(BuildContext context, WidgetRef ref) async {
    final labelCtrl = TextEditingController(text: 'Bathroom Mirror');
    final locationCtrl = TextEditingController(text: 'Bathroom');
    final codeValue = 'RIZE-QR-${_uuid.v4().substring(0, 8).toUpperCase()}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate RIZE QR Code'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(labelText: 'Label (e.g., Bathroom Mirror)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(labelText: 'Room / Location'),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: QrImageView(data: codeValue, size: 150),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Code')),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(qrCodesProvider.notifier).addOrUpdate(
            RegisteredQrModel(
              id: _uuid.v4(),
              label: labelCtrl.text.trim().isEmpty ? 'RIZE Station' : labelCtrl.text.trim(),
              locationName: locationCtrl.text.trim(),
              codeValue: codeValue,
              createdAtMillis: DateTime.now().millisecondsSinceEpoch,
            ),
          );
    }
  }

  Future<void> _openScanRegisterDialog(BuildContext context, WidgetRef ref) async {
    final perms = ref.read(permissionProvider);
    if (perms.camera != PermissionStatusState.enabled) {
      final granted = await ref.read(permissionProvider.notifier).requestCamera();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Camera permission is required to scan a QR code.')),
          );
        }
        return;
      }
    }
    if (!context.mounted) return;

    final scannedValue = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan QR / Barcode'),
        content: SizedBox(
          width: 280,
          height: 280,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: MobileScanner(
              onDetect: (capture) {
                final val = capture.barcodes.firstOrNull?.rawValue;
                if (val != null && val.isNotEmpty) {
                  Navigator.of(ctx).pop(val);
                }
              },
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ],
      ),
    );

    if (scannedValue == null || !context.mounted) return;

    final labelCtrl = TextEditingController(text: 'Scanned Code');
    final locationCtrl = TextEditingController(text: 'Kitchen');
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name Scanned Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(labelText: 'Label'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: locationCtrl,
              decoration: const InputDecoration(labelText: 'Location'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (save == true) {
      await ref.read(qrCodesProvider.notifier).addOrUpdate(
            RegisteredQrModel(
              id: _uuid.v4(),
              label: labelCtrl.text.trim().isEmpty ? 'Scanned Code' : labelCtrl.text.trim(),
              locationName: locationCtrl.text.trim(),
              codeValue: scannedValue,
              createdAtMillis: DateTime.now().millisecondsSinceEpoch,
            ),
          );
    }
  }
}
