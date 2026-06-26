import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../config/lang_provider.dart';

class DataConsentScreen extends StatefulWidget {
  final VoidCallback onAccepted;
  const DataConsentScreen({super.key, required this.onAccepted});
  @override
  State<DataConsentScreen> createState() => _DataConsentState();
}

class _DataConsentState extends State<DataConsentScreen> {
  bool _analytics   = true;
  bool _research    = false;
  bool _marketing   = false;
  bool _loading     = false;

  Future<void> _accept() async {
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_consent', true);
    await prefs.setBool('consent_analytics', _analytics);
    await prefs.setBool('consent_research', _research);
    await prefs.setBool('consent_marketing', _marketing);
    await prefs.setString('consent_date', DateTime.now().toIso8601String());
    setState(() => _loading = false);
    widget.onAccepted();
  }

  Future<void> _decline() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('data_consent', false);
    await prefs.setBool('consent_analytics', false);
    await prefs.setBool('consent_research', false);
    await prefs.setBool('consent_marketing', false);
    widget.onAccepted(); // On laisse quand même continuer
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 20),

            // Icône + titre
            Center(child: Column(children: [
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: C.primary.withOpacity(.1),
                  shape: BoxShape.circle,
                  border: Border.all(color: C.primary.withOpacity(.3), width: 2),
                ),
                child: const Center(child: Icon(Icons.lock_outline, size: 40, color: C.primary)),
              ),
              const SizedBox(height: 16),
              Text(lp.t('data_consent_title'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: C.dark)),
              const SizedBox(height: 8),
              Text('MédiBot Cameroun',
                  style: TextStyle(fontSize: 14, color: C.grey)),
            ])),
            const SizedBox(height: 28),

            // Explication principale
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: C.border),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(lp.t('data_consent_body'),
                    style: const TextStyle(fontSize: 13, color: C.dark, height: 1.6)),
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 10),
                Text(lp.t('data_consent_items'),
                    style: const TextStyle(fontSize: 12, color: C.grey, height: 1.8)),
              ]),
            ),
            const SizedBox(height: 20),

            // Options de consentement granulaires
            Text('Paramètres de confidentialité',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: C.dark)),
            const SizedBox(height: 12),

            _consentTile(
              emoji: '',
              title: 'Amélioration du service',
              subtitle: 'Données d\'utilisation anonymisées pour améliorer MédiBot',
              value: _analytics,
              onChanged: (v) => setState(() => _analytics = v),
              required: true,
            ),
            _consentTile(
              emoji: '',
              title: 'Recherche en santé publique',
              subtitle: lp.t('data_anonymous'),
              value: _research,
              onChanged: (v) => setState(() => _research = v),
            ),
            _consentTile(
              emoji: '',
              title: 'Communications',
              subtitle: 'Recevoir des conseils santé et alertes épidémiologiques locales',
              value: _marketing,
              onChanged: (v) => setState(() => _marketing = v),
            ),
            const SizedBox(height: 20),

            // Droits utilisateur
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.primary.withOpacity(.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.primary.withOpacity(.2)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Text('ℹ', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Text('Vos droits', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: C.primary)),
                ]),
                const SizedBox(height: 8),
                Text(lp.t('data_rights'),
                    style: const TextStyle(fontSize: 12, color: C.grey, height: 1.5)),
              ]),
            ),
            const SizedBox(height: 28),

            // Boutons
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loading ? null : _accept,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(lp.t('data_consent_accept'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _decline,
                child: Text(lp.t('data_consent_decline'),
                    style: const TextStyle(color: C.grey)),
              ),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }

  Widget _consentTile({
    required String emoji,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool required = false,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: value ? C.primary.withOpacity(.4) : C.border),
        ),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: C.dark)),
              if (required) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: C.primary.withOpacity(.1), borderRadius: BorderRadius.circular(4)),
                  child: const Text('Requis', style: TextStyle(fontSize: 10, color: C.primary)),
                ),
              ],
            ]),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: C.grey)),
          ])),
          Switch(
            value: value,
            onChanged: required ? null : onChanged,
            activeColor: C.primary,
          ),
        ]),
      );
}
