from pydantic import BaseModel, EmailStr, Field, field_validator
from typing import Optional, List
from datetime import date, datetime


# ── Auth ──────────────────────────────────────────────────────────────────────

class RegisterRequest(BaseModel):
    email:      EmailStr
    username:   str = Field(..., min_length=3, max_length=50)
    password:   str = Field(..., min_length=6)
    first_name: str = Field(..., min_length=2)
    last_name:  str = Field(..., min_length=2)
    phone:      Optional[str] = None

class LoginRequest(BaseModel):
    email:    str
    password: str

class SimpleLoginRequest(BaseModel):
    """Connexion simplifiée: un seul identifiant, sans mot de passe."""
    identifier: str  # email ou code patient (ex: CM-0042)

class DoctorAccessRequest(BaseModel):
    """Accès médecin en lecture seule au dossier d'un patient, sans mot de passe."""
    patient_identifier: str

class TokenResponse(BaseModel):
    access_token: str
    token_type:   str
    expires_in:   int


# ── Patient Profile ───────────────────────────────────────────────────────────

class PatientCreate(BaseModel):
    birth_date:      date
    gender:          str = Field(..., pattern="^[MF]$")
    height_cm:       Optional[float] = Field(None, ge=50, le=250)
    weight_kg:       Optional[float] = Field(None, ge=10, le=500)
    blood_group:     Optional[str]   = None
    city:            Optional[str]   = None
    region:          Optional[str]   = None
    language_pref:   str             = "fr"
    emergency_name:  Optional[str]   = None
    emergency_phone: Optional[str]   = None

class PatientOut(BaseModel):
    id:            int
    age:           Optional[int]
    gender:        str
    city:          Optional[str]
    region:        Optional[str]
    language_pref: str
    bmi:           Optional[float]
    blood_group:   Optional[str]
    created_at:    datetime
    class Config:
        from_attributes = True


# ── Antécédents ───────────────────────────────────────────────────────────────

class HistoryCreate(BaseModel):
    type:        str
    description: str = Field(..., min_length=5)
    since_date:  Optional[date] = None

class HistoryOut(BaseModel):
    id:          int
    type:        str
    description: str
    is_active:   bool
    since_date:  Optional[date]
    created_at:  datetime
    class Config:
        from_attributes = True


# ── Médicament ────────────────────────────────────────────────────────────────

class MedicationCreate(BaseModel):
    name:      str = Field(..., min_length=2)
    dosage:    Optional[str] = None
    frequency: Optional[str] = None

class MedicationOut(BaseModel):
    id:        int
    name:      str
    dosage:    Optional[str]
    frequency: Optional[str]
    is_active: bool
    class Config:
        from_attributes = True


# ── Analyse ───────────────────────────────────────────────────────────────────

class AnalysisRequest(BaseModel):
    symptoms:      List[str] = Field(..., min_length=1, max_length=20)
    temperature:   Optional[float] = Field(None, ge=35.0, le=42.0)
    blood_pressure:Optional[str]   = None
    heart_rate:    Optional[int]   = Field(None, ge=30, le=220)
    duration_days: Optional[int]   = Field(None, ge=1, le=365)
    notes:         Optional[str]   = None
    language:      str             = "fr"

class DiseaseResult(BaseModel):
    rank:            int
    disease_id:      int
    name_fr:         str
    name_en:         str
    probability_pct: float
    confidence:      float
    matching_count:  int
    reasoning_fr:    str
    severity:        str
    is_priority:     bool

class PrescriptionDetail(BaseModel):
    drug_name:         str
    dosage:            str
    duration:          str
    route:             str
    notes:             Optional[str] = None
    contraindications: Optional[str] = None
    age_group:         str

class AnalysisOut(BaseModel):
    analysis_id:          int
    created_at:           datetime
    probable_diseases:    List[DiseaseResult]
    severity_level:       str
    urgency_level:        str
    urgency_label:        str
    recommendations:      List[str]
    preliminary_advice:   List[str]
    warning_signs:        List[str]
    prescriptions_detail: List[PrescriptionDetail] = []
    patient_age:          Optional[int] = None
    confidence:           float
    symptoms_count:       int
    disclaimer:           str = " Cette analyse est uniquement informative et ne remplace pas l'avis d'un professionnel de santé."

class AnalysisHistoryOut(BaseModel):
    id:            int
    created_at:    datetime
    symptoms_json: list
    severity_level:Optional[str]
    urgency_level: Optional[str]
    top_disease:   Optional[str] = None
    top_pct:       Optional[float] = None
    class Config:
        from_attributes = True


# ── Symptômes & Maladies (publics) ────────────────────────────────────────────

class SymptomOut(BaseModel):
    id:        int
    code:      str
    name_fr:   str
    name_en:   str
    category:  Optional[str]
    is_urgent: bool
    severity:  str
    class Config:
        from_attributes = True

class DiseaseOut(BaseModel):
    id:          int
    code:        str
    name_fr:     str
    name_en:     str
    description_fr: Optional[str]
    severity:    str
    is_priority: bool
    prevalence_cameroon: Optional[float]
    class Config:
        from_attributes = True


# ── Réponses génériques ───────────────────────────────────────────────────────

class SuccessMsg(BaseModel):
    success: bool = True
    message: str
    data:    Optional[dict] = None

class ErrorMsg(BaseModel):
    success: bool = False
    message: str
