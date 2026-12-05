import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/permissions/permission_models.dart';
import 'package:rize/core/permissions/permission_service.dart';
import 'package:rize/core/services/alarm_service.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/data/models/registered_qr_model.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/features/challenges/qr/qr_manager_screen.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class QrChallengeWidget extends ConsumerStatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const QrChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  ConsumerState<QrChallengeWidget> createState() => _QrChallengeWidgetState();
}

class _QrChallengeWidgetState extends ConsumerState<QrChallengeWidget> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  String? _statusMessage;
  bool _isError = false;
  bool _completed = false;
  DateTime _lastRejected = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _handleBarcode(BarcodeCapture capture, List<RegisteredQrModel> registered) {
    if (_completed) return;
    final code = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
    if (code == null || code.isEmpty) return;

    final targetId = widget.config.registeredQrId;
    RegisteredQrModel? matched;

    if (targetId != null) {
      for (final item in registered) {
        if (item.id == targetId && item.codeValue == code) {
          matched = item;
          break;
        }
      }
    } else {
      for (final item in registered) {
        if (item.codeValue == code) {
          matched = item;
          break;
        }
      }
    }

    if (matched != null) {
      _completed = true;
      HapticFeedback.heavyImpact();
      setState(() {
        _isError = false;
        _statusMessage = 'Verified: ${matched!.label} (${matched.locationName})';
      });
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          widget.onCompleted({'qrLabel': matched!.label});
        }
      });
    } else {
      final now = DateTime.now();
      if (now.difference(_lastRejected).inMilliseconds > 1400) {
        _lastRejected = now;
        HapticFeedback.vibrate();
        setState(() {
          _isError = true;
          _statusMessage = 'Unrecognized QR code. Scan your registered RIZE code.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(permissionProvider);
    final qrAsync = ref.watch(qrCodesProvider);
    final hasCamera = permissions.camera == PermissionStatusState.enabled;

    return qrAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading QR codes: $err')),
      data: (registered) {
        if (registered.isEmpty) {
          return Center(
            child: RizeCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.qr_code_2_rounded, size: 52, color: RizeColors.warning),
                  const SizedBox(height: 12),
                  Text(
                    'No Registered QR Codes',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Register a QR code (for example in your bathroom) before using QR verification.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: RizeColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const QrManagerScreen()),
                      );
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Register a QR Code'),
                  ),
                ],
              ),
            ),
          );
        }

        if (!hasCamera) {
          return Center(
            child: RizeCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.camera_alt_outlined, size: 48, color: RizeColors.warning),
                  const SizedBox(height: 12),
                  Text('Camera Access Required', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'RIZE only uses the camera while scanning your registered wake-up QR code.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: RizeColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => ref.read(permissionProvider.notifier).requestCamera(),
                    child: const Text('Grant Camera Permission'),
                  ),
                ],
              ),
            ),
          );
        }

        final target = widget.config.registeredQrId != null
            ? registered.where((q) => q.id == widget.config.registeredQrId).firstOrNull
            : null;

        return Column(
          children: [
            RizeCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      target != null
                          ? 'Scan "${target.label}" (${target.locationName})'
                          : 'Scan any of your ${registered.length} registered QR locations',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _scannerController,
                      onDetect: (capture) => _handleBarcode(capture, registered),
                    ),
                    Center(
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: _isError
                                ? RizeColors.error
                                : Theme.of(context).colorScheme.primary,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 14,
                      right: 14,
                      child: IconButton.filled(
                        onPressed: () => _scannerController.toggleTorch(),
                        icon: const Icon(Icons.flashlight_on_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isError ? RizeColors.error : RizeColors.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
