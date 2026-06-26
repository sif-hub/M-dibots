import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';
import '../config/lang_provider.dart';
import '../services/api_service.dart';
import 'result_screen.dart';

class SymptomScreen extends StatefulWidget {
  const SymptomScreen({super.key});
  @override
  State<SymptomScreen> createState() => _SymptomState();
}

class _SymptomState extends State<SymptomScreen> {
  //  FIX bug persistance: liste mutable réinitialisée à chaque ouverture
  List<String> _selected = [];
  double _temp     = 37.0;
  int    _duration = 1;
  bool   _loading  = false;

  @override
  void initState() {
    super.initState();
    _selected = [];   // toujours vide à l'arrivée sur l'écran
    _temp     = 37.0;
    _duration = 1;
  }

  final _allSymptoms = [
    {'code':'fever',       'fr':'Fièvre',                    'cat':'general'},
    {'code':'chills',      'fr':'Frissons',                  'cat':'general'},
    {'code':'fatigue',     'fr':'Fatigue intense',           'cat':'general'},
    {'code':'body_aches',  'fr':'Courbatures / douleurs',    'cat':'general'},
    {'code':'sweating',    'fr':'Sueurs nocturnes',          'cat':'general'},
    {'code':'weight_loss', 'fr':'Perte de poids',            'cat':'general'},
    {'code':'pallor',      'fr':'Pâleur / anémie',           'cat':'general'},
    {'code':'cough',       'fr':'Toux',                      'cat':'respiratory'},
    {'code':'breathless',  'fr':'Essoufflement',             'cat':'respiratory'},
    {'code':'chest_pain',  'fr':'Douleur thoracique',        'cat':'respiratory'},
    {'code':'runny_nose',  'fr':'Rhinorrhée (nez qui coule)','cat':'respiratory'},
    {'code':'sore_throat', 'fr':'Odynophagie (mal de gorge)','cat':'respiratory'},
    {'code':'headache',    'fr':'Céphalée (maux de tête)',   'cat':'neurological'},
    {'code':'dizziness',   'fr':'Vertiges',                  'cat':'neurological'},
    {'code':'confusion',   'fr':'Confusion mentale',         'cat':'neurological'},
    {'code':'neck_stiff',  'fr':'Raideur de nuque',          'cat':'neurological'},
    {'code':'seizures',    'fr':'Convulsions',               'cat':'neurological'},
    {'code':'vomiting',    'fr':'Vomissements',              'cat':'digestive'},
    {'code':'diarrhea',    'fr':'Diarrhée',                  'cat':'digestive'},
    {'code':'abdominal',   'fr':'Douleurs abdominales',      'cat':'digestive'},
    {'code':'nausea',      'fr':'Nausées',                   'cat':'digestive'},
    {'code':'jaundice',    'fr':'Ictère (yeux/peau jaunes)', 'cat':'digestive'},
    {'code':'burn_urin',   'fr':'Brûlure mictionnelle',      'cat':'urinary'},
    {'code':'freq_urin',   'fr':'Pollakiurie (urines fréq.)','cat':'urinary'},
    {'code':'blood_urin',  'fr':'Hématurie (sang urines)',   'cat':'urinary'},
    {'code':'rash',        'fr':'Éruption cutanée / rash',   'cat':'skin'},
    {'code':'itching',     'fr':'Prurit (démangeaisons)',    'cat':'skin'},
    {'code':'bleeding',    'fr':'Saignements / hémorragie',  'cat':'skin'},
    {'code':'joint_pain',  'fr':'Arthralgie (douleurs art.)','cat':'skin'},
    {'code':'eye_pain',    'fr':'Douleur oculaire',          'cat':'skin'},
  ];

