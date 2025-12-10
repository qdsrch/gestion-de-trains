# display.py
import psycopg2
from psycopg2.extras import RealDictCursor

# ---------- Helpers ----------
def _query(conn, sql, params=None):
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        cur.execute(sql, params or [])
        try:
            rows = cur.fetchall()
        except psycopg2.ProgrammingError:
            rows = []
        return rows

def _print_rows(rows):
    if not rows:
        print("(aucun résultat)")
        return
    # entêtes
    headers = list(rows[0].keys())
    widths = [max(len(str(h)), max(len(str(r[h])) for r in rows)) for h in headers]
    # ligne d'entête
    print(" | ".join(h.ljust(w) for h, w in zip(headers, widths)))
    print("-+-".join("-" * w for w in widths))
    # lignes
    for r in rows:
        print(" | ".join(str(r[h]).ljust(w) for h, w in zip(headers, widths)))

# ---------- Vues / listes accessibles à tous ----------
def list_trains_disponibles(conn):
    """
    Affiche les trains associés aux voyages avec leurs horaires et type.
    """
    sql = """
    SELECT
        v.id_voyage,
        v.depart,
        v.arrivee,
        v.duree,
        l.nom            AS ligne,
        t.num_train      AS train,
        CASE
            WHEN tg.num_train IS NOT NULL THEN 'TGV'
            WHEN te.num_train IS NOT NULL THEN 'TER'
            WHEN ic.num_train IS NOT NULL THEN 'INTERCITE'
            ELSE 'Train'
        END AS type_train
    FROM Voyage v
    JOIN Ligne l ON v.id_ligne = l.id_ligne
    JOIN RefVoyageTrain rvt ON rvt.id_voyage = v.id_voyage
    JOIN Train t ON t.num_train = rvt.num_train
    LEFT JOIN TGV tg ON tg.num_train = t.num_train
    LEFT JOIN TER te ON te.num_train = t.num_train
    LEFT JOIN INTERCITE ic ON ic.num_train = t.num_train
    ORDER BY v.id_voyage;
    """
    rows = _query(conn, sql)
    _print_rows(rows)

def list_gares(conn):
    sql = """
    SELECT id_gare, nom, ville, zone_horaire
    FROM Gare
    ORDER BY ville, nom;
    """
    rows = _query(conn, sql)
    _print_rows(rows)

def list_lignes_et_gares(conn):
    sql = """
    SELECT l.id_ligne, l.nom AS ligne, lg.ordre, g.nom AS gare, g.ville
    FROM Ligne l
    JOIN LigneGare lg ON lg.id_ligne = l.id_ligne
    JOIN Gare g ON g.id_gare = lg.id_gare
    ORDER BY l.id_ligne, lg.ordre;
    """
    rows = _query(conn, sql)
    _print_rows(rows)

def list_reservations_completes(conn):
    sql = """
    SELECT *
    FROM vue_reservations_completes
    ORDER BY date_reservation DESC, id_reservation;
    """
    rows = _query(conn, sql)
    _print_rows(rows)

def list_calendriers(conn):
    """
    Affiche les calendriers avec les jours de la semaine associés et les jours fériés.
    """
    sql = """
    SELECT 
        c.id_calendrier, 
        c.jours_feries,
        STRING_AGG(j.date::text, ', ') as jours_actifs
    FROM Calendrier c
    LEFT JOIN Jour j ON c.id_calendrier = j.id_calendrier
    GROUP BY c.id_calendrier, c.jours_feries
    ORDER BY c.id_calendrier;
    """
    rows = _query(conn, sql)
    print("--- CALENDRIERS DE CIRCULATION ---")
    _print_rows(rows)

# ---------- Actions admin (write) ----------
def admin_ajouter_gare(conn):
    nom = input("Nom de la gare : ").strip()
    adresse = input("Adresse : ").strip()
    ville = input("Ville : ").strip()
    zone = input("Zone horaire (ex: Europe/Paris) : ").strip() or "Europe/Paris"

    sql = """
    INSERT INTO Gare (nom, adresse, ville, zone_horaire)
    VALUES (%s, %s, %s, %s)
    RETURNING id_gare, nom, ville;
    """
    with conn.cursor(cursor_factory=RealDictCursor) as cur:
        cur.execute(sql, (nom, adresse, ville, zone))
        row = cur.fetchone()
    conn.commit()
    print("✅ Gare ajoutée :")
    _print_rows([row])

def admin_ajouter_train_tgv(conn):
    try:
        num_train = int(input("Numéro du train (unique) : ").strip())
        v_max = int(input("Vitesse max (km/h) : ").strip())
        wagon_bar_in = input("Wagon bar ? (o/n) : ").strip().lower()
        wagon_bar = (wagon_bar_in == "o")
        nb1 = int(input("Places 1ère : ").strip())
        nb2 = int(input("Places 2nde : ").strip())
    except ValueError:
        print("❌ Entrées numériques invalides.")
        return

    with conn.cursor() as cur:
        cur.execute("INSERT INTO Train (num_train) VALUES (%s);", (num_train,))
        cur.execute("""
            INSERT INTO TGV (num_train, v_max, wagon_bar, nb_places_1ere, nb_places_2nde)
            VALUES (%s, %s, %s, %s, %s);
        """, (num_train, v_max, wagon_bar, nb1, nb2))
    conn.commit()
    print(f"✅ Train TGV {num_train} ajouté.")

