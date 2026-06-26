from sqlalchemy import (Column, Integer, String, Boolean, DateTime,
                        Numeric, Date, Text, ForeignKey, JSON)
from sqlalchemy.orm import relationship
from datetime import datetime
from app.core.database import Base


class User(Base):
    __tablename__ = "users"
    id            = Column(Integer, primary_key=True)
    email         = Column(String(255), unique=True, nullable=False)
    username      = Column(String(100), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    first_name    = Column(String(100), nullable=False)
    last_name     = Column(String(100), nullable=False)
    phone         = Column(String(20))
    role          = Column(String(20), default="patient")
    is_active     = Column(Boolean, default=True)
    created_at    = Column(DateTime, default=datetime.utcnow)
    last_login    = Column(DateTime)
    patient       = relationship("Patient", back_populates="user", uselist=False, cascade="all,delete")


class Patient(Base):
    __tablename__ = "patients"
    id              = Column(Integer, primary_key=True)
    user_id         = Column(Integer, ForeignKey("users.id"), unique=True, nullable=False)
    birth_date      = Column(Date, nullable=False)
    age             = Column(Integer)
    gender          = Column(String(1), nullable=False)
    height_cm       = Column(Numeric(5, 1))
    weight_kg       = Column(Numeric(5, 1))
    bmi             = Column(Numeric(4, 1))
    blood_group     = Column(String(5))
    city            = Column(String(100))
    region          = Column(String(100))
    language_pref   = Column(String(20), default="fr")
    emergency_name  = Column(String(100))
    emergency_phone = Column(String(20))
    created_at      = Column(DateTime, default=datetime.utcnow)
    user            = relationship("User", back_populates="patient")
    medical_history = relationship("MedicalHistory", back_populates="patient", cascade="all,delete")
    medications     = relationship("Medication", back_populates="patient", cascade="all,delete")
    analyses        = relationship("Analysis", back_populates="patient", cascade="all,delete")


class MedicalHistory(Base):
    __tablename__ = "medical_history"
    id          = Column(Integer, primary_key=True)
    patient_id  = Column(Integer, ForeignKey("patients.id"), nullable=False)
    type        = Column(String(50), nullable=False)
    description = Column(Text, nullable=False)
    is_active   = Column(Boolean, default=True)
    since_date  = Column(Date)
    created_at  = Column(DateTime, default=datetime.utcnow)
    patient     = relationship("Patient", back_populates="medical_history")


class Medication(Base):
    __tablename__ = "medications"
    id         = Column(Integer, primary_key=True)
    patient_id = Column(Integer, ForeignKey("patients.id"), nullable=False)
    name       = Column(String(255), nullable=False)
    dosage     = Column(String(100))
    frequency  = Column(String(100))
    is_active  = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    patient    = relationship("Patient", back_populates="medications")


class Symptom(Base):
    __tablename__ = "symptoms"
    id          = Column(Integer, primary_key=True)
    code        = Column(String(50), unique=True, nullable=False)
    name_fr     = Column(String(255), nullable=False)
    name_en     = Column(String(255), nullable=False)
    name_fulf   = Column(String(255))
    name_ewondo = Column(String(255))
    name_bulu   = Column(String(255))
    name_bassa  = Column(String(255))
    name_hausa  = Column(String(255))
    category    = Column(String(50))
    is_urgent   = Column(Boolean, default=False)
    severity    = Column(String(20), default="mild")
    mappings    = relationship("SymptomDisease", back_populates="symptom")


class Disease(Base):
    __tablename__ = "diseases"
    id                  = Column(Integer, primary_key=True)
    code                = Column(String(50), unique=True, nullable=False)
    icd10               = Column(String(10))
    name_fr             = Column(String(255), nullable=False)
    name_en             = Column(String(255), nullable=False)
    name_fulf           = Column(String(255))
    description_fr      = Column(Text)
    cause_fr            = Column(Text)
    severity            = Column(String(20), default="moderate")
    transmission        = Column(String(50))
    prevalence_cameroon = Column(Numeric(5, 2))
    incubation_days     = Column(Integer)
    is_priority         = Column(Boolean, default=False)
    mappings            = relationship("SymptomDisease", back_populates="disease")
    risk_factors        = relationship("RiskFactor", back_populates="disease")
    treatments          = relationship("Treatment", back_populates="disease")
    warning_signs       = relationship("WarningSign", back_populates="disease")


class SymptomDisease(Base):
    __tablename__ = "symptom_disease"
    id             = Column(Integer, primary_key=True)
    symptom_id     = Column(Integer, ForeignKey("symptoms.id"), nullable=False)
    disease_id     = Column(Integer, ForeignKey("diseases.id"), nullable=False)
    weight         = Column(Numeric(3, 2), default=0.5)
    frequency_pct  = Column(Numeric(5, 2))
    is_key         = Column(Boolean, default=False)
    symptom        = relationship("Symptom", back_populates="mappings")
    disease        = relationship("Disease", back_populates="mappings")


class RiskFactor(Base):
    __tablename__ = "risk_factors"
    id             = Column(Integer, primary_key=True)
    disease_id     = Column(Integer, ForeignKey("diseases.id"), nullable=False)
    factor_type    = Column(String(50))
    description_fr = Column(Text)
    boost_pct      = Column(Numeric(5, 2))
    disease        = relationship("Disease", back_populates="risk_factors")


class Treatment(Base):
    __tablename__ = "treatments"
    id                = Column(Integer, primary_key=True)
    disease_id        = Column(Integer, ForeignKey("diseases.id"), nullable=False)
    drug_name         = Column(String(255), nullable=False)
    dosage_fr         = Column(Text)
    duration_days     = Column(Integer)
    route             = Column(String(50))
    contraindications = Column(Text)
    notes_fr          = Column(Text)
    disease           = relationship("Disease", back_populates="treatments")


class WarningSign(Base):
    __tablename__ = "warning_signs"
    id          = Column(Integer, primary_key=True)
    disease_id  = Column(Integer, ForeignKey("diseases.id"), nullable=False)
    sign_fr     = Column(Text, nullable=False)
    sign_en     = Column(Text)
    is_critical = Column(Boolean, default=False)
    disease     = relationship("Disease", back_populates="warning_signs")


class Analysis(Base):
    __tablename__ = "analyses"
    id             = Column(Integer, primary_key=True)
    patient_id     = Column(Integer, ForeignKey("patients.id"), nullable=False)
    symptoms_json  = Column(JSON, nullable=False)
    temperature    = Column(Numeric(4, 1))
    blood_pressure = Column(String(20))
    heart_rate     = Column(Integer)
    duration_days  = Column(Integer)
    notes          = Column(Text)
    language       = Column(String(20), default="fr")
    confidence     = Column(Numeric(3, 2))
    severity_level = Column(String(20))
    urgency_level  = Column(String(50))
    created_at     = Column(DateTime, default=datetime.utcnow)
    patient        = relationship("Patient", back_populates="analyses")
    results        = relationship("AnalysisResult", back_populates="analysis", cascade="all,delete")
    advice         = relationship("Advice", back_populates="analysis", cascade="all,delete")


class AnalysisResult(Base):
    __tablename__ = "analysis_results"
    id               = Column(Integer, primary_key=True)
    analysis_id      = Column(Integer, ForeignKey("analyses.id"), nullable=False)
    disease_id       = Column(Integer, ForeignKey("diseases.id"), nullable=False)
    probability_pct  = Column(Numeric(5, 2))
    confidence_score = Column(Numeric(3, 2))
    matching_count   = Column(Integer)
    rank             = Column(Integer)
    reasoning_fr     = Column(Text)
    analysis         = relationship("Analysis", back_populates="results")
    disease          = relationship("Disease")


class Advice(Base):
    __tablename__ = "advice"
    id          = Column(Integer, primary_key=True)
    analysis_id = Column(Integer, ForeignKey("analyses.id"), nullable=False)
    category    = Column(String(50))
    text_fr     = Column(Text, nullable=False)
    text_en     = Column(Text)
    priority    = Column(Integer, default=0)
    analysis    = relationship("Analysis", back_populates="advice")
