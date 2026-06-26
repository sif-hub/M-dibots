from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from datetime import datetime
from app.core.database import get_db
from app.core.security import hash_password, verify_password, create_token
from app.models.models import User, Patient
from app.schemas.schemas import (
    RegisterRequest, LoginRequest, SimpleLoginRequest, DoctorAccessRequest,
    TokenResponse, SuccessMsg,
)
from app.api.deps import get_current_user

router = APIRouter(prefix="/auth", tags=["Authentification"])


@router.post("/register", response_model=SuccessMsg, status_code=201)
def register(body: RegisterRequest, db: Session = Depends(get_db)):
    if db.query(User).filter_by(email=body.email).first():
        raise HTTPException(409, "Cet email est déjà utilisé")
    if db.query(User).filter_by(username=body.username).first():
        raise HTTPException(409, "Ce nom d'utilisateur est déjà pris")

    user = User(
        email         = body.email,
        username      = body.username,
        password_hash = hash_password(body.password),
        first_name    = body.first_name,
        last_name     = body.last_name,
        phone         = body.phone,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return SuccessMsg(message="Compte créé avec succès", data={"user_id": user.id})


@router.post("/login", response_model=TokenResponse)
def login(body: LoginRequest, db: Session = Depends(get_db)):
    """Connexion classique email + mot de passe (conservée pour compatibilité admin)."""
    user = db.query(User).filter_by(email=body.email).first()
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Email ou mot de passe incorrect")
    if not user.is_active:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Compte désactivé")
    user.last_login = datetime.utcnow()
    db.commit()
    return create_token(user.id, user.email)


@router.post("/login-simple", response_model=TokenResponse)
def login_simple(body: SimpleLoginRequest, db: Session = Depends(get_db)):
    """
    Connexion simplifiée par identifiant unique (email ou nom d'utilisateur),
    SANS mot de passe. Pensée pour un accès patient rapide.
    Si l'identifiant n'existe pas encore, un compte minimal est créé automatiquement.
    """
    ident = body.identifier.strip().lower()

    user = (
        db.query(User)
        .filter((User.email == ident) | (User.username == ident))
        .first()
    )

    if not user:
        # Création automatique d'un compte patient minimal
        user = User(
            email         = ident if "@" in ident else f"{ident}@medibot.cm",
            username      = ident.replace("@", "_").replace(".", "_"),
            password_hash = hash_password(ident + "medibot-auto"),
            first_name    = "Patient",
            last_name     = ident,
            role          = "patient",
        )
        db.add(user)
        db.commit()
        db.refresh(user)

    if not user.is_active:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Compte désactivé")

    user.last_login = datetime.utcnow()
    db.commit()
    return create_token(user.id, user.email)


@router.post("/doctor-access", response_model=TokenResponse)
def doctor_access(body: DoctorAccessRequest, db: Session = Depends(get_db)):
    """
    Accès MÉDECIN en lecture au dossier d'un patient, à distance, SANS mot de passe.
    Le token retourné porte le rôle effectif 'doctor_view' côté frontend
    (le frontend décide de l'affichage en lecture seule).
    """
    ident = body.patient_identifier.strip().lower()
    patient_user = (
        db.query(User)
        .filter((User.email == ident) | (User.username == ident))
        .first()
    )
    if not patient_user:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Patient introuvable avec cet identifiant")

    # Le token est émis pour le compte du PATIENT (lecture des données patient),
    # mais le frontend doit afficher l'interface "vue médecin" (lecture seule)
    # grâce au flag is_doctor_view stocké côté client.
    return create_token(patient_user.id, patient_user.email)


@router.get("/me")
def me(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return {
        "id": user.id, "email": user.email, "username": user.username,
        "first_name": user.first_name, "last_name": user.last_name,
        "role": user.role, "created_at": user.created_at,
    }
