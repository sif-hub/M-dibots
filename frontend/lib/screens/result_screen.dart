import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:typed_data';
import '../main.dart';
import '../config/lang_provider.dart';
import '../services/pdf_service.dart';

class ResultScreen extends StatefulWidget {
  final Map<String, dynamic> apiResult;
  final bool isDemo;
  const ResultScreen({super.key, required this.apiResult, this.isDemo = false});
  @override
  State<ResultScreen> createState() => _ResultState();
}

class _ResultState extends State<ResultScreen> {
  bool _pdfLoading = false;

  Color  _sc(String? s) => switch(s){'critical'=>C.danger,'high'=>const Color(0xFFE67E22),'moderate'=>C.warning,_=>C.secondary};
  String _sl(String? s, LangProvider lp) => switch(s){'critical'=>lp.t('severity_critical'),'high'=>lp.t('severity_high'),'moderate'=>lp.t('severity_moderate'),_=>lp.t('severity_low')};
  String _se(String? s) => switch(s){'critical'=>'','high'=>'','moderate'=>'',_=>''};
  Color  _rc(int r)     => switch(r){1=>C.danger,2=>const Color(0xFFE67E22),3=>const Color(0xFF3498DB),_=>C.grey};

  Future<void> _downloadPdf() async {
    final lp = context.read<LangProvider>();
    setState(() => _pdfLoading = true);
    try {
      await PdfService.generateAndDownload(
        analysisData: widget.apiResult,
        lang: lp.lang,
        lp: lp,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(lp.t('pdf_success')),
          backgroundColor: C.secondary,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${lp.t("pdf_error")}: $e'),
          backgroundColor: C.danger,
        ));
      }
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp          = context.watch<LangProvider>();
    final diseases    = List<Map<String,dynamic>>.from(widget.apiResult['probable_diseases'] ?? []);
    final sev         = widget.apiResult['severity_level'] as String?;
    final urgLabel    = widget.apiResult['urgency_label']  as String? ?? '';
    final recs        = List<String>.from(widget.apiResult['recommendations']    ?? []);
    final advice      = List<String>.from(widget.apiResult['preliminary_advice'] ?? []);
    final warnings    = List<String>.from(widget.apiResult['warning_signs']      ?? []);
    final prescs      = List<Map<String,dynamic>>.from(widget.apiResult['prescriptions_detail'] ?? []);
    final conf        = (widget.apiResult['confidence'] as num?)?.toDouble() ?? 0.0;
    final symCount    = (widget.apiResult['symptoms_count'] as num?)?.toInt() ?? 0;
    final patAge      = widget.apiResult['patient_age'] as int?;
    final sevColor    = _sc(sev);

    return Scaffold(
      appBar: AppBar(
        title: Text(lp.t('result_title')),
        leading: const BackButton(),
        actions: [
          IconButton(
            icon: _pdfLoading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.picture_as_pdf_outlined),
            tooltip: lp.t('download_full_report'),
            onPressed: _pdfLoading ? null : _downloadPdf,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          // Badge démo
          if (widget.isDemo) Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: C.primary.withOpacity(.08), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.primary.withOpacity(.3))),
            child: Row(children: [
              const Icon(Icons.offline_bolt_outlined, color: C.primary, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(lp.t('demo_mode'), style: const TextStyle(fontSize: 12, color: C.primary))),
            ]),
          ),

