import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_links.dart';

/// The OS opens a composer. Sending always requires an explicit user action.
class InvitationCard extends StatelessWidget {
  const InvitationCard({super.key, required this.code});
  final String code;
  Future<void> _share(BuildContext context, String target) async {
    final link = inviteLink(code);
    final message =
        'Join me in HugShuffle! This single-use invitation expires in 24 hours.\n${link ?? code}';
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (target == 'Copy') {
        await Clipboard.setData(ClipboardData(text: link ?? code));
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Invitation copied. Share it privately.'),
          ),
        );
        return;
      }
      final encoded = Uri.encodeComponent(message);
      final destination = switch (target) {
        'WhatsApp' => Uri.parse('whatsapp://send?text=$encoded'),
        'SMS' => Uri.parse('sms:?body=$encoded'),
        'Email' => Uri.parse(
          'mailto:?subject=HugShuffle%20invitation&body=$encoded',
        ),
        _ => null,
      };
      if (destination != null) {
        final opened = await launchUrl(
          destination,
          mode: LaunchMode.externalApplication,
        );
        if (!opened) throw const FormatException();
      } else {
        final area = context.findRenderObject() as RenderBox;
        final result = await SharePlus.instance.share(
          ShareParams(
            text: message,
            sharePositionOrigin: area.localToGlobal(Offset.zero) & area.size,
            downloadFallbackEnabled: false,
          ),
        );
        if (result.status == ShareResultStatus.unavailable) {
          throw const FormatException();
        }
      }
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Couldn’t open the app. Copy the invitation instead.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final link = inviteLink(code);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: QrImageView(
            data: link ?? code,
            size: 200,
            padding: const EdgeInsets.all(16),
            backgroundColor: Colors.white,
            semanticsLabel: 'Private HugShuffle invitation QR code',
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(
          code,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        const Text(
          'Single use · 24 hours. Only send this to your partner. You can cancel it below.',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final action in ['Copy', 'Share', 'WhatsApp', 'SMS', 'Email'])
              OutlinedButton(
                onPressed: () => _share(context, action),
                child: Text(
                  action == 'Copy'
                      ? link == null
                            ? 'Copy code'
                            : 'Copy link'
                      : action,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

bool get canScan =>
    !kIsWeb &&
    [
      TargetPlatform.android,
      TargetPlatform.iOS,
    ].contains(defaultTargetPlatform);

class ScanPartnerCode extends StatefulWidget {
  const ScanPartnerCode({super.key});
  @override
  State<ScanPartnerCode> createState() => _ScanPartnerCodeState();
}

class _ScanPartnerCodeState extends State<ScanPartnerCode> {
  bool closed = false, invalid = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan partner code')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: MobileScanner(
              errorBuilder: (_, _) => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Camera unavailable. Check camera permissions or return and type the code.',
                  ),
                ),
              ),
              onDetect: (capture) {
                if (!mounted ||
                    closed ||
                    ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                for (final item in capture.barcodes) {
                  if (item.format != BarcodeFormat.qrCode) continue;
                  final code = invitationFrom(item.rawValue ?? '');
                  if (code != null) {
                    closed = true;
                    Navigator.pop(context, code);
                    return;
                  }
                }
                if (!invalid) setState(() => invalid = true);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              invalid
                  ? 'Not a valid invitation here. Try scanning again or type the code.'
                  : 'Point the camera at your partner’s HugShuffle QR code. You’ll confirm before pairing.',
            ),
          ),
        ],
      ),
    ),
  );
}