def admin_supprimer_train(conn):
    try:
        num_train = int(input("Numéro du train à supprimer : ").strip())
    except ValueError:
        print("❌ Numéro invalide.")
        return
    with conn.cursor() as cur:
        # ON DELETE CASCADE sur sous-types via FK Train -> donc supprimer Train suffit
        cur.execute("DELETE FROM Train WHERE num_train = %s;", (num_train,))
    conn.commit()
    print(f"✅ Train {num_train} supprimé (si existant).")

# ---------- Menu principal ----------
def display(conn, login):
    """
    Montre un menu adapté au rôle.
    Login acceptés pour tester : 'admin', 'plannificateur', 'agent_vente', 'agent_gare'.
    """
    
    # 1. DÉTECTION DU RÔLE
    login_clean = login.strip().lower()
    
    if login_clean == "admin":
        role = "admin"
    elif login_clean == "plannificateur":
        role = "plannificateur"
    elif login_clean == "agent_vente": 
        role = "agent_vente"
    elif login_clean == "agent_gare": 
        role = "agent_gare"
    elif login_clean == "voyageur":
        role = "voyageur"
    else:
        print(f"❌ Erreur : le role '{login}' n'existe pas ou a été mal orthographié.")
        print("   Rôles valides : admin, plannificateur, agent_vente, agent_gare, voyageur.")
        return

    print(f"\nBienvenue {login} — rôle détecté : {role.upper()}\n")

    while True:
        # 2. MENUS SPÉCIFIQUES
        
        # --- MENU VOYAGEUR  ---
        if role == "voyageur":
            print("=== MENU VOYAGEUR ===")
            print("1) Afficher les trains disponibles")
            print("2) Afficher les gares")
            print("3) Afficher les lignes et gares")
            print("4) Afficher mes réservations (anonymisées)")
            print("0) Retour / changer d'utilisateur")
            choix = input("> ").strip()

            if choix == "1": list_trains_disponibles(conn)
            elif choix == "2": list_gares(conn)
            elif choix == "3": list_lignes_et_gares(conn)
            elif choix == "4": list_reservations_completes(conn) # Assurez-vous que cette fonction filtre bien les réservations pour le voyageur, sinon il voit tout !
            elif choix == "0": break
            else: print("Choix invalide.\n")

        # --- MENU PLANIFICATEUR (Gestion des trains et des calendriers de circulation) ---
        elif role == "plannificateur":
            print("=== MENU PLANIFICATEUR (Trains & Calendriers) ===")
            print("1) Afficher les trains (Vue technique)")
            print("2) Afficher les lignes et gares")
            print("3) Afficher les calendriers (Jours de circulation)") # ✅ AJOUTÉ
            print("4) Ajouter un train TGV")      
            print("5) Supprimer un train")        
            print("0) Retour")
            choix = input("> ").strip()

            if choix == "1": list_trains_disponibles(conn)
            elif choix == "2": list_lignes_et_gares(conn)
            elif choix == "3": list_calendriers(conn)        # ✅ AJOUTÉ
            elif choix == "4": admin_ajouter_train_tgv(conn)
            elif choix == "5": admin_supprimer_train(conn)
            elif choix == "0": break
            else: print("Choix invalide.\n")

        # --- MENU AGENT DE VENTE (Consultation de l'offre et des données de vente) ---
        elif role == "agent_vente":
            print("=== MENU AGENT DE VENTE (Consultation Offre & Vente) ===")
            print("1) Consulter l'offre (Trains disponibles)")
            print("2) Liste des réservations complètes") # Toutes les réservations
            print("0) Retour")
            choix = input("> ").strip()

            if choix == "1": list_trains_disponibles(conn)
            elif choix == "2": list_reservations_completes(conn)
            elif choix == "0": break
            else: print("Choix invalide.\n")

        # --- MENU AGENT DE GARE ---
        elif role == "agent_gare":
            print("=== MENU AGENT DE GARE (Infrastructures) ===")
            print("1) Liste des gares")
            print("2) Détail des lignes passant par les gares")
            print("3) Ajouter une nouvelle gare") # Permis
            print("0) Retour")
            choix = input("> ").strip()

            if choix == "1": list_gares(conn)
            elif choix == "2": list_lignes_et_gares(conn)
            elif choix == "3": admin_ajouter_gare(conn)
            elif choix == "0": break
            else: print("Choix invalide.\n")

        # --- MENU ADMIN (Accès complet) ---
        elif role == "admin":
            print("=== MENU ADMIN (SuperUser) ===")
            print("1) Voir toutes les données (Trains, Gares, Lignes, Calendriers)")
            print("2) Voir les réservations")
            print("3) Ajouter une gare")
            print("4) Ajouter un train TGV")
            print("5) Supprimer un train")
            print("0) Retour")
            choix = input("> ").strip()

            if choix == "1": 
                list_trains_disponibles(conn)
                print("---")
                list_lignes_et_gares(conn)
                print("---")
                list_calendriers(conn) # ✅ AJOUTÉ
            elif choix == "2": list_reservations_completes(conn)
            elif choix == "3": admin_ajouter_gare(conn)
            elif choix == "4": admin_ajouter_train_tgv(conn)
            elif choix == "5": admin_supprimer_train(conn)
            elif choix == "0": break
            else: print("Choix invalide.\n")