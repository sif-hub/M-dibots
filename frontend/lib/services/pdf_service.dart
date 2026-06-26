import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../config/lang_provider.dart';

/// Couleurs MédiBot pour le PDF (mêmes valeurs que main.dart, dupliquées
/// ici car le package pdf utilise PdfColor, pas Color de Flutter).
class _Pal {
  static final primary   = PdfColor.fromHex('#0057B8');
  static final secondary = PdfColor.fromHex('#00A878');
  static final danger    = PdfColor.fromHex('#E63946');
  static final warning   = PdfColor.fromHex('#F4A261');
  static final grey      = PdfColor.fromHex('#6B7280');
  static final dark      = PdfColor.fromHex('#1A1A2E');
  static final border    = PdfColor.fromHex('#E5E7EB');
  static final bgWarn    = PdfColor.fromHex('#FFF9E6');
  static final bgDanger  = PdfColor.fromHex('#FFF5F5');
  static final bgGreen   = PdfColor.fromHex('#F0FDF4');
}

class PdfService {
  /// Point d'entrée principal: construit le PDF puis ouvre la boîte de
  /// dialogue native de partage/impression/sauvegarde (fonctionne sur
  /// Android, iOS, Web et Desktop grâce au package `printing`).
  static Future<void> generateAndDownload({
    required Map<String, dynamic> analysisData,
    required String lang,
    required LangProvider lp,
    BuildContext? context,
  }) async {
    final isRecord = analysisData['is_medical_record'] == true;
    final doc = isRecord
        ? await _buildMedicalRecordPdf(analysisData, lp)
        : await _buildAnalysisReportPdf(analysisData, lp);

    final fileName = isRecord
        ? 'medibot_dossier_medical_${DateTime.now().millisecondsSinceEpoch}.pdf'
        : 'medibot_ordonnance_${DateTime.now().millisecondsSinceEpoch}.pdf';

    // Sur mobile/web: ouvre le sélecteur natif (partager / imprimer / enregistrer).
    // Sur desktop: ouvre directement la boîte de dialogue d'impression du PDF.
    await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
  }

