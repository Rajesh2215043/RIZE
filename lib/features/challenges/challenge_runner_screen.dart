import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/data/models/challenge_config.dart';
import 'package:rize/features/challenges/challenge_engine.dart';
import 'package:rize/shared/widgets/rize_button.dart';
import 'package:rize/shared/widgets/rize_card.dart';

class ChallengeRunnerScreen extends StatefulWidget {
  final List<ChallengeConfig> challenges;
  final String title;

  const ChallengeRunnerScreen({
    super.key,
    required this.challenges,
    this.title = 'Challenge Practice',
  });

  @override
  State<ChallengeRunnerScreen> createState() => _ChallengeRunnerScreenState();
}

class _ChallengeRunnerScreenState extends State<ChallengeRunnerScreen> {
  int _index = 0;
  bool _done = false;
  Map<String, dynamic> _progress = {};

  @override
  Widget build(BuildContext context) {
    final total = widget.challenges.length;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _done
              ? Center(
                  child: RizeCard(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 64,
                          color: RizeColors.success,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Challenge Complete!',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You proved your focus. Ready to attach this to your morning alarm.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: RizeColors.textSecondary),
                        ),
                        const SizedBox(height: 22),
                        RizePrimaryButton(
                          label: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (total > 1) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Stage ${_index + 1} of $total: ${widget.challenges[_index].type.title}',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${total - _index - 1} remaining',
                            style: const TextStyle(color: RizeColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    Expanded(
                      child: ChallengeEngine.buildChallenge(
                        key: ValueKey('practice_${_index}_${widget.challenges[_index].type.id}'),
                        config: widget.challenges[_index],
                        initialProgress: _progress,
                        onProgressChanged: (p) => _progress = p,
                        onCompleted: (_) {
                          if (_index + 1 >= total) {
                            setState(() => _done = true);
                          } else {
                            setState(() {
                              _index++;
                              _progress = {};
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
