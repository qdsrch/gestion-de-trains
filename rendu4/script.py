import psycopg2
import display

HOST = "localhost"
DB   = "postgres"
USER = "postgres"
PWD  = "REDACTED"

def main():
    try:
        conn = psycopg2.connect(host=HOST,port = 6543, dbname=DB, user=USER, password=PWD, sslmode="require")
    except Exception as e:
        print("❌ Connexion échouée:", e)
        return
    try:
        while True:
            login = input("\nEntrez votre login (admin/voyageur, 0 pour quitter) : ").strip()
            if login == "0":
                break
            display.display(conn, login)
    finally:
        conn.close()
        print("✅ Connexion fermée.")

if __name__ == "__main__":
    main()