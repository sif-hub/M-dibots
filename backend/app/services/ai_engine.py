"""
MédiBot — Moteur IA Médical v2
Analyse probabiliste + Prescriptions adaptées à l'âge
"""
from typing import List, Dict, Optional
from sqlalchemy.orm import Session
from app.models.models import (
    Symptom, Disease, SymptomDisease, RiskFactor,
    Patient, MedicalHistory, Treatment, WarningSign,
    Analysis, AnalysisResult, Advice
)
from app.core.config import settings
import logging

logger = logging.getLogger(__name__)

SEVERITY_ORDER = {"low": 0, "moderate": 1, "high": 2, "critical": 3}

URGENCY_MAP = {
    "low":      ("surveillance_simple",      " Surveillance à domicile"),
    "moderate": ("consultation_recommandee", " Consultation recommandée"),
    "high":     ("consultation_rapide",      " Consultation rapide (< 24h)"),
    "critical": ("urgence_medicale",         " URGENCE MÉDICALE"),
}

GENERAL_ADVICE = [
    " Boire au moins 2 litres d'eau par jour",
    " Repos au lit, éviter les efforts physiques",
    " Surveiller la température toutes les 6 heures",
    " Noter l'évolution des symptômes pour informer le médecin",
    " Rester dans un endroit bien ventilé",
]

