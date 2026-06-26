from pydantic_settings import BaseSettings
from typing import List

class Settings(BaseSettings):
    DATABASE_URL: str = "postgresql://medibot:medibot_pass@localhost:5432/medibot_db"
    SECRET_KEY: str = "medibot-secret-key-change-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    DEBUG: bool = True
    CONFIDENCE_THRESHOLD: float = 15.0
    MAX_DISEASES: int = 5

    class Config:
        env_file = ".env"

settings = Settings()
