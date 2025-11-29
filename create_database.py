"""
Script para crear la base de datos de PaquExpress con datos de prueba
Ejecuta este archivo: python create_database.py
"""

from sqlalchemy import create_engine, Column, Integer, String, DECIMAL, TIMESTAMP, ForeignKey, Enum
from sqlalchemy.orm import sessionmaker, declarative_base
from passlib.context import CryptContext
from datetime import datetime

# Configuración
DATABASE_URL = "sqlite:///./paquexpress.db"
Base = declarative_base()
pwd = CryptContext(schemes=["argon2"], deprecated="auto")

# MODELOS (igual que en main.py)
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


def create_database():
    """Crea la base de datos y las tablas"""
    print("🔨 Creando base de datos...")
    engine = create_engine(DATABASE_URL)
    
    # Elimina tablas existentes y crea nuevas
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    
    print("✅ Tablas creadas correctamente")
    return engine


def insert_test_data(engine):
    """Inserta datos de prueba"""
    print("\n📦 Insertando datos de prueba...")
    
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    db = SessionLocal()
    
    try:
        # 1. Crear agentes de prueba
        agents = [
            Agent(
                email="samantha@gmail.com",
                password_hash=pwd.hash("1234"),
                name="Samantha García"
            ),
            Agent(
                email="juan@gmail.com",
                password_hash=pwd.hash("1234"),
                name="Juan Pérez"
            ),
            Agent(
                email="maria@gmail.com",
                password_hash=pwd.hash("1234"),
                name="María López"
            )
        ]
        
        db.add_all(agents)
        db.commit()
        print(f"✅ {len(agents)} agentes creados")
        
        # 2. Crear paquetes de prueba
        packages = [
            # Paquetes para Samantha (agente 1)
            Package(package_id="PKG001", destination="Calle Principal 123, Centro", assigned_agent=1, status="pending"),
            Package(package_id="PKG002", destination="Avenida Central 456, Zona Norte", assigned_agent=1, status="pending"),
            Package(package_id="PKG003", destination="Boulevard Norte 789, Residencial", assigned_agent=1, status="pending"),
            Package(package_id="PKG004", destination="Calle Reforma 321, Colonia Sur", assigned_agent=1, status="pending"),
            Package(package_id="PKG005", destination="Avenida Juárez 654, Centro Histórico", assigned_agent=1, status="pending"),
            
            # Paquetes para Juan (agente 2)
            Package(package_id="PKG006", destination="Calle Morelos 111, Industrial", assigned_agent=2, status="pending"),
            Package(package_id="PKG007", destination="Avenida Hidalgo 222, Comercial", assigned_agent=2, status="pending"),
            Package(package_id="PKG008", destination="Boulevard Revolución 333, Oficinas", assigned_agent=2, status="pending"),
            
            # Paquetes para María (agente 3)
            Package(package_id="PKG009", destination="Calle Libertad 444, Residencial", assigned_agent=3, status="pending"),
            Package(package_id="PKG010", destination="Avenida Independencia 555, Plaza", assigned_agent=3, status="pending"),
        ]
        
        db.add_all(packages)
        db.commit()
        print(f"✅ {len(packages)} paquetes creados")
        
        print("\n" + "="*60)
        print("🎉 BASE DE DATOS CREADA EXITOSAMENTE")
        print("="*60)
        print("\n📋 USUARIOS DE PRUEBA:")
        print("-" * 60)
        for agent in agents:
            agent_packages = [p for p in packages if p.assigned_agent == agent.id]
            print(f"\n👤 {agent.name}")
            print(f"   📧 Email: {agent.email}")
            print(f"   🔑 Contraseña: 1234")
            print(f"   📦 Paquetes asignados: {len(agent_packages)}")
        print("\n" + "="*60)
        print("✅ Puedes iniciar sesión con cualquiera de estos usuarios")
        print("="*60 + "\n")
        
    except Exception as e:
        print(f"❌ Error al insertar datos: {e}")
        db.rollback()
    finally:
        db.close()


if __name__ == "__main__":
    print("="*60)
    print("   CREADOR DE BASE DE DATOS - PAQUEXPRESS")
    print("="*60 + "\n")
    
    try:
        # Crear base de datos y tablas
        engine = create_database()
        
        # Insertar datos de prueba
        insert_test_data(engine)
        
        print("✅ Todo listo! Ahora puedes iniciar la API con:")
        print("   uvicorn main:app --reload --host 0.0.0.0 --port 8000\n")
        
    except Exception as e:
        print(f"\n❌ ERROR FATAL: {e}")
        print("Verifica que tengas instalado: pip install passlib bcrypt sqlalchemy")