          // Disclaimer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF9E6), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFFD700).withOpacity(.6))),
            child: Row(children: [
              const Icon(Icons.warning_amber_outlined, size: 16, color: Color(0xFF856404)),
              const SizedBox(width: 8),
              Expanded(child: Text(lp.t('disclaimer'), style: const TextStyle(fontSize: 12, color: Color(0xFF856404)))),
            ]),
          ),
          const SizedBox(height: 16),

          // Gravité
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: sevColor.withOpacity(.07), borderRadius: BorderRadius.circular(16), border: Border.all(color: sevColor.withOpacity(.35), width: 1.5)),
            child: Column(children: [
              Text(_se(sev), style: const TextStyle(fontSize: 42)),
              const SizedBox(height: 8),
              Text('${lp.t("severity")} : ${_sl(sev, lp)}',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: sevColor)),
              const SizedBox(height: 6),
              Text(urgLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: C.dark)),
              const SizedBox(height: 12),
              Row(children: [
                Text('${lp.t("ai_confidence")}:', style: const TextStyle(fontSize: 12, color: C.grey)),
                const SizedBox(width: 8),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: conf, backgroundColor: C.border, color: sevColor, minHeight: 7))),
                const SizedBox(width: 8),
                Text('${(conf * 100).toInt()}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: sevColor)),
              ]),
              const SizedBox(height: 4),
              Text('$symCount ${lp.t("symptoms_analyzed")}', style: const TextStyle(fontSize: 12, color: C.grey)),
              if (patAge != null) ...[
                const SizedBox(height: 4),
                Text('${lp.t("analysis_for_age")} $patAge ${lp.t("age_years")}',
                    style: const TextStyle(fontSize: 12, color: C.grey)),
              ],
            ]),
          ),
          const SizedBox(height: 20),

          // Maladies probables
          Text(lp.t('probable_diseases'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: C.dark)),
          const SizedBox(height: 12),
          if (diseases.isEmpty) _empty(lp)
          else ...diseases.map((d) => _diseaseCard(d, lp)),
          const SizedBox(height: 20),

          // Prescriptions
          if (prescs.isNotEmpty) ...[
            _section(
              lp.t('prescription_title'),
              Column(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: C.danger.withOpacity(.07), borderRadius: BorderRadius.circular(8), border: Border.all(color: C.danger.withOpacity(.3))),
                  child: Text(lp.t('prescription_note'), style: const TextStyle(fontSize: 11, color: C.danger)),
                ),
                ...prescs.map((p) => _prescriptionCard(p, lp)),
              ]),
              icon: '',
              borderColor: C.secondary,
            ),
            const SizedBox(height: 14),
          ],

          // Recommandations
          if (recs.isNotEmpty) ...[
            _section(lp.t('recommendations'), Column(children: recs.map((r) => _item(r, color: sevColor)).toList()), icon: '', borderColor: sevColor),
            const SizedBox(height: 14),
          ],

          // Conseils préliminaires
          if (advice.isNotEmpty) ...[
            _section(lp.t('preliminary_advice'), Column(children: advice.map((a) => _item(a)).toList()), icon: ''),
            const SizedBox(height: 14),
          ],

          // Signes d'alarme
          if (warnings.isNotEmpty) ...[
            _section(lp.t('warning_signs'), Column(children: warnings.map((w) => _item(w, color: C.danger)).toList()), icon: '', isAlert: true),
            const SizedBox(height: 14),
          ],

          // Bouton PDF + Actions
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _pdfLoading ? null : _downloadPdf,
              icon: _pdfLoading
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(_pdfLoading ? lp.t('pdf_generating') : lp.t('download_full_report')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53E3E),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(lp.t('new_analysis_btn')),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton.icon(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/home', (_) => false),
              icon: const Icon(Icons.home, size: 18),
              label: Text(lp.t('home_btn')),
              style: ElevatedButton.styleFrom(backgroundColor: C.secondary),
            )),
          ]),
          const SizedBox(height: 30),
        ]),
      ),
    );
  }

  Widget _diseaseCard(Map<String,dynamic> d, LangProvider lp) {
    final rank  = (d['rank'] as num?)?.toInt() ?? 0;
    final pct   = (d['probability_pct'] as num?)?.toDouble() ?? 0.0;
    final match = (d['matching_count'] as num?)?.toInt() ?? 0;
    final sev   = d['severity'] as String?;
    final color = _rc(rank);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: rank == 1 ? color.withOpacity(.5) : C.border),
        boxShadow: rank == 1 ? [BoxShadow(color: color.withOpacity(.1), blurRadius: 8, offset: const Offset(0, 2))] : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (rank == 1)
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
                child: const Text('1er', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))
          else
            Text('#$rank', style: const TextStyle(color: C.grey, fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          Expanded(child: Text(d['name_fr'] as String? ?? '—',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: C.dark))),
          Text('${pct.toStringAsFixed(1)}%',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: pct / 100, backgroundColor: C.border, color: color, minHeight: 7)),
        const SizedBox(height: 8),
        Row(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: _sc(sev).withOpacity(.1), borderRadius: BorderRadius.circular(6)),
              child: Text(_sl(sev, lp), style: TextStyle(fontSize: 10, color: _sc(sev), fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Text('$match ${lp.t("matching")}', style: const TextStyle(fontSize: 11, color: C.grey)),
          const Spacer(),
          if (d['is_priority'] == true)
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: C.warning.withOpacity(.15), borderRadius: BorderRadius.circular(6)),
                child: Text(lp.t('priority'), style: const TextStyle(fontSize: 10, color: C.warning))),
        ]),
        if ((d['reasoning_fr'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 8),
          Text(d['reasoning_fr'] as String,
              style: const TextStyle(fontSize: 11, color: C.grey, fontStyle: FontStyle.italic)),
        ],
      ]),
    );
  }

  Widget _prescriptionCard(Map<String,dynamic> p, LangProvider lp) {
    final route = switch(p['route'] as String? ?? 'oral') {
      'oral'          => ' ${lp.t("oral")}',
      'intraveneux'   => ' IV',
      'intravenous'   => ' IV',
      'intramusculaire'=> ' IM',
      'intramuscular' => ' IM',
      _               => ' ${p["route"]}',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: C.secondary.withOpacity(.04), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.secondary.withOpacity(.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.medication_outlined, size: 20, color: C.secondary),
          const SizedBox(width: 10),
          Expanded(child: Text(p['drug_name'] as String? ?? '—',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: C.dark))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: C.secondary.withOpacity(.1), borderRadius: BorderRadius.circular(8)),
              child: Text(p['age_group'] as String? ?? '', style: const TextStyle(fontSize: 10, color: C.secondary, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 10),
        _prescRow(' ${lp.t("dosage")}:', p['dosage'] as String? ?? ''),
        _prescRow(' ${lp.t("duration")}:', p['duration'] as String? ?? ''),
        _prescRow(' ${lp.t("route")}:', route),
        if ((p['notes'] as String?)?.isNotEmpty == true)
          _prescRow(' Note:', p['notes'] as String),
        if ((p['contraindications'] as String?)?.isNotEmpty == true) ...[
          const SizedBox(height: 6),
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: C.danger.withOpacity(.07), borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Icon(Icons.warning_amber_outlined, color: C.danger, size: 14),
              const SizedBox(width: 6),
              Expanded(child: Text('${lp.t("contraindications")}: ${p["contraindications"]}',
                  style: const TextStyle(fontSize: 11, color: C.danger))),
            ])),
        ],
      ]),
    );
  }

  Widget _prescRow(String label, String val) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12, color: C.grey))),
      Expanded(child: Text(val, style: const TextStyle(fontSize: 12, color: C.dark, fontWeight: FontWeight.w500))),
    ]),
  );

  Widget _section(String title, Widget child, {bool isAlert = false, Color? borderColor, String icon = ''}) =>
      Container(width: double.infinity, padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: isAlert ? C.danger.withOpacity(.04) : Colors.white, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor?.withOpacity(.4) ?? (isAlert ? C.danger.withOpacity(.3) : C.border))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isAlert ? C.danger : C.dark)),
          ]),
          const SizedBox(height: 12),
          child,
        ]));

  Widget _item(String text, {Color? color}) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('•', style: TextStyle(color: color ?? C.grey, fontSize: 18, height: 1.1)),
      const SizedBox(width: 8),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: C.dark))),
    ]));

  Widget _empty(LangProvider lp) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
    child: Column(children: [
      const Icon(Icons.search_off_outlined, size: 40, color: C.grey), const SizedBox(height: 10),
      Text(lp.t('no_disease_found'), textAlign: TextAlign.center, style: const TextStyle(color: C.grey)),
      const SizedBox(height: 6),
      Text(lp.t('add_more_symptoms'), textAlign: TextAlign.center, style: const TextStyle(color: C.grey, fontSize: 12)),
    ]));
}
