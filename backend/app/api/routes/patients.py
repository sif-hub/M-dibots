from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from datetime import date, datetime
from app.core.database import get_db
from app.api.deps import get_current_user, get_current_patient
from app.models.models import Patient, MedicalHistory, Medication, User
from app.schemas.schemas import (PatientCreate, PatientOut, HistoryCreate,
                                  HistoryOut, MedicationCreate, MedicationOut, SuccessMsg)

router = APIRouter(prefix="/patients", tags=["Patients"])


# ── Profil ────────────────────────────────────────────────────────────────────

@router.post("/profile", response_model=SuccessMsg, status_code=201)
def create_profile(body: PatientCreate,
                   user: User = Depends(get_current_user),
                   db: Session = Depends(get_db)):
    if db.query(Patient).filter_by(user_id=user.id).first():
        raise HTTPException(409, "Profil déjà créé")

    today = date.today()
    age   = today.year - body.birth_date.year - (
        (today.month, today.day) < (body.birth_date.month, body.birth_date.day)
    )
    bmi = None
    if body.height_cm and body.weight_kg:
        bmi = round(body.weight_kg / ((body.height_cm / 100) ** 2), 1)

    p = Patient(
        user_id         = user.id,
        birth_date      = body.birth_date,
        age             = age,
        gender          = body.gender,
        height_cm       = body.height_cm,
        weight_kg       = body.weight_kg,
        bmi             = bmi,
        blood_group     = body.blood_group,
        city            = body.city,
        region          = body.region,
        language_pref   = body.language_pref,
        emergency_name  = body.emergency_name,
        emergency_phone = body.emergency_phone,
    )
    db.add(p)
    db.commit()
    db.refresh(p)
    return SuccessMsg(message="Profil créé", data={"patient_id": p.id, "age": p.age, "bmi": str(p.bmi)})


@router.get("/profile", response_model=PatientOut)
def get_profile(patient: Patient = Depends(get_current_patient)):
    return patient


@router.put("/profile", response_model=SuccessMsg)
def update_profile(body: PatientCreate,
                   patient: Patient = Depends(get_current_patient),
                   db: Session = Depends(get_db)):
    today = date.today()
    patient.birth_date  = body.birth_date
    patient.age         = today.year - body.birth_date.year - (
        (today.month, today.day) < (body.birth_date.month, body.birth_date.day)
    )
    patient.gender      = body.gender
    patient.height_cm   = body.height_cm
    patient.weight_kg   = body.weight_kg
    if body.height_cm and body.weight_kg:
        patient.bmi = round(body.weight_kg / ((body.height_cm / 100) ** 2), 1)
    patient.blood_group     = body.blood_group
    patient.city            = body.city
    patient.region          = body.region
    patient.language_pref   = body.language_pref
    patient.emergency_name  = body.emergency_name
    patient.emergency_phone = body.emergency_phone
    db.commit()
    return SuccessMsg(message="Profil mis à jour")


# ── Antécédents ───────────────────────────────────────────────────────────────

@router.get("/history", response_model=list[HistoryOut])
def list_history(patient: Patient = Depends(get_current_patient), db: Session = Depends(get_db)):
    return db.query(MedicalHistory).filter_by(patient_id=patient.id, is_active=True).all()


@router.post("/history", response_model=SuccessMsg, status_code=201)
def add_history(body: HistoryCreate,
                patient: Patient = Depends(get_current_patient),
                db: Session = Depends(get_db)):
    h = MedicalHistory(patient_id=patient.id, type=body.type,
                       description=body.description, since_date=body.since_date)
    db.add(h)
    db.commit()
    db.refresh(h)
    return SuccessMsg(message="Antécédent ajouté", data={"id": h.id})


@router.delete("/history/{hid}", response_model=SuccessMsg)
def delete_history(hid: int,
                   patient: Patient = Depends(get_current_patient),
                   db: Session = Depends(get_db)):
    h = db.query(MedicalHistory).filter_by(id=hid, patient_id=patient.id).first()
    if not h:
        raise HTTPException(404, "Antécédent introuvable")
    h.is_active = False
    db.commit()
    return SuccessMsg(message="Antécédent supprimé")


# ── Médicaments ───────────────────────────────────────────────────────────────

@router.get("/medications", response_model=list[MedicationOut])
def list_meds(patient: Patient = Depends(get_current_patient), db: Session = Depends(get_db)):
    return db.query(Medication).filter_by(patient_id=patient.id, is_active=True).all()


@router.post("/medications", response_model=SuccessMsg, status_code=201)
def add_med(body: MedicationCreate,
            patient: Patient = Depends(get_current_patient),
            db: Session = Depends(get_db)):
    m = Medication(patient_id=patient.id, name=body.name,
                   dosage=body.dosage, frequency=body.frequency)
    db.add(m)
    db.commit()
    db.refresh(m)
    return SuccessMsg(message="Médicament ajouté", data={"id": m.id})


@router.delete("/medications/{mid}", response_model=SuccessMsg)
def delete_med(mid: int,
               patient: Patient = Depends(get_current_patient),
               db: Session = Depends(get_db)):
    m = db.query(Medication).filter_by(id=mid, patient_id=patient.id).first()
    if not m:
        raise HTTPException(404, "Médicament introuvable")
    m.is_active = False
    db.commit()
    return SuccessMsg(message="Médicament supprimé")