# ── Prescriptions détaillées par maladie et par âge ─────────────────────────
PRESCRIPTIONS_BY_AGE = {
    "malaria": [
        {
            "drug": "Artéméther-Luméfantrine (Coartem)",
            "adult": {
                "dosage": "4 comprimés à H0, H8, puis 4cp matin et soir pendant 2 jours",
                "duration": "3 jours",
                "route": "oral",
                "notes": "Prendre avec de la nourriture ou du lait. Première intention au Cameroun.",
            },
            "child_5_12": {
                "dosage": "Selon le poids: 5-14kg: 1cp, 15-24kg: 2cp, 25-34kg: 3cp — même schéma",
                "duration": "3 jours",
                "route": "oral",
                "notes": "Administrer avec du lait ou de la nourriture grasse.",
            },
            "child_under_5": {
                "dosage": "Artéméther injectable 1.6 mg/kg à H0, H12, H24 puis 24h/24h",
                "duration": "Selon évolution",
                "route": "intramusculaire",
                "notes": " Paludisme grave: urgence hospitalière. Enfants < 5 ans prioritaires.",
            },
            "contraindications": "Allergie aux artémisinines, premier trimestre grossesse (utiliser quinine)",
        },
        {
            "drug": "Paracétamol (fièvre)",
            "adult": {"dosage": "1g toutes les 6-8 heures", "duration": "Tant que fièvre > 38.5°C", "route": "oral"},
            "child_5_12": {"dosage": "15 mg/kg toutes les 6 heures", "duration": "Tant que fièvre", "route": "oral"},
            "child_under_5": {"dosage": "15 mg/kg toutes les 6 heures", "duration": "Tant que fièvre", "route": "oral"},
            "contraindications": "Insuffisance hépatique sévère",
        },
    ],
    "typhoid": [
        {
            "drug": "Azithromycine",
            "adult": {"dosage": "500 mg une fois par jour", "duration": "7 jours", "route": "oral", "notes": "Prendre à jeun de préférence."},
            "child_5_12": {"dosage": "20 mg/kg/jour (max 500 mg)", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "20 mg/kg/jour en 1 prise", "duration": "7 jours", "route": "oral"},
            "contraindications": "Allergie aux macrolides, allongement QT",
        },
        {
            "drug": "Ceftriaxone (formes sévères)",
            "adult": {"dosage": "2g IV une fois par jour", "duration": "14 jours", "route": "intraveneux", "notes": "Réservé aux formes graves."},
            "child_5_12": {"dosage": "50-75 mg/kg/jour IV", "duration": "14 jours", "route": "intraveneux"},
            "child_under_5": {"dosage": "50-75 mg/kg/jour IV", "duration": "14 jours", "route": "intraveneux"},
            "contraindications": "Allergie aux céphalosporines",
        },
    ],
    "cholera": [
        {
            "drug": "Réhydratation orale (SRO) — PRIORITÉ ABSOLUE",
            "adult": {"dosage": "3L dans les 4 premières heures, puis selon les pertes", "duration": "Jusqu'à arrêt diarrhée", "route": "oral", "notes": "Eau bouillie + sels de réhydratation orale. Préparer: 1L eau + 6 cuillères sucre + 1 cuillère sel."},
            "child_5_12": {"dosage": "75 ml/kg en 4 heures puis selon pertes", "duration": "Jusqu'à arrêt diarrhée", "route": "oral"},
            "child_under_5": {"dosage": "75 ml/kg en 4 heures — hospitalisation recommandée", "duration": "Selon évolution", "route": "oral", "notes": " Enfants < 5 ans: hospitalisation urgente."},
            "contraindications": "Aucune pour la réhydratation orale",
        },
        {
            "drug": "Doxycycline (antibiotique)",
            "adult": {"dosage": "300 mg dose unique", "duration": "1 jour", "route": "oral"},
            "child_5_12": {"dosage": "2-4 mg/kg dose unique (max 300 mg)", "duration": "1 jour", "route": "oral"},
            "child_under_5": {"dosage": "Érythromycine 12.5 mg/kg 4 fois/jour", "duration": "3 jours", "route": "oral", "notes": "Doxycycline contre-indiquée < 8 ans."},
            "contraindications": "Grossesse, enfants < 8 ans (utiliser érythromycine)",
        },
    ],
    "tuberculosis": [
        {
            "drug": "RHZE (Rifampicine + Isoniazide + Pyrazinamide + Éthambutol)",
            "adult": {"dosage": "Phase intensive 2 mois RHZE quotidien, puis 4 mois RH", "duration": "6 mois total", "route": "oral", "notes": "Traitement DOTS obligatoire. Ne JAMAIS interrompre. Surveillance hépatique mensuelle."},
            "child_5_12": {"dosage": "Doses pédiatriques selon poids: R 10-20mg/kg, H 10-15mg/kg, Z 30-40mg/kg, E 15-25mg/kg", "duration": "6 mois", "route": "oral"},
            "child_under_5": {"dosage": "Même schéma, doses ajustées au poids", "duration": "6 mois", "route": "oral", "notes": "Éthambutol évité chez enfants < 5 ans si possible."},
            "contraindications": "Insuffisance hépatique sévère, neuropathie pour l'isoniazide",
        },
    ],
    "pneumonia": [
        {
            "drug": "Amoxicilline-Acide clavulanique (Augmentin)",
            "adult": {"dosage": "1g/125mg toutes les 12 heures avec les repas", "duration": "7 jours", "route": "oral"},
            "child_5_12": {"dosage": "40 mg/kg/jour d'amoxicilline en 2 prises", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "40-45 mg/kg/jour en 2-3 prises", "duration": "7 jours", "route": "oral", "notes": "Forme sirop recommandée."},
            "contraindications": "Allergie pénicilline — utiliser Azithromycine",
        },
        {
            "drug": "Azithromycine (si allergie pénicilline)",
            "adult": {"dosage": "500 mg J1, puis 250 mg J2 à J5", "duration": "5 jours", "route": "oral"},
            "child_5_12": {"dosage": "10 mg/kg J1, puis 5 mg/kg J2-J5", "duration": "5 jours", "route": "oral"},
            "child_under_5": {"dosage": "10 mg/kg J1, puis 5 mg/kg J2-J5", "duration": "5 jours", "route": "oral"},
            "contraindications": "Allergie macrolides, allongement QT",
        },
    ],
    "uti": [
        {
            "drug": "Cotrimoxazole (Bactrim Forte)",
            "adult": {"dosage": "1 comprimé (160/800mg) 2 fois par jour", "duration": "7 jours", "route": "oral", "notes": "Vérifier la résistance locale. Boire beaucoup d'eau."},
            "child_5_12": {"dosage": "4 mg/kg de TMP + 20 mg/kg SMX deux fois par jour", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "Même dosage pédiatrique, forme sirop", "duration": "7 jours", "route": "oral"},
            "contraindications": "Allergie sulfamides, insuffisance rénale sévère, G6PD",
        },
        {
            "drug": "Nitrofurantoïne (alternative)",
            "adult": {"dosage": "100 mg à libération modifiée 2 fois par jour", "duration": "5 jours", "route": "oral"},
            "child_5_12": {"dosage": "5-7 mg/kg/jour en 4 prises", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "5-7 mg/kg/jour en 4 prises", "duration": "7 jours", "route": "oral"},
            "contraindications": "Insuffisance rénale, G6PD, grossesse > 36 sem.",
        },
    ],
    "gastroenteritis": [
        {
            "drug": "Réhydratation orale (SRO)",
            "adult": {"dosage": "500ml après chaque selle liquide, au moins 2-3L/jour", "duration": "Jusqu'à guérison", "route": "oral"},
            "child_5_12": {"dosage": "200-400 ml après chaque selle", "duration": "Jusqu'à guérison", "route": "oral"},
            "child_under_5": {"dosage": "10-20 ml/kg après chaque selle", "duration": "Jusqu'à guérison", "route": "oral", "notes": " Surveiller les signes de déshydratation."},
            "contraindications": "Aucune",
        },
        {
            "drug": "Métronidazole (si parasites suspectés)",
            "adult": {"dosage": "500 mg 3 fois par jour", "duration": "7 jours", "route": "oral"},
            "child_5_12": {"dosage": "10 mg/kg 3 fois par jour", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "10 mg/kg 3 fois par jour", "duration": "5-7 jours", "route": "oral"},
            "contraindications": "Premier trimestre grossesse",
        },
    ],
    "meningitis": [
        {
            "drug": "Ceftriaxone IV — URGENCE HOSPITALIÈRE",
            "adult": {"dosage": "2-4g IV en 1-2 injections/jour", "duration": "10-14 jours", "route": "intraveneux", "notes": " URGENCE MÉDICALE ABSOLUE. Hospitalisation immédiate. Ne pas attendre."},
            "child_5_12": {"dosage": "50-100 mg/kg/jour IV en 1-2 injections", "duration": "10-14 jours", "route": "intraveneux"},
            "child_under_5": {"dosage": "100 mg/kg/jour IV", "duration": "10-14 jours", "route": "intraveneux", "notes": " URGENCE PÉDIATRIQUE. Transporter immédiatement aux urgences."},
            "contraindications": "Allergie céphalosporines",
        },
        {
            "drug": "Dexaméthasone (réduction de l'inflammation)",
            "adult": {"dosage": "0.15 mg/kg IV toutes les 6h", "duration": "4 jours", "route": "intraveneux", "notes": "Administrer avant ou avec le premier antibiotique."},
            "child_5_12": {"dosage": "0.15 mg/kg IV toutes les 6h", "duration": "4 jours", "route": "intraveneux"},
            "child_under_5": {"dosage": "0.15 mg/kg IV toutes les 6h", "duration": "4 jours", "route": "intraveneux"},
            "contraindications": "Méningite tuberculeuse (dosage différent)",
        },
    ],
    "dengue": [
        {
            "drug": "Paracétamol (traitement symptomatique)",
            "adult": {"dosage": "1g toutes les 6 heures, max 4g/jour", "duration": "Jusqu'à défervescence", "route": "oral", "notes": " NE PAS utiliser d'aspirine ni ibuprofène (risque hémorragique)."},
            "child_5_12": {"dosage": "15 mg/kg toutes les 6 heures", "duration": "Jusqu'à défervescence", "route": "oral"},
            "child_under_5": {"dosage": "15 mg/kg toutes les 6 heures", "duration": "Jusqu'à défervescence", "route": "oral"},
            "contraindications": " ASPIRINE ET IBUPROFÈNE CONTRE-INDIQUÉS en dengue",
        },
        {
            "drug": "Réhydratation orale intensive",
            "adult": {"dosage": "2-3L/jour minimum", "duration": "Pendant toute la phase fébrile", "route": "oral"},
            "child_5_12": {"dosage": "Maintenir bonne hydratation orale", "duration": "Pendant toute la phase fébrile", "route": "oral"},
            "child_under_5": {"dosage": "Surveiller signes déshydratation", "duration": "Pendant toute la phase fébrile", "route": "oral"},
            "contraindications": "Aucune",
        },
    ],
    "hypertension": [
        {
            "drug": "Amlodipine (1ère intention)",
            "adult": {"dosage": "5 mg une fois par jour, augmenter à 10 mg si nécessaire", "duration": "Traitement continu", "route": "oral", "notes": "Contrôle tensionnel régulier. Réduction sel, alcool, tabac."},
            "child_under_5": {"dosage": "Non applicable", "duration": "", "route": ""},
            "child_5_12": {"dosage": "Non applicable habituellement", "duration": "", "route": ""},
            "contraindications": "Grossesse (utiliser méthyldopa), insuffisance cardiaque décompensée",
        },
    ],
    "diabetes": [
        {
            "drug": "Metformine 500mg",
            "adult": {"dosage": "500 mg 2-3 fois par jour avec les repas, augmentation progressive", "duration": "Traitement continu", "route": "oral", "notes": "Régime alimentaire strict + exercice. Contrôle glycémique régulier."},
            "child_5_12": {"dosage": "Selon prescription spécialisée", "duration": "Traitement continu", "route": "oral"},
            "child_under_5": {"dosage": "Non recommandé < 10 ans", "duration": "", "route": ""},
            "contraindications": "Insuffisance rénale (DFG < 30), insuffisance hépatique",
        },
    ],
    "ari": [
        {
            "drug": "Amoxicilline (si bactérien)",
            "adult": {"dosage": "500 mg 3 fois par jour", "duration": "7 jours", "route": "oral"},
            "child_5_12": {"dosage": "40 mg/kg/jour en 3 prises", "duration": "7 jours", "route": "oral"},
            "child_under_5": {"dosage": "40 mg/kg/jour en 3 prises, forme sirop", "duration": "7 jours", "route": "oral"},
            "contraindications": "Allergie pénicilline",
        },
        {
            "drug": "Paracétamol + décongestionnant",
            "adult": {"dosage": "1g/6h + lavage nasal sérum physiologique", "duration": "5 jours", "route": "oral"},
            "child_5_12": {"dosage": "15mg/kg/6h paracétamol + sérum physiologique nasal", "duration": "5 jours", "route": "oral"},
            "child_under_5": {"dosage": "15mg/kg/6h paracétamol + sérum physiologique nasal", "duration": "5 jours", "route": "oral"},
            "contraindications": "Aucune majeure pour le paracétamol",
        },
    ],
    "hepatitis_b": [
        {
            "drug": "Ténofovir (si réplication active)",
            "adult": {"dosage": "300 mg une fois par jour", "duration": "Traitement long terme", "route": "oral", "notes": "Surveillance virologique. Vaccination entourage. Éviter alcool."},
            "child_5_12": {"dosage": "Selon poids, avis spécialiste nécessaire", "duration": "Long terme", "route": "oral"},
            "child_under_5": {"dosage": "Avis pédiatrique spécialisé", "duration": "", "route": ""},
            "contraindications": "Insuffisance rénale sévère",
        },
    ],
}


