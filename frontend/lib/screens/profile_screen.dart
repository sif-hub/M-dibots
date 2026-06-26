import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../config/lang_provider.dart';
import '../config/translations.dart';
import '../services/api_service.dart';
import '../services/pdf_service.dart';
import '../widgets/language_selector.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<ProfileScreen> {
  Map<String,dynamic> _profile = {};
  List<dynamic> _history = [];
  List<dynamic> _meds    = [];
  bool _loading   = true;
  bool _pdfLoading= false;
  bool _isDoctor  = false;
  String _email = '';
  String _name  = '';
  int?   _age;
  String? _gender;
  String? _region;
  String? _city;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _email    = prefs.getString('user_email') ?? '';
      _name     = prefs.getString('user_name') ?? '';
      _age      = prefs.getInt('user_age');
      _gender   = prefs.getString('user_gender');
      _region   = prefs.getString('user_region');
      _city     = prefs.getString('user_city');
      _isDoctor = prefs.getBool('is_doctor_view') ?? false;
    });
    try {
      final p = await ApiService.getProfile();
      final h = await ApiService.getMedicalHistory();
      final m = await ApiService.getMedications();
      if (mounted) setState(() { _profile=p; _history=h; _meds=m; _loading=false; });
    } catch (_) {
      //  Pas de backend disponible: on affiche UNIQUEMENT ce que
      // l'utilisateur a réellement renseigné (à l'inscription ou en
      // modifiant son profil). Tout le reste reste vide/null — l'IMC,
      // le poids, la taille et le groupe sanguin ne sont JAMAIS
      // pré-remplis automatiquement, l'utilisateur les ajoute s'il le
      // souhaite via "Modifier mon profil".
      if (mounted) setState(() {
        _loading = false;
        _profile = {
          'age':         _age,
          'gender':      _gender,
          'city':        _city,
          'region':      _region,
          'blood_group': prefs.getString('user_blood_group'),
          'height_cm':   prefs.getDouble('user_height_cm'),
          'weight_kg':   prefs.getDouble('user_weight_kg'),
          'bmi':         _computeBmi(prefs.getDouble('user_height_cm'), prefs.getDouble('user_weight_kg')),
          'language_pref': prefs.getString('lang') ?? 'fr',
        };
        _history = []; // vide par défaut, rempli uniquement via "Ajouter un antécédent"
        _meds    = [];
      });
    }
  }

  double? _computeBmi(double? heightCm, double? weightKg) {
    if (heightCm == null || weightKg == null || heightCm <= 0) return null;
    final h = heightCm / 100;
    return double.parse((weightKg / (h * h)).toStringAsFixed(1));
  }

  Future<void> _logout(LangProvider lp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(lp.t('logout')),
        content: Text(lp.t('logout_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(lp.t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: C.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(lp.t('yes')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ApiService.clearToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_doctor_view');
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  Future<void> _deleteData(LangProvider lp) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.warning_amber_outlined, color: C.danger),
          const SizedBox(width: 8),
          Text(lp.t('delete_my_data'), style: const TextStyle(color: C.danger)),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(lp.t('data_consent_body')),
          const SizedBox(height: 12),
          const Text(' Cette action est irréversible.', style: TextStyle(color: C.danger, fontWeight: FontWeight.bold)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(lp.t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: C.danger),
            onPressed: () => Navigator.pop(context, true),
            child: Text(lp.t('delete_my_data')),
          ),
        ],
      ),
    );
    if (ok == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lp.t('data_deleted')), backgroundColor: C.secondary),
        );
        Navigator.pushReplacementNamed(context, '/login');
      }
    }
  }

  // ── Modifier le profil ──────────────────────────────────────────────────
  Future<void> _editProfile(LangProvider lp) async {
    final nameC   = TextEditingController(text: _name);
    final cityC   = TextEditingController(text: _profile['city']?.toString() ?? _city ?? '');
    final heightC = TextEditingController(text: _profile['height_cm']?.toString() ?? '');
    final weightC = TextEditingController(text: _profile['weight_kg']?.toString() ?? '');
    final bloodC  = TextEditingController(text: _profile['blood_group']?.toString() ?? '');
    String gender = _profile['gender']?.toString() ?? _gender ?? 'M';

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) => Container(
        decoration: const BoxDecoration(color: C.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text(lp.t('edit_profile'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: C.dark)),
          const SizedBox(height: 16),
          TextField(controller: nameC, decoration: InputDecoration(labelText: lp.t('first_name'), prefixIcon: const Icon(Icons.person_outline))),
          const SizedBox(height: 12),
          TextField(controller: cityC, decoration: InputDecoration(labelText: lp.t('city'), prefixIcon: const Icon(Icons.location_city_outlined))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: heightC, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: lp.t('height'), suffixText: 'cm'))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: weightC, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: lp.t('weight'), suffixText: 'kg'))),
          ]),
          const SizedBox(height: 12),
          TextField(controller: bloodC, decoration: InputDecoration(labelText: lp.t('blood_group'), hintText: 'ex: O+, A-, AB+')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GestureDetector(
              onTap: () => setSheet(() => gender = 'M'),
              child: Container(padding: const EdgeInsets.symmetric(vertical: 12), alignment: Alignment.center,
                decoration: BoxDecoration(color: gender == 'M' ? C.primary.withOpacity(.1) : Colors.white,
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: gender == 'M' ? C.primary : C.border)),
                child: Text(lp.t('male'), style: TextStyle(color: gender == 'M' ? C.primary : C.dark))))),
            const SizedBox(width: 10),
            Expanded(child: GestureDetector(
              onTap: () => setSheet(() => gender = 'F'),
              child: Container(padding: const EdgeInsets.symmetric(vertical: 12), alignment: Alignment.center,
                decoration: BoxDecoration(color: gender == 'F' ? C.primary.withOpacity(.1) : Colors.white,
                  borderRadius: BorderRadius.circular(10), border: Border.all(color: gender == 'F' ? C.primary : C.border)),
                child: Text(lp.t('female'), style: TextStyle(color: gender == 'F' ? C.primary : C.dark))))),
          ]),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(lp.t('save')))),
        ])),
      )),
    );

    if (saved == true) {
      final prefs = await SharedPreferences.getInstance();
      final newHeight = double.tryParse(heightC.text.replaceAll(',', '.'));
      final newWeight = double.tryParse(weightC.text.replaceAll(',', '.'));

      await prefs.setString('user_name', nameC.text);
      await prefs.setString('user_city', cityC.text);
      await prefs.setString('user_gender', gender);
      if (newHeight != null) await prefs.setDouble('user_height_cm', newHeight);
      if (newWeight != null) await prefs.setDouble('user_weight_kg', newWeight);
      if (bloodC.text.trim().isNotEmpty) await prefs.setString('user_blood_group', bloodC.text.trim());

      final finalHeight = newHeight ?? (_profile['height_cm'] as num?)?.toDouble();
      final finalWeight = newWeight ?? (_profile['weight_kg'] as num?)?.toDouble();

      setState(() {
        _name   = nameC.text;
        _city   = cityC.text;
        _gender = gender;
        _profile = {
          ..._profile,
          'city':        cityC.text,
          'gender':      gender,
          'height_cm':   finalHeight,
          'weight_kg':   finalWeight,
          'blood_group': bloodC.text.trim().isNotEmpty ? bloodC.text.trim() : _profile['blood_group'],
          'bmi':         _computeBmi(finalHeight, finalWeight),
        };
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil mis à jour '), backgroundColor: C.secondary));
      }
    }
  }

  // ── Voir le dossier médical complet ─────────────────────────────────────
  void _viewMedicalRecord(LangProvider lp) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85, minChildSize: 0.5, maxChildSize: 0.95,
        builder: (_, scrollCtrl) => Container(
          decoration: const BoxDecoration(color: C.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: SingleChildScrollView(controller: scrollCtrl, padding: const EdgeInsets.all(20), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: C.border, borderRadius: BorderRadius.circular(2)))),
              Row(children: [
                const Icon(Icons.folder_outlined, size: 24, color: C.dark),
                const SizedBox(width: 10),
                Text('Dossier médical complet', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: C.dark)),
              ]),
              const SizedBox(height: 20),
              _recordSection(' Identité', [
                _recordRow('Nom', _name.isEmpty ? '—' : _name),
                _recordRow('Email/Identifiant', _email),
                _recordRow('Âge', _age != null ? '$_age ${lp.t("age_years")}' : '—'),
                _recordRow('Genre', _profile['gender'] == 'M' ? 'Masculin' : 'Féminin'),
              ]),
              const SizedBox(height: 12),
              _recordSection(' Données médicales', [
                _recordRow('Groupe sanguin', _profile['blood_group']?.toString() ?? '—'),
                _recordRow('Taille', '${_profile['height_cm'] ?? '—'} cm'),
                _recordRow('Poids', '${_profile['weight_kg'] ?? '—'} kg'),
                _recordRow('IMC', '${_profile['bmi'] ?? '—'}'),
              ]),
              const SizedBox(height: 12),
              _recordSection(' Antécédents (${_history.length})',
                  _history.isEmpty
                      ? [const Text('Aucun antécédent', style: TextStyle(color: C.grey, fontSize: 13))]
                      : _history.map<Widget>((h) => _recordRow(h['type']?.toString() ?? '', h['description']?.toString() ?? '')).toList()),
              const SizedBox(height: 12),
              _recordSection(' Traitements (${_meds.length})',
                  _meds.isEmpty
                      ? [const Text('Aucun traitement en cours', style: TextStyle(color: C.grey, fontSize: 13))]
                      : _meds.map<Widget>((m) => _recordRow(m['name']?.toString() ?? '', m['dosage']?.toString() ?? '')).toList()),
              const SizedBox(height: 12),
              _recordSection(' Localisation', [
                _recordRow('Ville', _profile['city']?.toString() ?? '—'),
                _recordRow('Région', _profile['region']?.toString() ?? '—'),
              ]),
              const SizedBox(height: 24),
              SizedBox(width: double.infinity, child: ElevatedButton.icon(
                onPressed: _pdfLoading ? null : () => _downloadMedicalRecordPdf(lp),
                icon: _pdfLoading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(_pdfLoading ? lp.t('pdf_generating') : lp.t('download_pdf')),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53E3E), padding: const EdgeInsets.symmetric(vertical: 14)))),
              const SizedBox(height: 20),
            ],
          )),
        ),
      ),
    );
  }

  // ── Télécharger le dossier médical en PDF (avec logo MédiBot) ──────────
  Future<void> _downloadMedicalRecordPdf(LangProvider lp) async {
    setState(() => _pdfLoading = true);
    try {
      final recordData = {
        'is_medical_record': true,
        'patient_name':  _name.isEmpty ? _email : _name,
        'patient_email': _email,
        'patient_age':   _age,
        'patient_gender': _profile['gender'],
        'blood_group':   _profile['blood_group'],
        'height_cm':     _profile['height_cm'],
        'weight_kg':     _profile['weight_kg'],
        'bmi':           _profile['bmi'],
        'city':          _profile['city'],
        'region':        _profile['region'],
        'history':       _history,
        'medications':   _meds,
      };
      await PdfService.generateAndDownload(analysisData: recordData, lang: lp.lang, lp: lp);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lp.t('pdf_success')), backgroundColor: C.secondary));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${lp.t("pdf_error")}: $e'), backgroundColor: C.danger));
      }
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  String _langLabel(String? code) => switch(code) {
    'fr'=>'Français','en'=>'English','fulf'=>'Fulfuldé','ewondo'=>'Ewondo',
    'bulu'=>'Bulu','bassa'=>'Basaa','hausa'=>'Hausa', _=>code ?? '—',
  };

  String _bmiLabel() {
    final bmi = (_profile['bmi'] as num?)?.toDouble() ?? 0;
    if (bmi == 0) return '';
    if (bmi < 18.5) return '(↓ maigreur)';
    if (bmi < 25)   return '( normal)';
    if (bmi < 30)   return '(↑ surpoids)';
    return '(↑↑ obésité)';
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    final displayAge = _profile['age'] ?? _age;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isDoctor ? 'Dossier Patient (Médecin)' : lp.t('profile_title')),
        leading: const BackButton(),
        actions: [
          TextButton.icon(
            onPressed: () => showLanguageSheet(context),
            icon: Text(kLanguageNames[lp.lang]?['flag'] ?? '', style: const TextStyle(fontSize: 18)),
            label: Text(lp.lang.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: C.primary)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(children: [

                  if (_isDoctor)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: C.secondary.withOpacity(.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.secondary.withOpacity(.4))),
                      child: const Row(children: [
                        Icon(Icons.visibility_outlined, color: C.secondary, size: 18),
                        SizedBox(width: 8),
                        Expanded(child: Text('Mode lecture médecin — Vous consultez ce dossier patient à distance.',
                            style: TextStyle(fontSize: 12, color: C.secondary, fontWeight: FontWeight.w500))),
                      ]),
                    ),

                  // ── Avatar ─────────────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [C.primary, Color(0xFF1a7fe8)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(children: [
                      CircleAvatar(radius: 40, backgroundColor: Colors.white.withOpacity(.2),
                          child: const Icon(Icons.person, size: 40, color: Colors.white)),
                      const SizedBox(height: 12),
                      Text(_name.isEmpty ? _email.split('@').first : _name,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(_email, style: TextStyle(color: Colors.white.withOpacity(.8), fontSize: 13)),
                      const SizedBox(height: 10),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        _badge(kLanguageNames[lp.lang]?['flag'] ?? '', kLanguageNames[lp.lang]?['native'] ?? lp.lang),
                        if (displayAge != null) ...[
                          const SizedBox(width: 8),
                          _badge('', '$displayAge ${lp.t("age_years")}'),
                        ],
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 20),

                  _section(lp.t('medical_info'), [
                    _row(lp.t('age'),         displayAge != null ? '$displayAge ${lp.t("age_years")}' : 'Non renseigné'),
                    _row(lp.t('gender'),      _profile['gender'] == 'M' ? ' Masculin' : _profile['gender'] == 'F' ? ' Féminin' : 'Non renseigné'),
                    _row(lp.t('blood_group'), _profile['blood_group']?.toString() ?? 'Non renseigné'),
                    _row(lp.t('height'),      _profile['height_cm'] != null ? '${_profile['height_cm']} cm' : 'Non renseigné'),
                    _row(lp.t('weight'),      _profile['weight_kg'] != null ? '${_profile['weight_kg']} kg' : 'Non renseigné'),
                    _row(lp.t('bmi'),         _profile['bmi'] != null ? '${_profile['bmi']} ${_bmiLabel()}' : 'Non renseigné (taille et poids requis)'),
                    const Divider(height: 16),
                    _row(' ${lp.t("city")}',          _profile['city']?.toString() ?? '—'),
                    _row(' ${lp.t("region")}',        _profile['region']?.toString() ?? '—'),
                    _row(' ${lp.t("language_pref")}', _langLabel(_profile['language_pref']?.toString())),
                  ]),
                  const SizedBox(height: 14),

                  _section('${lp.t("medical_history")} (${_history.length})',
                    _history.isEmpty
                        ? [Text(lp.t('no_history_added'), style: const TextStyle(color: C.grey, fontSize: 13))]
                        : _history.map<Widget>((h) => _histChip(h)).toList(),
                    isTags: _history.isNotEmpty),
                  const SizedBox(height: 14),

                  _section('${lp.t("medications")} (${_meds.length})',
                    _meds.isEmpty
                        ? [Text(lp.t('no_meds'), style: const TextStyle(color: C.grey, fontSize: 13))]
                        : _meds.map<Widget>((m) => Padding(padding: const EdgeInsets.only(bottom: 6),
                            child: Row(children: [
                              const Icon(Icons.medication_outlined, size: 16, color: C.secondary),
                              const SizedBox(width: 8),
                              Expanded(child: Text(m['name']?.toString() ?? '', style: const TextStyle(fontSize: 13, color: C.dark))),
                              if (m['dosage'] != null) Text(m['dosage'].toString(), style: const TextStyle(fontSize: 11, color: C.grey)),
                            ]))).toList()),
                  const SizedBox(height: 20),

                  if (!_isDoctor) ...[
                    // ── Sélecteur de langue ──────────────────────────────
                    Container(
                      width: double.infinity, padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(lp.t('change_language'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: C.dark)),
                        const SizedBox(height: 14),
                        ...kLanguageNames.entries.map((entry) {
                          final code = entry.key; final info = entry.value; final sel = lp.lang == code;
                          return GestureDetector(
                            onTap: () => lp.setLang(code),
                            child: AnimatedContainer(duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(color: sel ? C.primary.withOpacity(.08) : C.bg, borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: sel ? C.primary : C.border, width: sel ? 2 : 1)),
                              child: Row(children: [
                                Text(info['flag']!, style: const TextStyle(fontSize: 22)),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(info['native']!, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: sel ? C.primary : C.dark)),
                                  if (info['name'] != info['native']) Text(info['name']!, style: const TextStyle(fontSize: 11, color: C.grey)),
                                ])),
                                if (sel) Container(width: 22, height: 22, decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle),
                                    child: const Icon(Icons.check, color: Colors.white, size: 14))
                                else Container(width: 22, height: 22, decoration: BoxDecoration(border: Border.all(color: C.border, width: 2), shape: BoxShape.circle)),
                              ]),
                            ),
                          );
                        }),
                      ]),
                    ),
                    const SizedBox(height: 14),

                    Container(
                      width: double.infinity, padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Row(children: [Icon(Icons.lock_outline, size: 16, color: C.dark), SizedBox(width: 8),
                          Text('Confidentialité & Données', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: C.dark))]),
                        const SizedBox(height: 10),
                        const Text('Vos données médicales sont chiffrées et sécurisées.', style: TextStyle(fontSize: 12, color: C.grey)),
                        const SizedBox(height: 6),
                        Text(lp.t('data_rights'), style: const TextStyle(fontSize: 12, color: C.grey)),
                      ]),
                    ),
                    const SizedBox(height: 20),

                    _actionBtn(Icons.edit_outlined,           lp.t('edit_profile'),    C.primary,  () => _editProfile(lp)),
                    const SizedBox(height: 10),
                    _actionBtn(Icons.folder_outlined,         'Voir mon dossier médical', C.secondary, () => _viewMedicalRecord(lp)),
                    const SizedBox(height: 10),
                    _actionBtn(Icons.picture_as_pdf_outlined, lp.t('download_pdf'),    C.warning,
                        _pdfLoading ? () {} : () => _downloadMedicalRecordPdf(lp)),
                    const SizedBox(height: 10),
                    _actionBtn(Icons.delete_outline,          lp.t('delete_my_data'),  C.danger, () => _deleteData(lp), isDanger: true),
                    const SizedBox(height: 10),
                    _actionBtn(Icons.logout,                  lp.t('logout'),          C.danger, () => _logout(lp), isDanger: true),
                  ] else ...[
                    // Vue médecin : juste consulter + télécharger + revenir
                    _actionBtn(Icons.picture_as_pdf_outlined, 'Télécharger ce dossier en PDF', C.warning,
                        _pdfLoading ? () {} : () => _downloadMedicalRecordPdf(lp)),
                    const SizedBox(height: 10),
                    _actionBtn(Icons.logout,                  'Quitter le mode médecin', C.danger, () => _logout(lp), isDanger: true),
                  ],
                  const SizedBox(height: 30),
                ]),
              ),
            ),
    );
  }

  Widget _badge(String emoji, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(20)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(emoji, style: const TextStyle(fontSize: 14)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
    ]),
  );

  Widget _section(String title, List<Widget> children, {bool isTags = false}) => Container(
    width: double.infinity, padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: C.dark)),
      const SizedBox(height: 12),
      if (isTags) Wrap(spacing: 8, runSpacing: 8, children: children) else ...children,
    ]),
  );

  Widget _row(String label, String val) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: C.grey, fontSize: 13)),
      Text(val,   style: const TextStyle(color: C.dark, fontSize: 13, fontWeight: FontWeight.w500)),
    ]),
  );

  Widget _recordSection(String title, List<Widget> children) => Container(
    width: double.infinity, padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: C.dark)),
      const SizedBox(height: 10),
      ...children,
    ]),
  );

  Widget _recordRow(String label, String val) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      SizedBox(width: 130, child: Text(label, style: const TextStyle(fontSize: 12, color: C.grey))),
      Expanded(child: Text(val, style: const TextStyle(fontSize: 12, color: C.dark, fontWeight: FontWeight.w500))),
    ]),
  );

  Widget _histChip(dynamic h) {
    final active = h['is_active'] == true;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? C.danger.withOpacity(.1) : C.border.withOpacity(.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: active ? C.danger.withOpacity(.4) : C.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(active ? Icons.check_circle : Icons.radio_button_unchecked, size: 13, color: active ? C.danger : C.grey),
        const SizedBox(width: 6),
        Text(h['type']?.toString() ?? '—', style: TextStyle(fontSize: 12, color: active ? C.danger : C.grey)),
      ]),
    );
  }

  Widget _actionBtn(IconData icon, String label, Color color, VoidCallback onTap, {bool isDanger = false}) =>
      SizedBox(width: double.infinity, child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: color, size: 18),
        label: Text(label, style: TextStyle(color: color)),
        style: OutlinedButton.styleFrom(side: BorderSide(color: color.withOpacity(.5)), padding: const EdgeInsets.symmetric(vertical: 13)),
      ));
}
