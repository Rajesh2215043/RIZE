import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/shared/widgets/rize_card.dart';
import 'package:sensors_plus/sensors_plus.dart';

class ShakeChallengeWidget extends StatefulWidget {
  final ChallengeConfig config;
  final Map<String, dynamic> initialProgress;
  final ChallengeProgressCallback onProgressChanged;
  final ChallengeCompletionCallback onCompleted;

  const ShakeChallengeWidget({
    super.key,
    required this.config,
    required this.initialProgress,
    required this.onProgressChanged,
    required this.onCompleted,
  });

  @override
  State<ShakeChallengeWidget> createState() => _ShakeChallengeWidgetState();
}

class _ShakeChallengeWidgetState extends State<ShakeChallengeWidget> {
  StreamSubscription<AccelerometerEvent>? _sub;
  Timer? _sensorTimeout;

  late int _shakes;
  bool _sensorAvailable = true;
  bool _sensorChecked = false;
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);
  double _currentGForce = 0;

  int get _targetShakes {
    final multiplier = switch (widget.config.difficulty) {
      ChallengeDifficulty.easy => 0.75,
      ChallengeDifficulty.medium => 1.0,
      ChallengeDifficulty.hard => 1.35,
      ChallengeDifficulty.extreme => 1.75,
    };
    return (widget.config.count * multiplier).round().clamp(10, 140);
  }

  double get _thresholdDelta => switch (widget.config.difficulty) {
        ChallengeDifficulty.easy => 4.2,
        ChallengeDifficulty.medium => 5.5,
        ChallengeDifficulty.hard => 7.0,
        ChallengeDifficulty.extreme => 8.5,
      };

  @override
  void initState() {
    super.initState();
    _shakes = (widget.initialProgress['shakes'] as num?)?.toInt() ?? 0;
    _initAccelerometer();
  }

  void _initAccelerometer() {
    _sensorTimeout = Timer(const Duration(seconds: 3), () {
      if (mounted && !_sensorChecked) {
        setState(() {
          _sensorAvailable = false;
          _sensorChecked = true;
        });
      }
    });

    try {
      _sub = accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen(
        (event) {
          if (!_sensorChecked && mounted) {
            setState(() {
              _sensorChecked = true;
              _sensorAvailable = true;
            });
          }
          _sensorTimeout?.cancel();

          final magnitude = sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          final netDelta = (magnitude - 9.81).abs();
          if (mounted) {
            setState(() => _currentGForce = netDelta);
          }

          final now = DateTime.now();
          if (netDelta >= _thresholdDelta &&
              now.difference(_lastShake).inMilliseconds >= 160) {
            _lastShake = now;
            _registerShake();
          }
        },
        onError: (_) {
          _sensorTimeout?.cancel();
          if (mounted) {
            setState(() {
              _sensorAvailable = false;
              _sensorChecked = true;
            });
          }
        },
      );
    } catch (_) {
      _sensorTimeout?.cancel();
      _sensorAvailable = false;
      _sensorChecked = true;
    }
  }

  Future<void> _registerShake() async {
    if (_shakes >= _targetShakes) return;
    HapticFeedback.mediumImpact();
    final next = _shakes + 1;
    setState(() => _shakes = next);
    widget.onProgressChanged({'shakes': next});

    if (next >= _targetShakes) {
      await _sub?.cancel();
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      widget.onCompleted({'shakes': next});
    }
  }

  @override
  void dispose() {
    _sensorTimeout?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _targetShakes;
    final progress = (_shakes / target).clamp(0.0, 1.0);
    final accent = Theme.of(context).colorScheme.primary;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Shake your phone vigorously',
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Minor movements are ignored (${widget.config.difficulty.label} threshold)',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 36),
        SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 12,
                  backgroundColor: RizeColors.borderSubtle,
                  valueColor: AlwaysStoppedAnimation(
                    progress >= 1.0 ? RizeColors.success : accent,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.vibration_rounded, size: 40, color: accent),
                  const SizedBox(height: 8),
                  Text(
                    '$_shakes / $target',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        RizeCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.sensors_rounded, size: 18, color: RizeColors.textSecondary),
              const SizedBox(width: 8),
              Text(
                _sensorAvailable
                    ? 'Motion intensity: ${_currentGForce.toStringAsFixed(1)} m/s²'
                    : 'Accelerometer unavailable on this device',
                style: TextStyle(
                  color: _sensorAvailable ? RizeColors.textSecondary : RizeColors.warning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (!_sensorAvailable) ...[
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _registerShake,
              icon: const Icon(Icons.touch_app_rounded),
              label: const Text('Accelerometer Unavailable — Tap Rapidly'),
            ),
          ),
        ],
      ],
    );
  }
}
