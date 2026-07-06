import os
import psycopg2
import display

HOST = os.environ.get("NF18_DB_HOST", "localhost")
DB   = os.environ.get("NF18_DB_NAME", "gestion_trains")
USER = os.environ.get("NF18_DB_USER", "postgres")
PWD  = os.environ.get("NF18_DB_PASSWORD", "")
SSL  = os.environ.get("NF18_DB_SSLMODE", "prefer")

def main():
    try:
        conn = psycopg2.connect(host=HOST, dbname=DB, user=USER, password=PWD, sslmode=SSL)
    except Exception as e:
        print("Connexion échouée:", e)
        return
    try:
        while True:
            login = input("\nEntrez votre login (admin/ planificateur/ agent_vente/ voyageur/ agent_gare, 0 pour quitter) : ").strip()
            if login == "0":
                break
            display.display(conn, login)
    finally:
        conn.close()
        print("Connexion fermée.")

if __name__ == "__main__":
    main()
