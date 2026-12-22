import os
from contextlib import closing
from getpass import getpass
from pathlib import Path
import psycopg2
from psycopg2.extensions import make_dsn

if __name__ == "__main__":
    if not os.environ.get("DATABASE_URL"):
        os.environ["DATABASE_URL"] = make_dsn(
            host="127.0.0.1",
            port=input("Puerto PostgreSQL [5432] ") or "5432",
            dbname=input("Base creada [salud_vital] ") or "salud_vital",
            user=input("Usuario de PostgreSQL [postgres] ") or "postgres",
            password=getpass("Contraseña de PostgreSQL (oculta) "),
        )

    archivo = Path(__file__).with_name("Salud_Vital_BB_DD.sql")
    esperadas = {
        "paciente", "telefono_paciente", "aseguradora", "afiliado", "particular",
        "convenio", "beneficio_convenio", "paciente_convenio", "especialidad",
        "medico", "horario", "tipo_consulta", "consulta", "servicio_adicional",
        "cargo_adicional", "factura", "pago", "cubre", "usuario",
    }
    try:
        with closing(psycopg2.connect(os.environ["DATABASE_URL"])) as db:
            if db.server_version < 150000:
                raise SystemExit("Se requiere PostgreSQL 15 o superior.")

            db.autocommit = True
            with db.cursor() as c:
                c.execute("SELECT tablename FROM pg_tables WHERE schemaname = 'public'")
                tablas = {fila[0] for fila in c.fetchall()}
                if not tablas:
                    c.execute("SET search_path TO public")
                    c.execute(archivo.read_text(encoding="utf-8"))
                    print("Tablas y datos de práctica cargados.")
                elif not esperadas.issubset(tablas):
                    raise SystemExit("Base incompleta o ajena al proyecto. Seleccione la base de Salud Vital o una vacía.")
                c.execute("SELECT EXISTS (SELECT 1 FROM public.usuario WHERE activo)")
                if not c.fetchone()[0]:
                    raise SystemExit("No hay usuarios activos. Revise la carga inicial en pgAdmin.")
    except FileNotFoundError:
        raise SystemExit("Falta Salud_Vital_BB_DD.sql junto a iniciar.py.") from None
    except psycopg2.OperationalError:
        raise SystemExit("No se pudo conectar. Revise el servidor, puerto, base, usuario y contraseña.") from None
    except psycopg2.Error as error:
        raise SystemExit("Error de PostgreSQL: " + str(error)) from None

    from app import app

    print("Abra http://127.0.0.1:5000 en el navegador.")
    app.run(host="127.0.0.1", port=5000)