  // ===== Prescriptions MINSANTÉ Cameroun (adaptées à l'âge) =====
  List<Map<String,dynamic>> _prescriptions(String code, int? age) {
    final isAdult = age == null || age >= 18;
    final isBaby  = !isAdult && (age ?? 0) < 5;
    final lbl     = isAdult ? 'Adulte (≥18 ans)'
                  : isBaby  ? 'Nourrisson/Enfant (<5 ans)'
                  : 'Enfant $age ans (5–17 ans)';

    final Map<String, List<Map<String,dynamic>>> db = {
      'malaria': [
        {
          'drug_name': 'Artéméther + Luméfantrine (Coartem®)',
          'dosage': isAdult
              ? '4 cp (20mg/120mg) à H0, H8, puis 4cp matin+soir pendant 2 jours (6 prises)'
              : isBaby
                  ? 'Artéméther injectable 1,6 mg/kg IM à H0, H12, H24 (paludisme grave <5 ans)'
                  : '5–14 kg: 1cp; 15–24 kg: 2cp; 25–34 kg: 3cp — même schéma (6 prises)',
          'duration': '3 jours',
          'route': 'Orale',
          'minsante_ref': 'PNLP Cameroun — Guide national prise en charge du paludisme',
          'notes': 'Prendre avec nourriture ou lait gras. 1ère intention paludisme simple. Paludisme grave: Artésunate IV/IM hospitalier.',
          'contraindications': '1er trimestre grossesse (utiliser Quinine IV); allergie artémisinines',
          'age_group': lbl,
        },
        {
          'drug_name': 'Paracétamol 500mg',
          'dosage': isAdult ? '1g (2cp) toutes les 6–8h si T° > 38,5°C (max 4g/j)'
                            : '15 mg/kg/prise toutes les 6h',
          'duration': 'Selon fièvre',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique et Thérapeutique MINSANTÉ',
          'notes': 'Ne pas dépasser 4g/j adulte. Éviter aspirine.',
          'contraindications': 'Insuffisance hépatique sévère',
          'age_group': lbl,
        },
      ],
      'typhoid': [
        {
          'drug_name': 'Azithromycine 250mg',
          'dosage': isAdult ? '500 mg/j en 1 prise (à jeun)' : '20 mg/kg/j en 1 prise (max 500 mg)',
          'duration': '7 jours',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique et Thérapeutique MINSANTÉ / OMS Afrique',
          'notes': 'Forme grave: Ceftriaxone 50–100 mg/kg/j IV 10–14 jours.',
          'contraindications': 'Allergie macrolides; allongement QT',
          'age_group': lbl,
        },
      ],
      'cholera': [
        {
          'drug_name': ' SRO (Sels de Réhydratation Orale) — PRIORITÉ ABSOLUE',
          'dosage': isAdult ? '3L en 4h phase attaque, puis 500ml après chaque selle'
                   : isBaby ? '75 ml/kg en 4h — URGENCE hospitalisation pédiatrique'
                            : '75 ml/kg en 4h, puis 10–20 ml/kg/selle',
          'duration': "Jusqu'à arrêt diarrhée",
          'route': 'Orale',
          'minsante_ref': 'Guide SIMR MINSANTÉ — Protocole choléra',
          'notes': 'Recette maison: 1L eau bouillie + 6 càc sucre + 1 càc sel. Déshydratation sévère: Ringer lactate IV.',
          'contraindications': 'Aucune',
          'age_group': lbl,
        },
        {
          'drug_name': 'Doxycycline 100mg',
          'dosage': isAdult ? '300 mg dose unique'
                   : isBaby ? 'Érythromycine 12,5 mg/kg ×4/j (3 jours) — Doxycycline CI <8 ans'
                            : '2–4 mg/kg dose unique (max 300 mg)',
          'duration': isBaby ? '3 jours' : '1 jour (dose unique)',
          'route': 'Orale',
          'minsante_ref': 'Guide SIMR MINSANTÉ',
          'notes': 'Réduit durée et sévérité. Association obligatoire avec SRO.',
          'contraindications': 'Grossesse; enfants <8 ans (→ érythromycine)',
          'age_group': lbl,
        },
      ],
      'tuberculosis': [
        {
          'drug_name': 'Protocole RHZE (R+H+Z+E)',
          'dosage': isAdult
              ? 'Phase intensive 2 mois: RHZE quotidien\nPhase continuation 4 mois: RH quotidien'
              : 'R: 10–20 mg/kg, H: 10–15 mg/kg, Z: 30–40 mg/kg, E: 15–25 mg/kg/j',
          'duration': '6 mois (2RHZE + 4RH)',
          'route': 'Orale',
          'minsante_ref': 'PNLT Cameroun — Programme National Lutte contre la Tuberculose',
          'notes': ' DOTS obligatoire. Ne JAMAIS interrompre. Déclaration obligatoire PNLT.',
          'contraindications': 'Insuffisance hépatique sévère; neuropathie (INH); névrite optique (E)',
          'age_group': lbl,
        },
      ],
      'pneumonia': [
        {
          'drug_name': 'Amoxicilline-Acide clavulanique (Augmentin® 1g)',
          'dosage': isAdult ? '1g/125mg toutes les 8–12h avec repas'
                   : isBaby ? '40–45 mg/kg/j amoxicilline en 3 prises — sirop'
                            : '40 mg/kg/j en 3 prises',
          'duration': isAdult ? '7 jours' : '5 jours',
          'route': 'Orale',
          'minsante_ref': 'Guide PCIME MINSANTÉ — Protocoles IRA',
          'notes': 'Pneumonie communautaire non grave. Signes gravité (SpO2 <94%, FR >30/min): hospitalisation + C3G IV.',
          'contraindications': 'Allergie pénicillines → Azithromycine 500mg/j 5j',
          'age_group': lbl,
        },
      ],
      'uti': [
        {
          'drug_name': 'Cotrimoxazole (Bactrim Forte® 160/800mg)',
          'dosage': isAdult ? '1 cp forte 2×/j avec repas' : '4 mg TMP + 20 mg SMX /kg/dose 2×/j',
          'duration': isAdult ? '7 j (femme) / 14 j (homme/infection haute)' : '7 jours',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique et Thérapeutique MINSANTÉ',
          'notes': 'Boire 2L eau/j. Si résistance >20%: Ciprofloxacine 500mg 2×/j.',
          'contraindications': 'Allergie sulfamides; IRC sévère; G6PD; grossesse ≥36 sem.',
          'age_group': lbl,
        },
      ],
      'gastroenteritis': [
        {
          'drug_name': 'SRO + Zinc',
          'dosage': isAdult ? 'SRO 500ml/selle, 2–3L/j\nZinc 20mg/j'
                   : isBaby ? 'SRO 10–20ml/kg/selle\nZinc 10mg/j'
                            : 'SRO 200–400ml/selle\nZinc 20mg/j',
          'duration': "Jusqu'à guérison",
          'route': 'Orale',
          'minsante_ref': 'Guide PCIME MINSANTÉ — Diarrhée enfant',
          'notes': 'Zinc réduit durée et prévient rechutes 3 mois. Continuer allaitement.',
          'contraindications': 'Aucune pour SRO',
          'age_group': lbl,
        },
        {
          'drug_name': 'Métronidazole 250mg',
          'dosage': isAdult ? '500mg 3×/j' : '10 mg/kg 3×/j (max 500mg)',
          'duration': '7 jours',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique et Thérapeutique MINSANTÉ',
          'notes': 'Si diarrhée >14j ou sang dans selles (parasites).',
          'contraindications': '1er trim. grossesse; éviter alcool',
          'age_group': lbl,
        },
      ],
      'meningitis': [
        {
          'drug_name': ' Ceftriaxone IV — URGENCE HOSPITALIÈRE',
          'dosage': isAdult ? '2–4g IV en 1–2 inj./j' : '50–100 mg/kg/j IV en 1–2 inj. (max 4g)',
          'duration': '10–14 jours',
          'route': 'Intraveineuse',
          'minsante_ref': 'Guide SIMR MINSANTÉ — Méningite bactérienne',
          'notes': ' URGENCE ABSOLUE. Tout retard = mortalité accrue. Dexaméthasone 0,15 mg/kg IV avant le 1er ATB.',
          'contraindications': 'Allergie C3G → Chloramphénicol',
          'age_group': lbl,
        },
      ],
      'dengue': [
        {
          'drug_name': 'Paracétamol (SEUL antipyrétique autorisé)',
          'dosage': isAdult ? '1g toutes les 6h (max 4g/j)' : '15 mg/kg toutes les 6h',
          'duration': 'Phase fébrile',
          'route': 'Orale',
          'minsante_ref': 'Protocole dengue OMS / MINSANTÉ Cameroun',
          'notes': ' ASPIRINE FORMELLEMENT CI (risque hémorragique).  IBUPROFÈNE CI.',
          'contraindications': ' Aspirine CI absolue;  AINS CI',
          'age_group': lbl,
        },
      ],
      'hypertension': [
        {
          'drug_name': 'Amlodipine 5mg',
          'dosage': isAdult ? '5mg/j, augmenter à 10mg si PA >140/90 à 4 semaines' : 'Non applicable',
          'duration': 'Traitement continu à vie',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique MINSANTÉ — Maladies cardiovasculaires',
          'notes': 'Hygiène: sel <5g/j, exercice 30min/j, arrêt tabac/alcool.',
          'contraindications': 'Grossesse → Méthyldopa ou Labétalol',
          'age_group': lbl,
        },
      ],
      'diabetes': [
        {
          'drug_name': 'Metformine 500mg',
          'dosage': isAdult ? '500mg 2×/j au repas, augmenter jusqu\'à 2g/j' : 'Avis pédiatrique spécialisé',
          'duration': 'Traitement continu',
          'route': 'Orale',
          'minsante_ref': 'Guide Clinique MINSANTÉ — Diabète',
          'notes': 'Glycémie cible à jeun: 0,7–1,3 g/L. HbA1c <7%.',
          'contraindications': 'DFG <30 mL/min; insuffisance hépatique; alcool',
          'age_group': lbl,
        },
      ],
      'ari': [
        {
          'drug_name': 'Amoxicilline 500mg (si bactérien)',
          'dosage': isAdult ? '500mg 3×/j' : '40 mg/kg/j en 3 prises',
          'duration': '7 jours',
          'route': 'Orale',
          'minsante_ref': 'Guide PCIME MINSANTÉ — IRA',
          'notes': 'Si viral: traitement symptomatique uniquement. Lavages nasaux sérum phy.',
          'contraindications': 'Allergie pénicilline → macrolides',
          'age_group': lbl,
        },
      ],
      'hepatitis_b': [
        {
          'drug_name': 'Ténofovir Disoproxil Fumarate (TDF) 300mg',
          'dosage': isAdult ? '300mg une fois/j' : 'Avis spécialisé pédiatrique',
          'duration': 'Long terme (selon suivi virologique)',
          'route': 'Orale',
          'minsante_ref': 'Programme National Lutte Hépatites — MINSANTÉ',
          'notes': 'Si ADN VHB >2000 UI/mL. Suivi virologique /6 mois. Éviter alcool.',
          'contraindications': 'DFG <30 mL/min (adapter dose)',
          'age_group': lbl,
        },
      ],
      'covid19': [
        {
          'drug_name': 'Paracétamol (traitement symptomatique)',
          'dosage': isAdult ? '1g toutes les 6–8h' : '15 mg/kg toutes les 6–8h',
          'duration': 'Pendant la fièvre',
          'route': 'Orale',
          'minsante_ref': 'Plan Réponse COVID-19 MINSANTÉ Cameroun',
          'notes': 'Isolement 10j. Surveiller SpO2. SpO2 <94%: hospitalisation + O2.',
          'contraindications': 'Insuffisance hépatique',
          'age_group': lbl,
        },
      ],
    };
    return db[code] ?? [];
  }

