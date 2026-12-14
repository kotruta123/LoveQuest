import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'alerts.dart';
import 'languages.dart';
import 'privacy.dart';
import 'store.dart';
import 'ui.dart';

const _email = String.fromEnvironment('SUPPORT_EMAIL');
const _privacy = String.fromEnvironment('BILLING_PRIVACY_URL');
const _terms = String.fromEnvironment('BILLING_TERMS_URL');

Uri? publicPolicy(String address) {
  final uri = Uri.tryParse(address);
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

class HelpCenter extends ConsumerWidget {
  const HelpCenter({super.key});

  Future<void> _visit(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    note('Couldn’t open the link on this device.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(quest);
    final bytes = utf8.encode(jsonEncode(q.data)).length;
    final label = bytes < 1024
        ? '$bytes B'
        : bytes < 1048576
        ? '${(bytes / 1024).ceil()} KB'
        : '${(bytes / 1048576).toStringAsFixed(1)} MB';
    final mail = RegExp(
      r'^[a-zA-Z0-9._+%-]+@[a-zA-Z0-9.-]+\.[A-Za-z]{2,}$',
    ).hasMatch(_email);
    Widget topic(String title, String body) => ExpansionTile(
      title: Text(context.tr(title), style: font(17)),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [SelectableText(context.tr(body))],
    );
    Widget action(IconData icon, String label, VoidCallback onTap) => ListTile(
      leading: Icon(icon),
      title: Text(context.tr(label)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Privacy & help'))),
      body: SafeArea(
        child: page([
          Text(context.tr('Your shared diary'), style: font(24)),
          const SizedBox(height: 10),
          panel(context, [
            Text(label, style: font(24, ink)),
            Text(
              context.tr(
                'Estimated diary size on this device. Journals, chat rounds and app files are separate.',
              ),
              style: font(15, ink, FontWeight.w600),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.lock_outline),
              label: Text(context.tr('Security & backup')),
              onPressed: () => open(context, const SafetyScreen()),
            ),
          ], color: mint),
          const SizedBox(height: 18),
          panel(context, [
            topic(
              'Who can see my answers?',
              'Guest answers, photos, recordings, check-ins and love notes live in shared device storage. Hidden screens, folded cards and timed capsules hide content in the interface. Anyone with access to the storage or a plain export can read it. The app lock is a screen lock. For personal reflections, use a passphrase-protected private journal.',
            ),
            topic(
              'How do I move to a new phone?',
              'In Security & backup, save an encrypted backup and keep its passphrase separately. Restore it on your new device before clearing the old one. Restoring replaces the shared diary. It excludes private journals, lock settings and chat exchanges. Forgotten passphrases cannot be recovered.',
            ),
            topic(
              'Play by chat',
              'Both players open Us › Play apart › Play by chat. Send an invitation, get a reply and send the final code in the same trusted private chat. The question is public. Codes cannot verify identity. Clear the round on each device after both players see the answers.',
            ),
            topic(
              'Online accounts and safety',
              'Paired play stores your account and online activity with the service. Each person sees the shared material you send. Operators can access server records. Your guest diary stays separate. To disconnect or block a partner, open Play apart after signing in. This removes your shared online activity for both people.',
            ),
            topic(
              'Delete or export data',
              'Use Settings › Export local data or Erase local data. Erasing removes both profiles, notes, journals, the app lock and chat on this device. Online accounts are separate. Sign in again, open Play apart › Online account & privacy and choose View and export my data or Delete online account. Removal cannot retract copies shared elsewhere. Cancel paid renewals separately.',
            ),
            topic(
              'Subscriptions and packs',
              'The free game works without a purchase. If available, Plus renews through the store and shares eligible packs with a connected partner. The store shows the actual price and period before purchase. Manage cancellation and refunds through the store. Restore with the same store and app accounts. One-time downloads stay with their buyer.',
            ),
            topic(
              'Privacy choices',
              'Local alerts and widgets may be visible on a locked screen. Optional partner push uses a device token. Cloud Cupid requests need consent and send the selected topic and tone to the configured service. Online support tickets and optional usage counts go to the operator. Check your settings before sharing.',
            ),
            topic(
              'Community rules',
              'HugShuffle is for consenting adults aged 18 and older. Skip or stop any activity. Ask before saving or sharing recordings, photos, notes and answers. Do not impersonate, harass or pressure anyone. The app is for play and does not provide medical or relationship advice.',
            ),
            action(
              Icons.notifications_outlined,
              'Reminders & widgets',
              () => open(context, const AlertsScreen()),
            ),
            if (publicPolicy(_privacy) case final uri?)
              action(Icons.open_in_new, 'Privacy policy', () => _visit(uri)),
            if (publicPolicy(_terms) case final uri?)
              action(Icons.open_in_new, 'Terms of use', () => _visit(uri)),
          ], pad: 4),
          const SizedBox(height: 20),
          Text(context.tr('Get help'), style: font(22)),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Describe the screen, what you tried and what happened. Leave out answers, partner details, codes, passwords and payment information.',
            ),
          ),
          if (mail) ...[
            ListTile(
              title: const Text(_email),
              onTap: () => _visit(
                Uri(
                  scheme: 'mailto',
                  path: _email,
                  query: 'subject=HugShuffle%20support',
                ),
              ),
              trailing: IconButton(
                tooltip: context.tr('Copy email'),
                icon: const Icon(Icons.copy_rounded),
                onPressed: () async {
                  try {
                    await Clipboard.setData(const ClipboardData(text: _email));
                    note('Support address copied.');
                  } catch (_) {
                    note('Copy unavailable.');
                  }
                },
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            const Text(
              'This development build has no public support inbox. For online help, use Community in a configured account.',
            ),
          ],
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'HugShuffle',
            ),
            child: Text(context.tr('Open-source licenses')),
          ),
        ], width: 650),
      ),
    );
  }
}
