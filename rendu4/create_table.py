#!/usr/bin/env python3
import psycopg2 as psycopg
SCHEMA_SQL = r"""
-- Rebuild complet (DEV)
BEGIN;

-- 1) Nettoyage
DROP VIEW IF EXISTS vue_reservations_completes, vue_voyage_details CASCADE;

DROP TABLE IF EXISTS
  Trajet, Billet, Assurance, Reservation, Voyageur,
  TransportPublic, Taxi, Hotel,
  RefVoyageTrain, Voyage, Jour, Calendrier,
  INTERCITE, TER, TGV, Train,
  LigneGare, Ligne, Gare
CASCADE;

DROP TYPE IF EXISTS jour_semaine CASCADE;

CREATE TYPE jour_semaine AS ENUM (
    'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 
    'Vendredi', 'Samedi', 'Dimanche'
);

CREATE TABLE Gare (
    id_gare SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    adresse VARCHAR(255) NOT NULL,
    ville VARCHAR(100) NOT NULL,
    zone_horaire VARCHAR(50) NOT NULL,
    CONSTRAINT unique_gare_ville UNIQUE (ville, nom)
);

CREATE TABLE Ligne (
    id_ligne SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE LigneGare (
    id_ligne INTEGER NOT NULL,
    ordre INTEGER NOT NULL,
    id_gare INTEGER NOT NULL,
    PRIMARY KEY (id_ligne, ordre),
    CONSTRAINT unique_ligne_gare UNIQUE (id_ligne, id_gare),
    CONSTRAINT fk_lignegare_ligne FOREIGN KEY (id_ligne) 
        REFERENCES Ligne(id_ligne) ON DELETE CASCADE,
    CONSTRAINT fk_lignegare_gare FOREIGN KEY (id_gare) 
        REFERENCES Gare(id_gare) ON DELETE CASCADE,
    CONSTRAINT check_ordre_positif CHECK (ordre > 0)
);

CREATE TABLE Train ( --abstraite
    num_train INTEGER PRIMARY KEY
);

CREATE TABLE TGV (--heritage
    num_train INTEGER PRIMARY KEY,
    v_max INTEGER NOT NULL,
    wagon_bar BOOLEAN NOT NULL DEFAULT FALSE,
    nb_places_1ere INTEGER NOT NULL,
    nb_places_2nde INTEGER NOT NULL,
    CONSTRAINT fk_tgv_train FOREIGN KEY (num_train) 
        REFERENCES Train(num_train) ON DELETE CASCADE,
    CONSTRAINT check_tgv_places CHECK (nb_places_1ere >= 0 AND nb_places_2nde >= 0),
    CONSTRAINT check_v_max CHECK (v_max > 0)
);

CREATE TABLE TER (--héritage
    num_train INTEGER PRIMARY KEY,
    nb_places_1ere INTEGER NOT NULL,
    nb_places_2nde INTEGER NOT NULL,
    CONSTRAINT fk_ter_train FOREIGN KEY (num_train) 
        REFERENCES Train(num_train) ON DELETE CASCADE,
    CONSTRAINT check_ter_places CHECK (nb_places_1ere >= 0 AND nb_places_2nde >= 0)
);

CREATE TABLE INTERCITE (-- héritage
    num_train INTEGER PRIMARY KEY,
    CONSTRAINT fk_intercite_train FOREIGN KEY (num_train) 
        REFERENCES Train(num_train) ON DELETE CASCADE
);

CREATE TABLE Calendrier (
    id_calendrier SERIAL PRIMARY KEY,
    jours_feries DATE
);

CREATE TABLE Jour (
    id_jour SERIAL PRIMARY KEY,
    id_calendrier INTEGER NOT NULL,
    "date" jour_semaine NOT NULL,
    CONSTRAINT fk_jour_calendrier FOREIGN KEY (id_calendrier) 
        REFERENCES Calendrier(id_calendrier) ON DELETE CASCADE
);

CREATE TABLE Voyage (
    id_voyage SERIAL PRIMARY KEY,
    depart TIME NOT NULL,
    arrivee TIME NOT NULL,
    duree INTERVAL NOT NULL,
    id_ligne INTEGER NOT NULL,
    id_calendrier INTEGER NOT NULL,
    CONSTRAINT fk_voyage_ligne FOREIGN KEY (id_ligne) 
        REFERENCES Ligne(id_ligne) ON DELETE CASCADE,
    CONSTRAINT fk_voyage_calendrier FOREIGN KEY (id_calendrier) 
        REFERENCES Calendrier(id_calendrier) ON DELETE CASCADE,
    CONSTRAINT check_horaires CHECK (arrivee > depart)
);

CREATE TABLE RefVoyageTrain (
    id_voyage INTEGER NOT NULL,
    num_train INTEGER NOT NULL,
    PRIMARY KEY (id_voyage, num_train),
    CONSTRAINT fk_refvoyagetrain_voyage FOREIGN KEY (id_voyage) 
        REFERENCES Voyage(id_voyage) ON DELETE CASCADE,
    CONSTRAINT fk_refvoyagetrain_train FOREIGN KEY (num_train) 
        REFERENCES Train(num_train) ON DELETE CASCADE
);

CREATE TABLE Hotel (
    id_hotel SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    adresse VARCHAR(255) NOT NULL,
    telephone VARCHAR(20),
    site_web VARCHAR(255),
    id_gare INTEGER NOT NULL,
    CONSTRAINT fk_hotel_gare FOREIGN KEY (id_gare) 
        REFERENCES Gare(id_gare) ON DELETE CASCADE
);

CREATE TABLE Taxi (
    id_taxi SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    telephone VARCHAR(20) NOT NULL,
    site_web VARCHAR(255),
    id_gare INTEGER NOT NULL,
    CONSTRAINT fk_taxi_gare FOREIGN KEY (id_gare) 
        REFERENCES Gare(id_gare) ON DELETE CASCADE
);

CREATE TABLE TransportPublic (
    id_tp SERIAL PRIMARY KEY,
    reseau VARCHAR(100) NOT NULL,
    lignes VARCHAR(255),
    site_web VARCHAR(255),
    id_gare INTEGER NOT NULL,
    CONSTRAINT fk_tp_gare FOREIGN KEY (id_gare) 
        REFERENCES Gare(id_gare) ON DELETE CASCADE
);

CREATE TABLE Voyageur (
    id_voyageur SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    type VARCHAR(50),
    adresse VARCHAR(255),
    num_tel VARCHAR(20),
    statut VARCHAR(50)
);

CREATE TABLE Reservation (
    id_reservation SERIAL PRIMARY KEY,
    id_voyageur INTEGER NOT NULL,
    moyen_paiement VARCHAR(50) NOT NULL,
    date_reservation TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_reservation_voyageur FOREIGN KEY (id_voyageur) 
        REFERENCES Voyageur(id_voyageur) ON DELETE CASCADE
);

CREATE TABLE Assurance (
    id_assurance SERIAL PRIMARY KEY,
    annuler BOOLEAN NOT NULL DEFAULT FALSE,
    modifier BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE Billet (
    id_billet SERIAL PRIMARY KEY,
    id_reservation INTEGER NOT NULL,
    id_assurance INTEGER,
    num_place INTEGER,
    CONSTRAINT fk_billet_reservation FOREIGN KEY (id_reservation) 
        REFERENCES Reservation(id_reservation) ON DELETE CASCADE,
    CONSTRAINT fk_billet_assurance FOREIGN KEY (id_assurance) 
        REFERENCES Assurance(id_assurance) ON DELETE SET NULL
);

CREATE TABLE Trajet (
    id_trajet SERIAL PRIMARY KEY,
    id_billet INTEGER NOT NULL,
    id_voyage INTEGER NOT NULL,
    rang INTEGER NOT NULL,
    ordre_depart INTEGER NOT NULL,
    ordre_arrivee INTEGER NOT NULL,
    CONSTRAINT unique_billet_rang UNIQUE (id_billet, rang),
    CONSTRAINT fk_trajet_billet FOREIGN KEY (id_billet) 
        REFERENCES Billet(id_billet) ON DELETE CASCADE,
    CONSTRAINT fk_trajet_voyage FOREIGN KEY (id_voyage) 
        REFERENCES Voyage(id_voyage) ON DELETE CASCADE,
    CONSTRAINT check_ordre_trajet CHECK (ordre_depart < ordre_arrivee),
    CONSTRAINT check_rang_positif CHECK (rang > 0)
);

-- Vue pour obtenir les détails complets d'un voyage
CREATE VIEW vue_voyage_details AS
SELECT 
    v.id_voyage,
    v.depart,
    v.arrivee,
    v.duree,
    l.nom AS ligne_nom,
    g_dep.nom AS gare_depart,
    g_arr.nom AS gare_arrivee,
    t.num_train
FROM Voyage v
JOIN Ligne l ON v.id_ligne = l.id_ligne
JOIN LigneGare lg_dep ON l.id_ligne = lg_dep.id_ligne
JOIN LigneGare lg_arr ON l.id_ligne = lg_arr.id_ligne
JOIN Gare g_dep ON lg_dep.id_gare = g_dep.id_gare
JOIN Gare g_arr ON lg_arr.id_gare = g_arr.id_gare
JOIN RefVoyageTrain rvt ON v.id_voyage = rvt.id_voyage
JOIN Train t ON rvt.num_train = t.num_train
WHERE lg_dep.ordre = (SELECT MIN(ordre) FROM LigneGare WHERE id_ligne = l.id_ligne)
  AND lg_arr.ordre = (SELECT MAX(ordre) FROM LigneGare WHERE id_ligne = l.id_ligne);

-- Vue pour les réservations complètes
CREATE VIEW vue_reservations_completes AS
SELECT 
    r.id_reservation,
    v.nom AS voyageur_nom,
    v.prenom AS voyageur_prenom,
    r.moyen_paiement,
    r.date_reservation,
    COUNT(b.id_billet) AS nb_billets,
    SUM(CASE WHEN b.id_assurance IS NOT NULL THEN 1 ELSE 0 END) AS nb_assurances
FROM Reservation r
JOIN Voyageur v ON r.id_voyageur = v.id_voyageur
LEFT JOIN Billet b ON r.id_reservation = b.id_reservation
GROUP BY r.id_reservation, v.nom, v.prenom, r.moyen_paiement, r.date_reservation;

-- === GARES ===
INSERT INTO Gare (id_gare, nom, adresse, ville, zone_horaire)
VALUES
  (1,'Paris Gare de Lyon','20 Bd Diderot','Paris','Europe/Paris'),
  (2,'Lyon Part-Dieu','5 Pl. Charles Béraudier','Lyon','Europe/Paris'),
  (3,'Marseille Saint-Charles','Square Narvik','Marseille','Europe/Paris');

-- === LIGNES ===
INSERT INTO Ligne (id_ligne, nom) VALUES
  (1,'Ligne Sud');

-- === LIGNE ↔ GARE (ordre du parcours) ===
INSERT INTO LigneGare (id_ligne, ordre, id_gare) VALUES
  (1,1,1),  -- Paris
  (1,2,2),  -- Lyon
  (1,3,3);  -- Marseille

-- === TRAINS & SOUS-TYPES ===
INSERT INTO Train (num_train) VALUES (1001),(2001),(3001);

INSERT INTO TGV (num_train, v_max, wagon_bar, nb_places_1ere, nb_places_2nde)
VALUES (1001,320,TRUE,150,450);

INSERT INTO TER (num_train, nb_places_1ere, nb_places_2nde)
VALUES (2001,60,240);

INSERT INTO INTERCITE (num_train) VALUES (3001);

-- === CALENDRIER & JOURS ===
INSERT INTO Calendrier (id_calendrier, jours_feries) VALUES
  (1,'2025-01-01'::date),
  (2,'2025-05-01'::date);

INSERT INTO Jour (id_jour, id_calendrier, "date") VALUES
  (1,1,'Lundi'), (2,1,'Mardi'), (3,1,'Mercredi'),
  (4,1,'Jeudi'), (5,1,'Vendredi'), (6,1,'Samedi'), (7,1,'Dimanche');

-- === VOYAGES ===
INSERT INTO Voyage (id_voyage, depart, arrivee, duree, id_ligne, id_calendrier)
VALUES
  (1,'08:00','12:00','04:00'::interval,1,1),
  (2,'13:00','18:00','05:00'::interval,1,1);

-- Voyage ↔ Train
INSERT INTO RefVoyageTrain (id_voyage, num_train) VALUES
  (1,1001),
  (2,2001);

-- === SERVICES AUTOUR DES GARES ===
INSERT INTO Hotel (id_hotel, nom, adresse, telephone, site_web, id_gare) VALUES
  (1,'Hôtel Austerlitz','12 Rue de Lyon, 75012 Paris','0102030405',NULL,1),
  (2,'Hôtel Part-Dieu','2 Rue Bouchut, 69003 Lyon','0472000000','https://hotel-part-dieu.example',2);

INSERT INTO Taxi (id_taxi, nom, telephone, site_web, id_gare) VALUES
  (1,'Taxi Paris Sud','0155555555',NULL,1),
  (2,'Taxi Rhône','0488888888','https://taxi-rhone.example',2);

INSERT INTO TransportPublic (id_tp, reseau, lignes, site_web, id_gare) VALUES
  (1,'RATP','M1,M14,Bus 29','https://www.ratp.fr',1),
  (2,'TCL','T1,T3,Bus C1','https://www.tcl.fr',2);

-- === VOYAGEURS / RÉSERVATIONS / ASSURANCES / BILLETS ===
INSERT INTO Voyageur (id_voyageur, nom, prenom, type, adresse, num_tel, statut) VALUES
  (1,'Dupont','Alice','Adulte','10 Rue des Fleurs, Paris','0600000001','Fidèle'),
  (2,'Martin','Karim','Etudiant','25 Rue Mercière, Lyon','0600000002','Nouveau');

INSERT INTO Reservation (id_reservation, id_voyageur, moyen_paiement, date_reservation) VALUES
  (1,1,'CB','2025-11-10 10:15:00'),
  (2,2,'Especes','2025-11-10 11:00:00');

INSERT INTO Assurance (id_assurance, annuler, modifier) VALUES
  (1,TRUE,FALSE),
  (2,FALSE,TRUE);

INSERT INTO Billet (id_billet, id_reservation, id_assurance, num_place) VALUES
  (1,1,1,12),
  (2,1,NULL,13),
  (3,2,2,5);

-- === TRAJETS ===
INSERT INTO Trajet (id_trajet, id_billet, id_voyage, rang, ordre_depart, ordre_arrivee) VALUES
  (1,1,1,1,1,2),
  (2,2,1,1,2,3),
  (3,3,2,1,1,3);

COMMIT;
"""

HOST     = "localhost"           
DBNAME   = "gestion_trains"
USER     = "postgres"
PASSWORD = "REDACTED"
SSLMODE  = "require"             

def run():
    conn = psycopg.connect(
        host=HOST, dbname=DBNAME, user=USER, password=PASSWORD,
        sslmode=SSLMODE
    )
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute(SCHEMA_SQL)
    # Vérification rapide
    cur.execute("SELECT COUNT(*) FROM gare;")
    n = cur.fetchone()[0]
    cur.close()
    conn.close()

    print(f"✅ Schéma recréé et données insérées. Gares insérées : {n}")

if __name__ == "__main__":
    try:
        run()
    except Exception as e:
        print("❌ Erreur:", e)
        raise