  // ===== Moteur IA local (mode démo sans backend) =====
  Map<String, dynamic> _localAI(LangProvider lp, int? age) {
    const ds = {
      'malaria':         ['fever','chills','headache','body_aches','fatigue','sweating','vomiting','pallor'],
      'typhoid':         ['fever','headache','body_aches','vomiting','diarrhea','abdominal','fatigue'],
      'cholera':         ['diarrhea','vomiting','fatigue','body_aches'],
      'tuberculosis':    ['cough','weight_loss','sweating','fatigue','fever','breathless','chest_pain'],
      'pneumonia':       ['cough','fever','breathless','chest_pain','fatigue','headache'],
      'covid19':         ['fever','cough','fatigue','breathless','body_aches','headache','sore_throat'],
      'dengue':          ['fever','headache','body_aches','rash','eye_pain','joint_pain','vomiting','bleeding'],
      'meningitis':      ['fever','headache','neck_stiff','vomiting','confusion','seizures'],
      'hepatitis_b':     ['jaundice','fatigue','abdominal','nausea','fever'],
      'uti':             ['burn_urin','freq_urin','blood_urin','abdominal','fever'],
      'gastroenteritis': ['vomiting','diarrhea','nausea','abdominal','fever'],
      'ari':             ['cough','runny_nose','sore_throat','fever','fatigue'],
      'hypertension':    ['headache','dizziness','chest_pain','breathless'],
      'diabetes':        ['freq_urin','fatigue','weight_loss','dizziness'],
    };
    const namesFr = {
      'malaria':'Paludisme','typhoid':'Typhoïde','cholera':'Choléra',
      'tuberculosis':'Tuberculose','pneumonia':'Pneumonie','covid19':'COVID-19',
      'dengue':'Dengue','meningitis':'Méningite','hepatitis_b':'Hépatite B',
      'uti':'Infection urinaire','gastroenteritis':'Gastro-entérite',
      'ari':'Infection respiratoire aiguë','hypertension':'Hypertension',
      'diabetes':'Diabète',
    };
    const sevMap = {
      'malaria':'high','typhoid':'high','cholera':'critical','tuberculosis':'high',
      'pneumonia':'high','covid19':'moderate','dengue':'moderate','meningitis':'critical',
      'hepatitis_b':'high','uti':'moderate','gastroenteritis':'moderate',
      'ari':'low','hypertension':'moderate','diabetes':'moderate',
    };

    final snap   = List<String>.from(_selected);
    final scores = <String,Map<String,dynamic>>{};
    for (final e in ds.entries) {
      int m = snap.where(e.value.contains).length;
      if (m == 0) continue;
      double p = (m / e.value.length) * 100;
      if (_temp > 38.5 && e.value.contains('fever')) p *= 1.08;
      if (_duration > 14 && e.key == 'tuberculosis') p *= 1.15;
      if ((snap.contains('neck_stiff') || snap.contains('seizures')) && e.key == 'meningitis') p *= 1.2;
      scores[e.key] = {'pct': p.clamp(0, 99.9), 'matched': m, 'sev': sevMap[e.key]};
    }
    final sorted = scores.entries.toList()..sort((a,b) => b.value['pct'].compareTo(a.value['pct']));
    final top5   = sorted.take(5).toList();

    String sev = top5.isEmpty ? 'low' : (top5.first.value['sev'] as String);
    if (_temp > 40) sev = 'high';
    if (snap.contains('seizures') || snap.contains('confusion') || snap.contains('neck_stiff')) sev = 'critical';
    if ({'meningitis','cholera'}.intersection(top5.take(2).map((e)=>e.key).toSet()).isNotEmpty) sev = 'critical';

    final urgLabel = switch(sev){
      'critical' => lp.t('urg_emergency'),
      'high'     => lp.t('urg_quick'),
      'moderate' => lp.t('urg_recommended'),
      _          => lp.t('urg_monitoring'),
    };

    final topCode = top5.isEmpty ? '' : top5.first.key;
    final prescs  = _prescriptions(topCode, age); //  Toujours calculé

    return {
      'analysis_id': 0,
      'created_at':  DateTime.now().toIso8601String(),
      'probable_diseases': top5.asMap().entries.map((e) => {
        'rank':            e.key + 1,
        'name_fr':         namesFr[e.value.key] ?? e.value.key,
        'probability_pct': e.value.value['pct'],
        'matching_count':  e.value.value['matched'],
        'severity':        e.value.value['sev'],
        'confidence':      e.value.value['pct'] / 100,
        'is_priority':     true,
        'reasoning_fr':    '${e.value.value["matched"]} symptôme(s) sur ${snap.length}. Réf: MINSANTÉ Cameroun.',
      }).toList(),
      'severity_level': sev,
      'urgency_level':  sev,
      'urgency_label':  urgLabel,
      'recommendations': [
        sev == 'critical' ? ' URGENCE: Rendez-vous immédiatement aux urgences ou appelez le 15.'
            : sev == 'high'     ? ' Consultez un médecin dans les 24 heures.'
            : ' Prenez rendez-vous avec un médecin dès que possible.',
        if (topCode == 'malaria')     ' Moustiquaire imprégnée obligatoire. Éliminer eaux stagnantes.',
        if (topCode == 'cholera' || topCode == 'typhoid') ' Eau bouillie uniquement. Lavage des mains au savon.',
        if (topCode == 'tuberculosis') ' Porter masque. Aérer les pièces. DOTS obligatoire.',
      ],
      'preliminary_advice': [
        ' Boire au moins 2L eau/jour',
        ' Repos au lit, éviter efforts physiques',
        ' Surveiller température toutes les 6h',
        ' Noter évolution symptômes pour le médecin',
        ' Ne prendre aucun médicament sans avis médical',
      ],
      'warning_signs': sev == 'critical' || sev == 'high' ? [
        ' Convulsions / perte de conscience → urgences',
        ' Difficultés respiratoires sévères → urgences',
        ' Fièvre > 40°C persistante malgré traitement',
        ' Confusion mentale / désorientation',
        ' Vomissements incoercibles',
      ] : [],
      'prescriptions_detail': prescs,
      'patient_age':          age,
      'confidence':           top5.isEmpty ? 0.0 : top5.first.value['pct'] / 100,
      'symptoms_count':       snap.length,
      'disclaimer':           lp.t('disclaimer'),
    };
  }

