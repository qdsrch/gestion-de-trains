import psycopg2
import display

HOST = "localhost"
DB   = "gestion_trains"
USER = "postgres"
PWD  = "REDACTED"

def main():
    try:
        conn = psycopg2.connect(host=HOST, dbname=DB, user=USER, password=PWD, sslmode="require")
    except Exception as e:
        print("❌ Connexion échouée:", e)
        return
    try:
        while True:
            login = input("\nEntrez votre login (admin/ plannificateur/ agent_vente/ voyageur/ agent_gare, 0 pour quitter) : ").strip()
            if login == "0":
                break
            display.display(conn, login)
    finally:
        conn.close()
        print("✅ Connexion fermée.")

if __name__ == "__main__":
    main()
