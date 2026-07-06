# display_nosql.py - Affichage des requêtes NoSQL en tableaux
import os
import psycopg2
from psycopg2.extras import RealDictCursor
import json

# Configuration connexion
HOST = os.environ.get("NF18_DB_HOST", "localhost")
DB   = os.environ.get("NF18_DB_NAME", "gestion_trains")
USER = os.environ.get("NF18_DB_USER", "postgres")
PWD  = os.environ.get("NF18_DB_PASSWORD", "")
SSL  = os.environ.get("NF18_DB_SSLMODE", "prefer")

def _query(conn, sql, params=None):
    """Exécute une requête et retourne les résultats."""
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        cur.execute(sql, params or [])
        try:
            rows = cur.fetchall()
        except psycopg2.ProgrammingError:
            rows = []
        return rows

def _print_table(rows, title=None):
    """Affiche les résultats sous forme de tableau formaté."""
    if title:
        print(f"\n{'='*60}")
        print(f"  {title}")
        print(f"{'='*60}")
    
    if not rows:
        print("(aucun résultat)")
        return
    
    headers = list(rows[0].keys())
    
    # Calcul des largeurs (max 50 caractères par colonne pour lisibilité)
    widths = []
    for h in headers:
        max_width = max(len(str(h)), max(len(str(r[h])[:50]) for r in rows))
        widths.append(min(max_width, 50))
    
    # Ligne d'entête
    print(" | ".join(h.ljust(w) for h, w in zip(headers, widths)))
    print("-+-".join("-" * w for w in widths))
    
    # Lignes de données
    for r in rows:
        print(" | ".join(str(r[h])[:50].ljust(w) for h, w in zip(headers, widths)))

def _print_json(data, title=None):
    """Affiche du JSON de manière formatée et lisible."""
    if title:
        print(f"\n{'='*60}")
        print(f"  {title}")
        print(f"{'='*60}")
    
    if isinstance(data, str):
        data = json.loads(data)
    
    print(json.dumps(data, indent=2, ensure_ascii=False))

# ============================================================
# REQUÊTES NoSQL (lignes 299-325 du fichier SQL)
# ============================================================

def query_1_reservation_complete(conn, reference="RES-001"):
    """1. Lire une réservation complète (Plus de JOINs !)"""
    sql = "SELECT data FROM Reservation_Collection WHERE reference = %s;"
    rows = _query(conn, sql, (reference,))
    
    print(f"\n{'='*60}")
    print(f"  REQUÊTE 1: Réservation complète ({reference})")
    print(f"{'='*60}")
    
    if rows:
        _print_json(rows[0]['data'])
    else:
        print("(aucune réservation trouvée)")

def query_2_recherche_voyageur(conn, nom="Dupont"):
    """2. Rechercher par nom de voyageur"""
    sql = """
    SELECT 
        reference, 
        data->'voyageur'->>'nom' as nom, 
        data->'voyageur'->>'prenom' as prenom
    FROM Reservation_Collection
    WHERE data->'voyageur'->>'nom' = %s;
    """
    rows = _query(conn, sql, (nom,))
    _print_table(rows, f"REQUÊTE 2: Recherche voyageur '{nom}'")

def query_3_nb_billets(conn):
    """3. Compter le nombre de billets par réservation"""
    sql = """
    SELECT 
        reference,
        jsonb_array_length(data->'billets') as nb_billets
    FROM Reservation_Collection;
    """
    rows = _query(conn, sql)
    _print_table(rows, "REQUÊTE 3: Nombre de billets par réservation")

def query_4_trajets_tgv(conn):
    """4. Trouver toutes les réservations contenant un trajet en TGV"""
    sql = """
    SELECT reference 
    FROM Reservation_Collection
    WHERE data @? '$.billets[*].parcours[*].train ? (@.type == "TGV")';
    """
    rows = _query(conn, sql)
    _print_table(rows, "REQUÊTE 4: Réservations avec trajet TGV")

def query_5_liste_gares(conn):
    """5. Liste des gares (Partie Relationnelle classique)"""
    sql = "SELECT nom, ville FROM Gare;"
    rows = _query(conn, sql)
    _print_table(rows, "REQUÊTE 5: Liste des gares")

# ============================================================
# REQUÊTE BONUS: Vue détaillée de toutes les réservations
# ============================================================

def query_all_reservations_details(conn):
    """Affiche toutes les réservations avec détails extraits du JSON."""
    sql = """
    SELECT 
        reference,
        data->>'date_reservation' as date_reservation,
        data->>'moyen_paiement' as paiement,
        data->'voyageur'->>'nom' as nom,
        data->'voyageur'->>'prenom' as prenom,
        data->'voyageur'->>'statut' as statut,
        jsonb_array_length(data->'billets') as nb_billets
    FROM Reservation_Collection
    ORDER BY data->>'date_reservation';
    """
    rows = _query(conn, sql)
    _print_table(rows, "VUE DÉTAILLÉE: Toutes les réservations")

def main():
    """Menu principal pour afficher les requêtes NoSQL."""
    try:
        conn = psycopg2.connect(host=HOST, dbname=DB, user=USER, password=PWD, sslmode=SSL)
        print("✅ Connexion réussie à la base de données!")
    except Exception as e:
        print("❌ Connexion échouée:", e)
        return
    
    try:
        while True:
            print("\n" + "="*60)
            print("  MENU - REQUÊTES NoSQL (rendu_6)")
            print("="*60)
            print("1) Requête 1: Lire une réservation complète (JSON)")
            print("2) Requête 2: Rechercher par nom de voyageur")
            print("3) Requête 3: Nombre de billets par réservation")
            print("4) Requête 4: Réservations avec trajet TGV")
            print("5) Requête 5: Liste des gares")
            print("6) BONUS: Vue détaillée de toutes les réservations")
            print("7) Exécuter TOUTES les requêtes")
            print("0) Quitter")
            
            choix = input("\nVotre choix > ").strip()
            
            if choix == "1":
                ref = input("Référence de la réservation (défaut: RES-001) > ").strip() or "RES-001"
                query_1_reservation_complete(conn, ref)
            elif choix == "2":
                nom = input("Nom du voyageur (défaut: Dupont) > ").strip() or "Dupont"
                query_2_recherche_voyageur(conn, nom)
            elif choix == "3":
                query_3_nb_billets(conn)
            elif choix == "4":
                query_4_trajets_tgv(conn)
            elif choix == "5":
                query_5_liste_gares(conn)
            elif choix == "6":
                query_all_reservations_details(conn)
            elif choix == "7":
                query_1_reservation_complete(conn)
                query_2_recherche_voyageur(conn)
                query_3_nb_billets(conn)
                query_4_trajets_tgv(conn)
                query_5_liste_gares(conn)
                query_all_reservations_details(conn)
            elif choix == "0":
                break
            else:
                print("❌ Choix invalide")
                
    finally:
        conn.close()
        print("\n👋 Connexion fermée.")

if __name__ == "__main__":
    main()