def get_prescriptions_for_patient(disease_code: str, age: Optional[int]) -> List[dict]:
    """Retourner les prescriptions adaptées à l'âge du patient"""
    prescriptions = PRESCRIPTIONS_BY_AGE.get(disease_code, [])
    result = []
    for p in prescriptions:
        if age is None or age >= 18:
            dosage_info = p.get("adult", {})
            age_group = "Adulte (≥ 18 ans)"
        elif age >= 5:
            dosage_info = p.get("child_5_12", {})
            age_group = f"Enfant ({age} ans, 5-17 ans)"
        else:
            dosage_info = p.get("child_under_5", {})
            age_group = f"Enfant en bas âge ({age} ans, < 5 ans)"

        if dosage_info.get("dosage"):
            result.append({
                "drug_name":        p["drug"],
                "dosage":           dosage_info.get("dosage", ""),
                "duration":         dosage_info.get("duration", ""),
                "route":            dosage_info.get("route", "oral"),
                "notes":            dosage_info.get("notes", ""),
                "contraindications":p.get("contraindications", ""),
                "age_group":        age_group,
            })
    return result


class MedicalAIEngine:

    def __init__(self, db: Session):
        self.db = db

    def analyze(self, patient_id: int, symptom_codes: List[str],
                temperature: Optional[float] = None,
                duration_days: Optional[int] = None,
                language: str = "fr") -> dict:

        # 1. Charger patient
        patient = self.db.query(Patient).filter_by(id=patient_id).first()
        symptoms = self.db.query(Symptom).filter(Symptom.code.in_(symptom_codes)).all()
        if not symptoms:
            raise ValueError("Aucun symptôme reconnu.")

        found_codes = {s.code for s in symptoms}

        # 2. Scores bruts
        raw_scores = self._compute_raw_scores(symptoms)

        # 3. Facteurs de risque
        if patient:
            raw_scores = self._apply_patient_risk(raw_scores, patient, temperature)

        # 4. Corrections contextuelles
        raw_scores = self._apply_contextual_boost(raw_scores, temperature, duration_days, found_codes)

        # 5. Ranking
        ranked = self._rank_diseases(raw_scores, symptoms)
        if not ranked:
            raise ValueError("Aucune maladie correspondante. Consultez un médecin.")

        # 6. Gravité
        severity, urgency, urgency_label = self._evaluate_severity(ranked, temperature, found_codes)

        # 7. Prescriptions adaptées à l'âge
        age = patient.age if patient else None
        prescriptions_detail = []
        if ranked:
            top_code = ranked[0]["disease"].code
            prescriptions_detail = get_prescriptions_for_patient(top_code, age)

        # 8. Recommandations, conseils, signes
        recommendations = self._build_recommendations(ranked, severity)
        warning_signs   = self._get_warning_signs(ranked)

        confidence = ranked[0]["confidence"] if ranked else 0.0

        return {
            "ranked_diseases":      ranked,
            "severity_level":       severity,
            "urgency_level":        urgency,
            "urgency_label":        urgency_label,
            "recommendations":      recommendations,
            "preliminary_advice":   GENERAL_ADVICE,
            "warning_signs":        warning_signs,
            "prescriptions_detail": prescriptions_detail,
            "confidence":           confidence,
            "symptoms_matched":     len(symptoms),
            "patient_age":          age,
        }

    def _compute_raw_scores(self, symptoms):
        scores = {}
        mappings = self.db.query(SymptomDisease).filter(
            SymptomDisease.symptom_id.in_([s.id for s in symptoms])).all()
        for m in mappings:
            did = m.disease_id
            if did not in scores:
                disease = self.db.query(Disease).get(did)
                scores[did] = {"disease": disease, "score": 0.0, "matched": 0, "key_hit": 0}
            w  = float(m.weight or 0.5)
            fq = float(m.frequency_pct or 50) / 100.0
            scores[did]["score"]  += w * fq * 100
            scores[did]["matched"] += 1
            if m.is_key:
                scores[did]["key_hit"] += 1
        for did in scores:
            if scores[did]["key_hit"] > 0:
                scores[did]["score"] *= (1 + 0.05 * scores[did]["key_hit"])
        return scores

    def _apply_patient_risk(self, scores, patient, temperature):
        history_types = {h.type for h in self.db.query(MedicalHistory).filter_by(patient_id=patient.id, is_active=True).all()}
        risk_factors  = self.db.query(RiskFactor).filter(RiskFactor.disease_id.in_(list(scores.keys()))).all()
        for rf in risk_factors:
            did   = rf.disease_id
            boost = float(rf.boost_pct or 0) / 100.0
            ft    = rf.factor_type
            apply = (
                (ft == "age_child"   and patient.age and patient.age < 5)  or
                (ft == "age_elderly" and patient.age and patient.age > 65) or
                (ft == "pregnancy"   and "pregnancy"   in history_types)   or
                (ft == "hiv"         and "hiv"         in history_types)   or
                (ft == "diabetes"    and "diabetes"    in history_types)   or
                (ft == "sickle_cell" and "sickle_cell" in history_types)
            )
            if apply and did in scores:
                scores[did]["score"] *= (1 + boost)
        return scores

    def _apply_contextual_boost(self, scores, temperature, duration_days, found_codes):
        fever_diseases  = {"malaria","typhoid","dengue","meningitis","pneumonia","covid19"}
        chronic_diseases= {"tuberculosis"}
        for did, data in scores.items():
            code = data["disease"].code
            if temperature and temperature > 38.5 and code in fever_diseases:
                data["score"] *= 1.08 if temperature > 39 else 1.05
            if duration_days and duration_days > 14 and code in chronic_diseases:
                data["score"] *= 1.15
            if ("seizures" in found_codes or "confusion" in found_codes) and code == "meningitis":
                data["score"] *= 1.20
        return scores

    def _rank_diseases(self, scores, symptoms):
        n_sym = len(symptoms)
        results = []
        for did, data in scores.items():
            d     = data["disease"]
            score = min(data["score"], 99.9)
            if score < settings.CONFIDENCE_THRESHOLD:
                continue
            total  = self.db.query(SymptomDisease).filter_by(disease_id=did).count()
            coverage   = data["matched"] / max(total, 1)
            confidence = round(min((score / 100) * coverage * 2, 0.99), 2)
            reasoning  = f"{data['matched']} symptôme(s) sur {n_sym} correspondent à {d.name_fr}."
            if d.prevalence_cameroon:
                reasoning += f" Prévalence au Cameroun: {d.prevalence_cameroon}%."
            results.append({"disease_id": did, "disease": d, "score": round(score,1),
                            "matched": data["matched"], "confidence": confidence, "reasoning": reasoning})
        results.sort(key=lambda x: x["score"], reverse=True)
        for i, r in enumerate(results[:settings.MAX_DISEASES], 1):
            r["rank"] = i
        return results[:settings.MAX_DISEASES]

    def _evaluate_severity(self, ranked, temperature, found_codes):
        top_sev = ranked[0]["disease"].severity if ranked else "low"
        sev_idx = SEVERITY_ORDER.get(top_sev, 0)
        if temperature and temperature > 40.0:
            sev_idx = max(sev_idx, SEVERITY_ORDER["high"])
        critical_syms = {"seizures","confusion","neck_stiff","breathless","chest_pain","bleeding"}
        if found_codes & critical_syms:
            sev_idx = max(sev_idx, SEVERITY_ORDER["high"])
        top2_codes = {r["disease"].code for r in ranked[:2]}
        if {"meningitis","cholera"} & top2_codes:
            sev_idx = SEVERITY_ORDER["critical"]
        sev_label = [k for k,v in SEVERITY_ORDER.items() if v == sev_idx][0]
        urgency, urgency_label = URGENCY_MAP[sev_label]
        return sev_label, urgency, urgency_label

    def _build_recommendations(self, ranked, severity):
        recs = []
        top  = ranked[0]["disease"] if ranked else None
        if severity == "critical":
            recs.append(" Allez IMMÉDIATEMENT aux urgences ou appelez le 15.")
        elif severity == "high":
            recs.append(f" Consultez un médecin dans les 24h pour {top.name_fr if top else 'cette condition'}.")
        elif severity == "moderate":
            recs.append(f" Prenez rendez-vous avec un médecin pour {top.name_fr if top else 'cette condition'}.")
        else:
            recs.append(" Surveillance à domicile. Consultez si aggravation.")
        if top:
            if top.code == "malaria":
                recs.append(" Utilisez une moustiquaire imprégnée et portez des vêtements couvrants.")
            elif top.code in ("cholera","typhoid"):
                recs.append(" Buvez uniquement de l'eau bouillie. Lavez-vous les mains fréquemment.")
            elif top.code == "tuberculosis":
                recs.append(" Portez un masque. Aérez les espaces fréquentés.")
        return recs

    def _get_warning_signs(self, ranked):
        signs   = []
        top_ids = [r["disease_id"] for r in ranked[:3]]
        rows    = self.db.query(WarningSign).filter(
            WarningSign.disease_id.in_(top_ids)).order_by(WarningSign.is_critical.desc()).limit(6).all()
        for s in rows:
            signs.append(f"{'' if s.is_critical else ''} {s.sign_fr}")
        return signs


