from fastapi import FastAPI, UploadFile, File, Form, Depends, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import create_engine, Column, Integer, String, DECIMAL, TIMESTAMP, ForeignKey, Enum
from sqlalchemy.orm import sessionmaker, declarative_base, Session
from pydantic import BaseModel
from passlib.context import CryptContext
from datetime import datetime, timedelta
import jwt
import os
import shutil

DATABASE_URL = "sqlite:///./paquexpress.db"
SECRET = "SUPER_SECRET_KEY"

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()
pwd = CryptContext(schemes=["argon2"], deprecated="auto")

app = FastAPI()

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# MODELOS SQL
class Agent(Base):
    __tablename__ = "agents"
    id = Column(Integer, primary_key=True)
    email = Column(String(255), unique=True)
    password_hash = Column(String(255))
    name = Column(String(255))

class Package(Base):
    __tablename__ = "packages"
    id = Column(Integer, primary_key=True)
    package_id = Column(String(50))
    destination = Column(String(255))
    assigned_agent = Column(Integer, ForeignKey("agents.id"))
    status = Column(Enum("pending", "delivered"))

class Delivery(Base):
    __tablename__ = "deliveries"
    id = Column(Integer, primary_key=True)
    package_id = Column(Integer, ForeignKey("packages.id"))
    agent_id = Column(Integer, ForeignKey("agents.id"))
    delivered_at = Column(TIMESTAMP)
    photo_path = Column(String(255))
    latitude = Column(DECIMAL(10, 7))
    longitude = Column(DECIMAL(10, 7))


Base.metadata.create_all(bind=engine)

# LOGIN
class LoginRequest(BaseModel):
    email: str
    password: str

@app.post("/login")
def login(data: LoginRequest):
    db = SessionLocal()
    try:
        user = db.query(Agent).filter(Agent.email == data.email).first()

        if not user or not pwd.verify(data.password, user.password_hash):
            raise HTTPException(401, "Credenciales inválidas")

        token = jwt.encode(
            {"sub": user.id, "exp": datetime.utcnow() + timedelta(hours=6)},
            SECRET,
            algorithm="HS256"
        )
        return {"token": token, "name": user.name, "id": user.id}
    finally:
        db.close()


# LISTA DE PAQUETES
@app.get("/packages/{agent_id}")
def get_packages(agent_id: int):
    db = SessionLocal()
    try:
        rows = db.query(Package).filter(Package.assigned_agent == agent_id).all()
        return rows
    finally:
        db.close()


# ENTREGA (FOTO + GPS) - CORREGIDO
@app.post("/deliver/{package_id}")
async def deliver(
    package_id: int,
    latitude: float = Form(...),  # ✅ Ahora usa Form()
    longitude: float = Form(...),  # ✅ Ahora usa Form()
    photo: UploadFile = File(...)
):
    db = SessionLocal()
    try:
        # Verifica que el paquete existe
        pkg = db.query(Package).filter(Package.id == package_id).first()
        if not pkg:
            raise HTTPException(404, "Paquete no encontrado")

        # Guarda la foto
        save_path = f"photos/{photo.filename}"
        os.makedirs("photos", exist_ok=True)
        with open(save_path, "wb") as f:
            shutil.copyfileobj(photo.file, f)

        # Crea el registro de entrega
        delivery = Delivery(
            package_id=package_id,
            agent_id=pkg.assigned_agent,  # ✅ Usa el agente asignado del paquete
            delivered_at=datetime.utcnow(),
            photo_path=save_path,
            latitude=latitude,
            longitude=longitude
        )

        # Actualiza el estado del paquete
        pkg.status = "delivered"

        db.add(delivery)
        db.commit()

        return {"message": "Entrega registrada exitosamente", "delivery_id": delivery.id}
    except Exception as e:
        db.rollback()
        raise HTTPException(500, f"Error al registrar entrega: {str(e)}")
    finally:
        db.close()


# ENDPOINT PARA CREAR USUARIOS DE PRUEBA
@app.post("/create_test_user")
def create_test_user():
    db = SessionLocal()
    try:
        # Verifica si ya existe
        existing = db.query(Agent).filter(Agent.email == "samantha@gmail.com").first()
        if existing:
            return {"message": "Usuario ya existe"}
        
        # Crea usuario de prueba
        hashed = pwd.hash("1234")
        agent = Agent(
            email="samantha@gmail.com",
            password_hash=hashed,
            name="Samantha"
        )
        db.add(agent)
        db.commit()
        
        # Crea paquetes de prueba
        packages = [
            Package(package_id="PKG001", destination="Calle Principal 123", assigned_agent=agent.id, status="pending"),
            Package(package_id="PKG002", destination="Avenida Central 456", assigned_agent=agent.id, status="pending"),
            Package(package_id="PKG003", destination="Boulevard Norte 789", assigned_agent=agent.id, status="pending"),
        ]
        db.add_all(packages)
        db.commit()
        
        return {"message": "Usuario y paquetes de prueba creados", "email": "samantha@gmail.com", "password": "1234"}
    finally:
        db.close()


# Endpoint raíz para verificar que la API funciona
@app.get("/")
def root():
    return {"status": "PaquExpress API funcionando", "version": "1.0"}