  /// Affiche un aperçu plein écran du PDF avant de le partager/imprimer.
  static void showPreview(BuildContext context, Map<String, dynamic> data, LangProvider lp) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => _PdfPreviewScreen(data: data, lp: lp)));
  }

  // ── Logo MédiBot (croix médicale vectorielle, dessinée nativement) ───────
  static pw.Widget _logo({double size = 40}) {
    return pw.Container(
      width: size, height: size,
      decoration: pw.BoxDecoration(
        color: _Pal.primary,
        shape: pw.BoxShape.circle,
        border: pw.Border.all(color: _Pal.secondary, width: 1.5),
      ),
      child: pw.Center(
        child: pw.Stack(alignment: pw.Alignment.center, children: [
          pw.Container(width: size * 0.45, height: size * 0.12, color: PdfColors.white),
          pw.Container(width: size * 0.12, height: size * 0.45, color: PdfColors.white),
          pw.Container(width: size * 0.16, height: size * 0.16,
              decoration: pw.BoxDecoration(color: _Pal.secondary, shape: pw.BoxShape.circle)),
        ]),
      ),
    );
  }

  static pw.Widget _header(String title, String dateStr) => pw.Container(
    padding: const pw.EdgeInsets.all(16),
    decoration: pw.BoxDecoration(color: _Pal.primary, borderRadius: pw.BorderRadius.circular(10)),
    child: pw.Row(children: [
      _logo(size: 42),
      pw.SizedBox(width: 14),
      pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text('MédiBot Cameroun', style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 3),
        pw.Text(title, style: pw.TextStyle(color: PdfColors.white, fontSize: 11)),
        pw.SizedBox(height: 6),
        pw.Text('Date: $dateStr', style: pw.TextStyle(color: PdfColors.white, fontSize: 9)),
      ])),
    ]),
  );

  static pw.Widget _disclaimerBox(String title, String text) => pw.Container(
    padding: const pw.EdgeInsets.all(10),
    margin: const pw.EdgeInsets.only(top: 12, bottom: 12),
    decoration: pw.BoxDecoration(color: _Pal.bgWarn, borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColor.fromHex('#FFD700'))),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text(' $title', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#856404'))),
      pw.SizedBox(height: 4),
      pw.Text(text, style: pw.TextStyle(fontSize: 9, color: PdfColor.fromHex('#856404'))),
    ]),
  );

  static pw.Widget _sectionTitle(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 8, top: 4),
    child: pw.Text(t, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _Pal.dark)),
  );

  static pw.Widget _bullet(String text, {PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 5),
    child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Text('•  ', style: pw.TextStyle(color: color ?? _Pal.grey, fontSize: 11)),
      pw.Expanded(child: pw.Text(text, style: pw.TextStyle(fontSize: 10, color: _Pal.dark))),
    ]),
  );

  static pw.Widget _footer(String generatedBy, String dateStr) => pw.Column(children: [
    pw.Divider(color: _Pal.border),
    pw.SizedBox(height: 6),
    pw.Center(child: pw.Text('$generatedBy • $dateStr', style: pw.TextStyle(fontSize: 8, color: _Pal.grey))),
  ]);

  // ── PDF d'ANALYSE (résultats IA + prescriptions) ──────────────────────────
  static Future<pw.Document> _buildAnalysisReportPdf(Map<String, dynamic> data, LangProvider lp) async {
    final doc = pw.Document();

    final diseases  = List<Map<String, dynamic>>.from(data['probable_diseases'] ?? []);
    final sev       = data['severity_level'] as String? ?? 'low';
    final urgLabel  = data['urgency_label']  as String? ?? '';
    final recs      = List<String>.from(data['recommendations']    ?? []);
    final advice    = List<String>.from(data['preliminary_advice'] ?? []);
    final warnings  = List<String>.from(data['warning_signs']      ?? []);
    final prescs    = List<Map<String, dynamic>>.from(data['prescriptions_detail'] ?? []);
    final patAge    = data['patient_age'] as int?;
    final symCount  = (data['symptoms_count'] as num?)?.toInt() ?? 0;
    final conf      = ((data['confidence'] as num?)?.toDouble() ?? 0.0) * 100;
    final dateStr   = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    final sevColor = switch (sev) {
      'critical' => _Pal.danger, 'high' => PdfColor.fromHex('#E67E22'),
      'moderate' => _Pal.warning, _ => _Pal.secondary,
    };
    final sevLabel = switch (sev) {
      'critical' => lp.t('severity_critical'), 'high' => lp.t('severity_high'),
      'moderate' => lp.t('severity_moderate'), _ => lp.t('severity_low'),
    };

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        _header("${lp.t('prescription_title')} & ${lp.t('report_analysis')}", dateStr),
        _disclaimerBox(lp.t('report_disclaimer'), lp.t('report_disclaimer_text')),

        // Gravité
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(color: PdfColor(sevColor.red, sevColor.green, sevColor.blue, 0.08),
              borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: sevColor, width: 1)),
          child: pw.Column(children: [
            pw.Text('${lp.t("severity")}: $sevLabel', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: sevColor)),
            pw.SizedBox(height: 4),
            pw.Text(urgLabel, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _Pal.dark)),
            pw.SizedBox(height: 6),
            pw.Text('${lp.t("ai_confidence")}: ${conf.toInt()}%   |   '
                '${patAge != null ? "${lp.t("analysis_for_age")} $patAge ${lp.t("age_years")}   |   " : ""}'
                '$symCount ${lp.t("symptoms_analyzed")}',
                style: pw.TextStyle(fontSize: 9, color: _Pal.grey)),
          ]),
        ),
        pw.SizedBox(height: 14),

        // Maladies probables
        if (diseases.isNotEmpty) ...[
          _sectionTitle(' ${lp.t("probable_diseases")}'),
          ...diseases.map((d) {
            final rank  = (d['rank'] as num?)?.toInt() ?? 0;
            final pct   = (d['probability_pct'] as num?)?.toDouble() ?? 0.0;
            final match = (d['matching_count'] as num?)?.toInt() ?? 0;
            final name  = d['name_fr'] as String? ?? '—';
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: rank == 1 ? _Pal.danger : _Pal.border),
                borderRadius: pw.BorderRadius.circular(6),
                color: rank == 1 ? _Pal.bgDanger : PdfColors.white,
              ),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
                  pw.Text('#$rank  $name', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text('${pct.toStringAsFixed(1)}%', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: sevColor)),
                ]),
                pw.SizedBox(height: 4),
                pw.Text('$match ${lp.t("matching")}', style: pw.TextStyle(fontSize: 9, color: _Pal.grey)),
                if ((d['reasoning_fr'] as String?)?.isNotEmpty == true)
                  pw.Padding(padding: const pw.EdgeInsets.only(top: 4),
                      child: pw.Text(d['reasoning_fr'], style: pw.TextStyle(fontSize: 9, color: _Pal.grey, fontStyle: pw.FontStyle.italic))),
              ]),
            );
          }),
          pw.SizedBox(height: 10),
        ],

        // Prescriptions MINSANTÉ
        if (prescs.isNotEmpty) ...[
          _sectionTitle(' ${lp.t("report_prescription")}'),
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            margin: const pw.EdgeInsets.only(bottom: 8),
            decoration: pw.BoxDecoration(color: _Pal.bgWarn, borderRadius: pw.BorderRadius.circular(6)),
            child: pw.Text(lp.t('prescription_note'), style: pw.TextStyle(fontSize: 9, color: PdfColor.fromHex('#856404'))),
          ),
          ...prescs.map((p) => pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 8),
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(color: _Pal.bgGreen, borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: _Pal.secondary)),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(' ${p['drug_name']}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _Pal.secondary)),
              pw.SizedBox(height: 6),
              _kv(lp.t('dosage'), p['dosage']?.toString() ?? ''),
              _kv(lp.t('duration'), p['duration']?.toString() ?? ''),
              _kv(lp.t('route'), p['route']?.toString() ?? ''),
              _kv('Groupe d\'âge', p['age_group']?.toString() ?? ''),
              if ((p['notes'] as String?)?.isNotEmpty == true) _kv('Note', p['notes']),
              if ((p['minsante_ref'] as String?)?.isNotEmpty == true)
                pw.Padding(padding: const pw.EdgeInsets.only(top: 4),
                    child: pw.Text(' Réf: ${p['minsante_ref']}', style: pw.TextStyle(fontSize: 8, color: _Pal.primary, fontStyle: pw.FontStyle.italic))),
              if ((p['contraindications'] as String?)?.isNotEmpty == true)
                pw.Container(margin: const pw.EdgeInsets.only(top: 6), padding: const pw.EdgeInsets.all(6),
                  decoration: pw.BoxDecoration(color: _Pal.bgDanger, borderRadius: pw.BorderRadius.circular(4)),
                  child: pw.Text(' ${lp.t("contraindications")}: ${p['contraindications']}', style: pw.TextStyle(fontSize: 8, color: _Pal.danger))),
            ]),
          )),
          pw.SizedBox(height: 10),
        ],

        // Recommandations
        if (recs.isNotEmpty) ...[
          _sectionTitle(' ${lp.t("recommendations")}'),
          ...recs.map((r) => _bullet(r, color: sevColor)),
          pw.SizedBox(height: 10),
        ],

        // Conseils
        if (advice.isNotEmpty) ...[
          _sectionTitle(' ${lp.t("preliminary_advice")}'),
          ...advice.map((a) => _bullet(a)),
          pw.SizedBox(height: 10),
        ],

        // Signes d'alarme
        if (warnings.isNotEmpty) ...[
          _sectionTitle(' ${lp.t("warning_signs")}'),
          ...warnings.map((w) => _bullet(w, color: _Pal.danger)),
          pw.SizedBox(height: 10),
        ],

        _footer(lp.t('generated_by'), dateStr),
      ],
    ));

    return doc;
  }

  // ── PDF du DOSSIER MÉDICAL COMPLET ─────────────────────────────────────
  static Future<pw.Document> _buildMedicalRecordPdf(Map<String, dynamic> data, LangProvider lp) async {
    final doc = pw.Document();

    final name    = data['patient_name'] as String? ?? '—';
    final email   = data['patient_email'] as String? ?? '—';
    final age     = data['patient_age'] as int?;
    final gender  = data['patient_gender'] as String?;
    final blood   = data['blood_group'];
    final height  = data['height_cm'];
    final weight  = data['weight_kg'];
    final bmi     = data['bmi'];
    final city    = data['city'];
    final region  = data['region'];
    final history = List<Map<String,dynamic>>.from(data['history'] ?? []);
    final meds    = List<Map<String,dynamic>>.from(data['medications'] ?? []);
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => [
        _header('${lp.t("report_patient")} — Dossier Médical Complet', dateStr),
        _disclaimerBox(lp.t('report_disclaimer'), lp.t('report_disclaimer_text')),

        _sectionTitle(' Identité du patient'),
        _kv('Nom', name), _kv('Email / Identifiant', email),
        _kv(lp.t('age'), age != null ? '$age ${lp.t("age_years")}' : '—'),
        _kv(lp.t('gender'), gender == 'M' ? 'Masculin' : gender == 'F' ? 'Féminin' : '—'),
        pw.SizedBox(height: 12),

        _sectionTitle(' Données médicales'),
        _kv(lp.t('blood_group'), blood?.toString() ?? '—'),
        _kv(lp.t('height'), height != null ? '$height cm' : '—'),
        _kv(lp.t('weight'), weight != null ? '$weight kg' : '—'),
        _kv(lp.t('bmi'), bmi?.toString() ?? '—'),
        pw.SizedBox(height: 12),

        _sectionTitle(' Localisation'),
        _kv('Ville', city?.toString() ?? '—'), _kv('Région', region?.toString() ?? '—'),
        pw.SizedBox(height: 12),

        _sectionTitle(' Antécédents médicaux (${history.length})'),
        if (history.isEmpty) pw.Text('Aucun antécédent renseigné', style: pw.TextStyle(fontSize: 10, color: _Pal.grey))
        else ...history.map((h) => _bullet('${h['type'] ?? ''}: ${h['description'] ?? ''}')),
        pw.SizedBox(height: 12),

        _sectionTitle(' Traitements en cours (${meds.length})'),
        if (meds.isEmpty) pw.Text('Aucun traitement en cours', style: pw.TextStyle(fontSize: 10, color: _Pal.grey))
        else ...meds.map((m) => _bullet('${m['name'] ?? ''} — ${m['dosage'] ?? ''}')),
        pw.SizedBox(height: 14),

        _footer(lp.t('generated_by'), dateStr),
      ],
    ));

    return doc;
  }

  static pw.Widget _kv(String label, String val) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Row(children: [
      pw.SizedBox(width: 110, child: pw.Text(label, style: pw.TextStyle(fontSize: 9, color: _Pal.grey))),
      pw.Expanded(child: pw.Text(val, style: pw.TextStyle(fontSize: 9, color: _Pal.dark, fontWeight: pw.FontWeight.bold))),
    ]),
  );
}

// ── Écran d'aperçu PDF — rendu natif avec zoom, partage, impression ───────
class _PdfPreviewScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final LangProvider lp;
  const _PdfPreviewScreen({required this.data, required this.lp});

  @override
  Widget build(BuildContext context) {
    final isRecord = data['is_medical_record'] == true;
    return Scaffold(
      appBar: AppBar(
        title: Text(isRecord ? 'Dossier médical' : lp.t('prescription_title')),
      ),
      body: PdfPreview(
        build: (format) async {
          final doc = isRecord
              ? await PdfService._buildMedicalRecordPdf(data, lp)
              : await PdfService._buildAnalysisReportPdf(data, lp);
          return doc.save();
        },
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canDebug: false,
      ),
    );
  }
}
