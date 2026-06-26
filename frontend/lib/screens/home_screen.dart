import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../config/lang_provider.dart';
import '../services/api_service.dart';
import '../widgets/language_selector.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

const Map<String, Map<String, String>> kLanguageNames = {
  'fr': {'flag': '🇫🇷', 'name': 'Français'},
  'en': {'flag': '🇬🇧', 'name': 'English'},
  'ff': {'flag': '🇨🇲', 'name': 'Fulfulde'},
  'ewo': {'flag': '🇨🇲', 'name': 'Ewondo'},
  'bas': {'flag': '🇨🇲', 'name': 'Bassa'},
};

class _HomeState extends State<HomeScreen> {
  String         _email   = '';
  List<dynamic>  _history = [];
  bool           _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _email = prefs.getString('user_email') ?? '');
    try {
      final h = await ApiService.getAnalysisHistory();
      if (mounted) setState(() { _history = h; _loading = false; });
    } catch (_) {
      //  Pas de backend disponible: l'historique reste vide tant que
      // l'utilisateur n'a réalisé aucune analyse. Aucune donnée fictive.
      if (mounted) setState(() {
        _loading = false;
        _history = [];
      });
    }
  }

  Color  _sc(String? s) => switch(s){ 'critical'=>C.danger,'high'=>const Color(0xFFE67E22),'moderate'=>C.warning,_=>C.secondary };
  String _sl(String? s) => switch(s){ 'critical'=>'Critique','high'=>'Élevé','moderate'=>'Modéré',_=>'Faible' };

  @override
  Widget build(BuildContext context) {
    final lp    = context.watch<LangProvider>();
    final prenom = _email.split('@').first;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              // Header
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${lp.t("hello")} ', style: TextStyle(fontSize: 14, color: C.grey)),
                  Text(prenom, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: C.dark)),
                ]),
                Row(children: [
                  // Bouton langue
                  GestureDetector(
                    onTap: () => showLanguageSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: C.primary.withOpacity(.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: C.primary.withOpacity(.3)),
                      ),
                      child: Row(children: [
                        Text(
                          kLanguageNames[lp.lang]?['flag'] ?? '',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          lp.lang.toUpperCase(),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: C.primary),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/profile'),
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: C.primary.withOpacity(.12),
                      child: const Icon(Icons.person, size: 20, color: C.primary),
                    ),
                  ),
                ]),
              ]),
              const SizedBox(height: 20),

              // Bannière disclaimer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [C.primary, Color(0xFF1a7fe8)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: C.primary.withOpacity(.3), blurRadius: 12, offset: const Offset(0,4))],
                ),
                child: Row(children: [
                  const Icon(Icons.local_hospital, size: 30, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('MédiBot Cameroun',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(lp.t('disclaimer_short'),
                        style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 11)),
                  ])),
                ]),
              ),
              const SizedBox(height: 20),

              // Stats
              Row(children: [
                _statBox('${_history.length}', lp.t('total_analyses'), C.primary),
                const SizedBox(width: 10),
                _statBox(
                  '${_history.where((h)=>h['severity_level']=='high'||h['severity_level']=='critical').length}',
                  lp.t('severe'), C.danger,
                ),
                const SizedBox(width: 10),
                _statBox('7', lp.t('languages'), C.secondary),
              ]),
              const SizedBox(height: 20),

              // Bouton analyse
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/symptoms'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [C.secondary, Color(0xFF007A57)]),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: C.secondary.withOpacity(.3), blurRadius: 12, offset: const Offset(0,4))],
                  ),
                  child: Row(children: [
                    const Icon(Icons.medical_services, size: 36, color: Colors.white),
                    const SizedBox(width: 16),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(lp.t('new_analysis'),
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(lp.t('new_analysis_sub'),
                          style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 13)),
                    ])),
                    const Icon(Icons.arrow_forward_ios, color: Colors.white70),
                  ]),
                ),
              ),
              const SizedBox(height: 16),

              // Accès rapides
              Row(children: [
                _quickBtn('', lp.t('nav_history'), () => Navigator.pushNamed(context, '/history')),
                const SizedBox(width: 10),
                _quickBtn('', lp.t('nav_profile'), () => Navigator.pushNamed(context, '/profile')),
                const SizedBox(width: 10),
                _quickBtn('', lp.t('change_language'), () => showLanguageSheet(context)),
              ]),
              const SizedBox(height: 24),

              // Analyses récentes
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(lp.t('recent_analyses'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: C.dark)),
                TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/history'),
                  child: Text(lp.t('see_all')),
                ),
              ]),
              const SizedBox(height: 10),

              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_history.isEmpty)
                _emptyHistory(lp)
              else
                ..._history.take(3).map((h) => _histCard(h)),

              const SizedBox(height: 30),
            ]),
          ),
        ),
      ),
      bottomNavigationBar: _bottomNav(context, lp),
    );
  }

  Widget _statBox(String val, String label, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: color.withOpacity(.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(.2)),
      ),
      child: Column(children: [
        Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: C.grey), textAlign: TextAlign.center),
      ]),
    ),
  );

  Widget _quickBtn(String emoji, String label, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.border),
        ),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, color: C.dark, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
        ]),
      ),
    ),
  );

  Widget _histCard(Map h) {
    final sev   = h['severity_level'] as String?;
    final color = _sc(sev);
    final pct   = (h['top_pct'] as num?)?.toInt() ?? 0;
    final date  = (h['created_at'] as String?)?.split('T').first ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
      child: Row(children: [
        Container(
          width: 50, height: 50,
          decoration: BoxDecoration(color: color.withOpacity(.1), shape: BoxShape.circle),
          child: Center(child: Text('$pct%', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(h['top_disease'] ?? '—', style: const TextStyle(fontWeight: FontWeight.w600, color: C.dark, fontSize: 13)),
          const SizedBox(height: 3),
          Text(date, style: const TextStyle(fontSize: 11, color: C.grey)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(8)),
          child: Text(_sl(sev), style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _emptyHistory(LangProvider lp) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
    child: Column(children: [
      const Icon(Icons.assignment_outlined, size: 40, color: C.grey),
      const SizedBox(height: 10),
      Text(lp.t('no_analysis_yet'), style: const TextStyle(color: C.grey)),
      const SizedBox(height: 4),
      Text(lp.t('start_analysis'), style: const TextStyle(color: C.grey, fontSize: 12), textAlign: TextAlign.center),
    ]),
  );

  Widget _bottomNav(BuildContext ctx, LangProvider lp) => NavigationBar(
    selectedIndex: 0,
    backgroundColor: Colors.white,
    indicatorColor: C.primary.withOpacity(.12),
    onDestinationSelected: (i) {
      if (i == 1) Navigator.pushNamed(ctx, '/symptoms');
      if (i == 2) Navigator.pushNamed(ctx, '/history');
      if (i == 3) Navigator.pushNamed(ctx, '/profile');
    },
    destinations: [
      NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: lp.t('nav_home')),
      NavigationDestination(icon: const Icon(Icons.medical_services_outlined), selectedIcon: const Icon(Icons.medical_services), label: lp.t('nav_analyze')),
      NavigationDestination(icon: const Icon(Icons.history_outlined), selectedIcon: const Icon(Icons.history), label: lp.t('nav_history')),
      NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: lp.t('nav_profile')),
    ],
  );
}
