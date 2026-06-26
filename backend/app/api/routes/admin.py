from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.database import get_db
from app.api.deps import get_admin_user
from app.models.models import User, Patient, Analysis, Disease, Symptom

router = APIRouter(prefix="/admin", tags=["Administration"])


@router.get("/stats")
def stats(db: Session = Depends(get_db), _=Depends(get_admin_user)):
    return {
        "users":    db.query(User).count(),
        "patients": db.query(Patient).count(),
        "analyses": db.query(Analysis).count(),
        "diseases": db.query(Disease).count(),
        "symptoms": db.query(Symptom).count(),
    }


@router.get("/users")
def list_users(skip: int = 0, limit: int = 50,
               db: Session = Depends(get_db), _=Depends(get_admin_user)):
    users = db.query(User).offset(skip).limit(limit).all()
    return [{"id": u.id, "email": u.email, "role": u.role,
             "is_active": u.is_active, "created_at": u.created_at} for u in users]


@router.post("/users/{uid}/toggle")
def toggle_user(uid: int, db: Session = Depends(get_db), _=Depends(get_admin_user)):
    u = db.query(User).get(uid)
    if not u:
        from fastapi import HTTPException
        raise HTTPException(404, "Utilisateur introuvable")
    u.is_active = not u.is_active
    db.commit()
    return {"id": u.id, "is_active": u.is_active}


@router.get("/diseases")
def list_diseases(db: Session = Depends(get_db), _=Depends(get_admin_user)):
    return [{"id": d.id, "code": d.code, "name_fr": d.name_fr,
             "severity": d.severity, "is_priority": d.is_priority} for d in db.query(Disease).all()]
