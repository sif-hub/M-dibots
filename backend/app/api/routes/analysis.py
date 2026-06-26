from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.api.deps import get_current_patient
from app.models.models import Patient, Analysis, AnalysisResult, Symptom
from app.schemas.schemas import AnalysisRequest, AnalysisOut, AnalysisHistoryOut, DiseaseResult, PrescriptionDetail
from app.services.ai_engine import MedicalAIEngine, save_analysis

router = APIRouter(prefix="/analysis", tags=["Analyse Médicale"])


@router.post("", response_model=AnalysisOut, status_code=201)
def run_analysis(body: AnalysisRequest,
                 patient: Patient = Depends(get_current_patient),
                 db: Session = Depends(get_db)):
    """Lance une analyse médicale IA à partir des symptômes déclarés."""
    try:
        engine = MedicalAIEngine(db)
        result = engine.analyze(
            patient_id    = patient.id,
            symptom_codes = body.symptoms,
            temperature   = body.temperature,
            duration_days = body.duration_days,
            language      = body.language,
        )
    except ValueError as e:
        raise HTTPException(400, str(e))

    analysis = save_analysis(db, patient.id, body.model_dump(), result)

    probable = []
    for r in result["ranked_diseases"]:
        d = r["disease"]
        probable.append(DiseaseResult(
            rank            = r["rank"],
            disease_id      = r["disease_id"],
            name_fr         = d.name_fr,
            name_en         = d.name_en,
            probability_pct = r["score"],
            confidence      = r["confidence"],
            matching_count  = r["matched"],
            reasoning_fr    = r["reasoning"],
            severity        = d.severity,
            is_priority     = d.is_priority,
        ))

    prescriptions = [PrescriptionDetail(**p) for p in result.get("prescriptions_detail", [])]

    return AnalysisOut(
        analysis_id          = analysis.id,
        created_at           = analysis.created_at,
        probable_diseases    = probable,
        severity_level       = result["severity_level"],
        urgency_level        = result["urgency_level"],
        urgency_label        = result["urgency_label"],
        recommendations      = result["recommendations"],
        preliminary_advice   = result["preliminary_advice"],
        warning_signs        = result["warning_signs"],
        prescriptions_detail = prescriptions,
        patient_age          = result.get("patient_age"),
        confidence           = result["confidence"],
        symptoms_count       = result["symptoms_matched"],
    )


@router.get("/history", response_model=list[AnalysisHistoryOut])
def get_history(skip: int = 0, limit: int = 20,
                patient: Patient = Depends(get_current_patient),
                db: Session = Depends(get_db)):
    analyses = (db.query(Analysis).filter_by(patient_id=patient.id)
                .order_by(Analysis.created_at.desc()).offset(skip).limit(limit).all())
    result = []
    for a in analyses:
        top = (db.query(AnalysisResult).filter_by(analysis_id=a.id)
               .order_by(AnalysisResult.rank).first())
        result.append(AnalysisHistoryOut(
            id             = a.id,
            created_at     = a.created_at,
            symptoms_json  = a.symptoms_json,
            severity_level = a.severity_level,
            urgency_level  = a.urgency_level,
            top_disease    = top.disease.name_fr if top and top.disease else None,
            top_pct        = float(top.probability_pct) if top and top.probability_pct else None,
        ))
    return result


@router.get("/{analysis_id}", response_model=AnalysisOut)
def get_analysis(analysis_id: int,
                 patient: Patient = Depends(get_current_patient),
                 db: Session = Depends(get_db)):
    a = db.query(Analysis).filter_by(id=analysis_id, patient_id=patient.id).first()
    if not a:
        raise HTTPException(404, "Analyse introuvable")

    results = db.query(AnalysisResult).filter_by(analysis_id=a.id).order_by(AnalysisResult.rank).all()
    probable = []
    for r in results:
        d = r.disease
        probable.append(DiseaseResult(
            rank=r.rank, disease_id=r.disease_id,
            name_fr=d.name_fr, name_en=d.name_en,
            probability_pct=float(r.probability_pct or 0),
            confidence=float(r.confidence_score or 0),
            matching_count=r.matching_count or 0,
            reasoning_fr=r.reasoning_fr or "",
            severity=d.severity, is_priority=d.is_priority,
        ))

    # Recalculer les prescriptions depuis le top résultat
    from app.services.ai_engine import get_prescriptions_for_patient
    prescriptions = []
    if results:
        top_code = results[0].disease.code if results[0].disease else ""
        age = patient.age
        raw = get_prescriptions_for_patient(top_code, age)
        prescriptions = [PrescriptionDetail(**p) for p in raw]

    return AnalysisOut(
        analysis_id=a.id, created_at=a.created_at,
        probable_diseases=probable,
        severity_level=a.severity_level or "low",
        urgency_level=a.urgency_level or "surveillance_simple",
        urgency_label="Voir résultats",
        recommendations=[], preliminary_advice=[], warning_signs=[],
        prescriptions_detail=prescriptions,
        patient_age=patient.age,
        confidence=float(a.confidence or 0),
        symptoms_count=len(a.symptoms_json),
    )


@router.get("/symptoms/list", response_model=list)
def list_symptoms(lang: str = "fr", db: Session = Depends(get_db)):
    syms = db.query(Symptom).order_by(Symptom.category, Symptom.name_fr).all()
    return [{"code": s.code, "name": s.name_fr if lang == "fr" else s.name_en,
             "category": s.category, "is_urgent": s.is_urgent} for s in syms]
