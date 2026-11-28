import 'dart:async';

import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/settings/common/tiles/sub_page.dart';
import 'package:aves/widgets/settings/settings_definition.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const snoopPixKey = 'xsnoopx@msn.com';
const snoopPixPayload =
    '00020126370014br.gov.bcb.pix0115xsnoopx@msn.com5204000053039865802BR5916SNOOP RADIO ETS26006BRASIL62070503***6304BC64';
const snoopDiscordUrl = 'https://discord.com/users/791789988315398165';

const _violet = Color(0xFF8B5CF6);
const _cyan = Color(0xFF22D3EE);
const _dim = Color(0xFFA29BB5);

/// Entry in the settings list, mirroring the donation card of the site.
class SettingsTileSnoopDonate extends SettingsTile {
  @override
  List<String> get settingKeys => const [];

  @override
  String title(BuildContext context) => 'Apoiar o projeto';

  @override
  Widget build(BuildContext context) => SettingsSubPageTile(
    title: (_) => 'Apoiar o projeto',
    subtitle: (_) => const Text('Pix, QR Code e Discord'),
    routeName: SnoopDonatePage.routeName,
    builder: (_) => const SnoopDonatePage(),
  );
}

class SnoopDonatePage extends StatelessWidget {
  static const routeName = '/settings/snoop_donate';

  const SnoopDonatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return AvesScaffold(
      appBar: AppBar(title: const Text('Apoiar o projeto')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const [
          SnoopDonateCard(),
          SizedBox(height: 16),
          Text(
            'Os apps são gratuitos. Se quiser ajudar a manter o servidor no ar, qualquer valor faz diferença.',
            style: TextStyle(color: _dim, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Glass card with the same content as the site donation card.
class SnoopDonateCard extends StatelessWidget {
  const SnoopDonateCard({super.key});

  Future<void> _copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 2)));
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível abrir o link')));
    }
  }

  void _showQr(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF17131F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('QR Code Pix', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Image.asset('assets/snoop_pix.png', width: 220, height: 220, filterQuality: FilterQuality.medium),
              ),
              const SizedBox(height: 12),
              const Text(snoopPixKey, style: TextStyle(color: Colors.white, fontSize: 14)),
              const SizedBox(height: 4),
              const Text('SNOOP RADIO ETS2', style: TextStyle(color: _dim, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(colors: [_violet, _cyan], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: _violet.withValues(alpha: .28), blurRadius: 26, spreadRadius: -2, offset: const Offset(0, 10))],
      ),
      padding: const EdgeInsets.all(1.4),
      child: Container(
        decoration: BoxDecoration(color: const Color(0xFF17131F), borderRadius: BorderRadius.circular(21)),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [_violet, _cyan]),
                  ),
                  alignment: Alignment.center,
                  child: const Text('💜', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Apoie o projeto', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('Snoop App\'s · Pix, QR Code e Discord', style: TextStyle(color: _dim, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => _showQr(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Image.asset('assets/snoop_pix.png', width: 104, height: 104, filterQuality: FilterQuality.medium),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _DonateButton(
                        label: '💜 Doar agora',
                        filled: true,
                        onTap: () => _showQr(context),
                      ),
                      const SizedBox(height: 8),
                      _DonateButton(
                        label: 'Copiar código Pix',
                        onTap: () => _copy(context, snoopPixPayload, 'Código Pix copiado!'),
                      ),
                      const SizedBox(height: 8),
                      _DonateButton(
                        label: 'Copiar chave Pix',
                        onTap: () => _copy(context, snoopPixKey, 'Chave Pix copiada!'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.key_outlined, size: 15, color: _dim),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Chave: $snoopPixKey · qualquer valor · obrigado!', style: TextStyle(color: _dim, fontSize: 12)),
                  ),
                  InkWell(
                    onTap: () => _copy(context, snoopPixKey, 'Chave Pix copiada!'),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.copy_rounded, size: 16, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _DonateButton(
              label: '💬 Falar no Discord',
              onTap: () => _openUrl(context, snoopDiscordUrl),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonateButton extends StatelessWidget {
  const _DonateButton({required this.label, required this.onTap, this.filled = false});

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: filled ? const LinearGradient(colors: [_violet, _cyan]) : null,
          border: filled ? null : Border.all(color: Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: filled ? FontWeight.w700 : FontWeight.w500),
        ),
      ),
    );
  }
}