def save_analysis(db: Session, patient_id: int, request_data: dict, ai_result: dict) -> Analysis:
    analysis = Analysis(
        patient_id     = patient_id,
        symptoms_json  = request_data["symptoms"],
        temperature    = request_data.get("temperature"),
        blood_pressure = request_data.get("blood_pressure"),
        heart_rate     = request_data.get("heart_rate"),
        duration_days  = request_data.get("duration_days"),
        notes          = request_data.get("notes"),
        language       = request_data.get("language","fr"),
        confidence     = ai_result["confidence"],
        severity_level = ai_result["severity_level"],
        urgency_level  = ai_result["urgency_level"],
    )
    db.add(analysis)
    db.flush()
    for r in ai_result["ranked_diseases"]:
        db.add(AnalysisResult(
            analysis_id      = analysis.id,
            disease_id       = r["disease_id"],
            probability_pct  = r["score"],
            confidence_score = r["confidence"],
            matching_count   = r["matched"],
            rank             = r["rank"],
            reasoning_fr     = r["reasoning"],
        ))
    for i, txt in enumerate(ai_result["preliminary_advice"]):
        db.add(Advice(analysis_id=analysis.id, category="general", text_fr=txt, priority=i))
    db.commit()
    db.refresh(analysis)
    return analysis
