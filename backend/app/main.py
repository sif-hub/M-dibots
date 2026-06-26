from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api.routes import auth, patients, analysis, admin

app = FastAPI(
    title="MédiBot Cameroun API",
    description="Assistant médical intelligent multilingue pour le Cameroun",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
    allow_credentials=True,
)

app.include_router(auth.router,     prefix="/api/v1")
app.include_router(patients.router, prefix="/api/v1")
app.include_router(analysis.router, prefix="/api/v1")
app.include_router(admin.router,    prefix="/api/v1")


@app.get("/health")
def health():
    return {"status": "ok", "service": "MédiBot Cameroun API v1.0.0"}


@app.get("/")
def root():
    return {
        "name":        "MédiBot Cameroun",
        "version":     "1.0.0",
        "docs":        "/docs",
        "disclaimer":  "Cette application est uniquement informative et ne remplace pas un médecin.",
        "languages":   ["fr", "en", "fulf", "ewondo", "bulu", "bassa", "hausa"],
    }