  Future<void> _analyze() async {
    final lp   = context.read<LangProvider>();
    final snap = List<String>.from(_selected);
    if (snap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lp.t('select_symptom')), backgroundColor: C.warning));
      return;
    }
    setState(() => _loading = true);
    final prefs = await SharedPreferences.getInstance();
    final age   = prefs.getInt('user_age');
    try {
      final res = await ApiService.analyze(
        symptoms: snap, temperature: _temp, durationDays: _duration, language: lp.lang);

      final prescsFromApi = List.from(res['prescriptions_detail'] ?? []);
      if (prescsFromApi.isEmpty) {
        const codeMap = {
          'Paludisme':'malaria','Typhoïde':'typhoid','Choléra':'cholera',
          'Tuberculose':'tuberculosis','Pneumonie':'pneumonia','COVID-19':'covid19',
          'Dengue':'dengue','Méningite':'meningitis','Hépatite B':'hepatitis_b',
          'Infection urinaire':'uti','Gastro-entérite':'gastroenteritis',
          'Infection respiratoire aiguë':'ari','Hypertension':'hypertension',
          'Diabète':'diabetes',
        };
        final diseases = List<Map<String,dynamic>>.from(res['probable_diseases'] ?? []);
        if (diseases.isNotEmpty) {
          final topCode = codeMap[diseases.first['name_fr'] as String? ?? ''] ?? '';
          res['prescriptions_detail'] = _prescriptions(topCode, age);
        }
      }
      if (res['patient_age'] == null) res['patient_age'] = age;
      if (mounted) Navigator.push(context,
          MaterialPageRoute(builder: (_) => ResultScreen(apiResult: res)));
    } catch (_) {
      final res = _localAI(lp, age);
      if (mounted) Navigator.push(context,
          MaterialPageRoute(builder: (_) => ResultScreen(apiResult: res, isDemo: true)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    final catLabels = {
      'general':      lp.t('cat_general'),
      'respiratory':  lp.t('cat_respiratory'),
      'neurological': lp.t('cat_neurological'),
      'digestive':    lp.t('cat_digestive'),
      'urinary':      lp.t('cat_urinary'),
      'skin':         lp.t('cat_skin'),
    };
    final grouped = <String,List<Map>>{};
    for (final s in _allSymptoms) {
      grouped.putIfAbsent(catLabels[s['cat']] ?? s['cat']!, ()=>[]).add(s);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(lp.t('symptom_title')),
        leading: const BackButton(),
        actions: [
          if (_selected.isNotEmpty) ...[
            Chip(label: Text('${_selected.length}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: C.primary, side: BorderSide.none),
            IconButton(
              icon: const Icon(Icons.refresh, color: C.danger),
              tooltip: 'Effacer tout',
              onPressed: () => setState(() { _selected = []; _temp = 37.0; _duration = 1; }),
            ),
          ],
        ],
      ),
      body: Column(children: [
        LinearProgressIndicator(
          value: _selected.isEmpty ? 0 : (_selected.length / 10).clamp(0.03, 1.0),
          backgroundColor: C.border, color: C.secondary, minHeight: 4),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: C.primary.withOpacity(.07), borderRadius: BorderRadius.circular(12)),
              child: Row(children: [const Icon(Icons.info_outline, size: 20, color: C.primary),const SizedBox(width:10),
                Expanded(child: Text(lp.t('symptom_hint'), style: const TextStyle(color: C.dark, fontSize: 13)))])),
            const SizedBox(height: 16),
            _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${lp.t("temperature")}: ${_temp.toStringAsFixed(1)}°C',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              Row(children: [
                const Text('35°', style: TextStyle(color: C.grey, fontSize: 12)),
                Expanded(child: Slider(
                  value: _temp, min: 35, max: 42, divisions: 14,
                  activeColor: _temp>39.5 ? C.danger : _temp>37.5 ? C.warning : C.secondary,
                  onChanged: (v) => setState(() => _temp = v))),
                const Text('42°', style: TextStyle(color: C.grey, fontSize: 12)),
              ]),
              Center(child: _tempBadge(lp)),
            ])),
            const SizedBox(height: 10),
            _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${lp.t("duration")}: $_duration ${lp.t("days")}',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              Row(children: [
                const Text('1', style: TextStyle(color: C.grey, fontSize: 12)),
                Expanded(child: Slider(
                  value: _duration.toDouble(), min: 1, max: 30, divisions: 29,
                  activeColor: C.primary,
                  onChanged: (v) => setState(() => _duration = v.round()))),
                const Text('30', style: TextStyle(color: C.grey, fontSize: 12)),
              ]),
            ])),
            const SizedBox(height: 20),
            ...grouped.entries.map((entry) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(entry.key, style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold, color: C.dark))),
                Wrap(spacing: 8, runSpacing: 8,
                  children: entry.value.map((s) {
                    final code = s['code'] as String;
                    final sel  = _selected.contains(code);
                    return FilterChip(
                      label: Text(s['fr'] as String,
                          style: TextStyle(
                            color: sel ? C.primary : C.dark,
                            fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 13)),
                      selected: sel,
                      onSelected: (_) => setState(() {
                        final n = List<String>.from(_selected);
                        sel ? n.remove(code) : n.add(code);
                        _selected = n;
                      }),
                      selectedColor: C.primary.withOpacity(.12),
                      checkmarkColor: C.primary,
                      side: BorderSide(color: sel ? C.primary : C.border),
                    );
                  }).toList()),
                const Divider(height: 24),
              ])),
            const SizedBox(height: 80),
          ]),
        )),
      ]),
      bottomNavigationBar: SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16,8,16,16),
        child: ElevatedButton(
          onPressed: _loading ? null : _analyze,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
            backgroundColor: _selected.isEmpty ? Colors.grey.shade400 : C.secondary),
          child: _loading
              ? const SizedBox(width:24,height:24,child:CircularProgressIndicator(color:Colors.white,strokeWidth:2))
              : Text(_selected.isEmpty
                    ? lp.t('select_symptom')
                    : '${lp.t("analyze_btn")} (${_selected.length})',
                  style: const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
        ),
      )),
    );
  }

  Widget _tempBadge(LangProvider lp) {
    if (_temp > 40)   return _badge(lp.t('temp_very_high'), C.danger);
    if (_temp > 39)   return _badge(lp.t('temp_high'),      C.warning);
    if (_temp > 37.5) return _badge(lp.t('temp_mild'),      Colors.amber);
    return _badge(lp.t('temp_normal'), C.secondary);
  }
  Widget _badge(String t, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal:12,vertical:5),
    decoration: BoxDecoration(color:c.withOpacity(.1),borderRadius:BorderRadius.circular(20)),
    child: Text(t,style:TextStyle(color:c,fontWeight:FontWeight.w600,fontSize:13)));
  Widget _card(Widget child) => Container(
    width:double.infinity,padding:const EdgeInsets.all(16),
    decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:C.border)),
    child:child);
}
