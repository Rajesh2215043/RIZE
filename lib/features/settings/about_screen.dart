import 'package:flutter/material.dart';
import 'package:rize/app/theme.dart';
import 'package:rize/core/constants/app_constants.dart';
import 'package:rize/shared/widgets/how_rize_works_sheet.dart';
import 'package:rize/shared/widgets/rize_card.dart';
import 'package:rize/shared/widgets/rize_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About RIZE')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          RizeCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const RizeLogo(size: 84, showWordmark: true),
                const SizedBox(height: 8),
                Text(
                  AppConstants.tagline,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Version ${AppConstants.appVersion} (Build ${AppConstants.buildNumber})',
                  style: const TextStyle(color: RizeColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 14),
                const Text(
                  "Don't just turn off your alarm. Prove that you're awake.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Privacy & Offline Guarantee',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  AppConstants.privacyPolicySummary,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Android Reliability Notice',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'RIZE uses native Android AlarmManager, Foreground Services, and BroadcastReceivers for reliable alarms. However, Android prevents any application from firing alarms if the device is powered off or if the user force-stops the app.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            onTap: () => showHowRizeWorksSheet(context),
            padding: const EdgeInsets.all(16),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('How RIZE Works', style: TextStyle(fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RizeCard(
            onTap: () {
              showLicensePage(
                context: context,
                applicationName: AppConstants.appName,
                applicationVersion: AppConstants.appVersion,
              );
            },
            padding: const EdgeInsets.all(16),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Open-Source Licenses', style: TextStyle(fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              AppConstants.brandFooter,
              style: TextStyle(
                color: RizeColors.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
