-- Rebuild complet (Mode Hybride R-JSON / PostgreSQL)
BEGIN;

-- 1) Nettoyage
DROP VIEW IF EXISTS vue_reservations_completes, vue_voyage_details CASCADE;

-- On supprime les anciennes tables transactionnelles qui passent en NoSQL
DROP TABLE IF EXISTS
  Trajet, Billet, Assurance, Reservation, Voyageur,
  Reservation_Collection -- Nouvelle table
CASCADE;

-- On nettoie le reste (Infrastructure)
DROP TABLE IF EXISTS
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

-- =============================================
-- PARTIE 1 : INFRASTRUCTURE (RESTE EN SQL)
-- =============================================
-- Ces données sont relationnelles par nature (réseau, structure)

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
    date jour_semaine NOT NULL,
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

-- Services annexes (restent liés aux Gares SQL)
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

-- =============================================
-- PARTIE 2 : IMPLEMENTATION NoSQL (R-JSON)
-- =============================================
-- Remplacement de Reservation, Voyageur, Billet, Assurance, Trajet
-- par une seule table contenant des documents JSONB.

CREATE TABLE Reservation_Collection (
    id SERIAL PRIMARY KEY,
    reference VARCHAR(50) NOT NULL UNIQUE, -- Indexé pour recherche rapide
    data JSONB NOT NULL -- Le document NoSQL complet
);

-- Création d'un index GIN pour pouvoir rechercher n'importe où dans le JSON rapidement
CREATE INDEX idx_reservation_data ON Reservation_Collection USING GIN (data);


-- =============================================
-- PARTIE 3 : INSERTION DES DONNEES
-- =============================================

-- === GARES ===
INSERT INTO Gare (id_gare, nom, adresse, ville, zone_horaire) VALUES
  (1,'Paris Gare de Lyon','20 Bd Diderot','Paris','Europe/Paris'),
  (2,'Lyon Part-Dieu','5 Pl. Charles Béraudier','Lyon','Europe/Paris'),
  (3,'Marseille Saint-Charles','Square Narvik','Marseille','Europe/Paris');

-- === LIGNES ===
INSERT INTO Ligne (id_ligne, nom) VALUES (1,'Ligne Sud');

-- === LIGNE ↔ GARE ===
INSERT INTO LigneGare (id_ligne, ordre, id_gare) VALUES (1,1,1), (1,2,2), (1,3,3);

-- === TRAINS ===
INSERT INTO Train (num_train) VALUES (1001),(2001),(3001);
INSERT INTO TGV (num_train, v_max, wagon_bar, nb_places_1ere, nb_places_2nde) VALUES (1001,320,TRUE,150,450);
INSERT INTO TER (num_train, nb_places_1ere, nb_places_2nde) VALUES (2001,60,240);
INSERT INTO INTERCITE (num_train) VALUES (3001);

-- === CALENDRIER ===
INSERT INTO Calendrier (id_calendrier, jours_feries) VALUES (1,'2025-01-01'::date), (2,'2025-05-01'::date);
INSERT INTO Jour (id_jour, id_calendrier, "date") VALUES (1,1,'Lundi'), (2,1,'Mardi'), (3,1,'Mercredi'), (4,1,'Jeudi'), (5,1,'Vendredi'), (6,1,'Samedi'), (7,1,'Dimanche');

-- === VOYAGES ===
INSERT INTO Voyage (id_voyage, depart, arrivee, duree, id_ligne, id_calendrier) VALUES
  (1,'08:00','12:00','04:00'::interval,1,1),
  (2,'13:00','18:00','05:00'::interval,1,1);
INSERT INTO RefVoyageTrain (id_voyage, num_train) VALUES (1,1001), (2,2001);

-- === SERVICES ===
INSERT INTO Hotel (id_hotel, nom, adresse, telephone, site_web, id_gare) VALUES
  (1,'Hôtel Austerlitz','12 Rue de Lyon, 75012 Paris','0102030405',NULL,1),
  (2,'Hôtel Part-Dieu','2 Rue Bouchut, 69003 Lyon','0472000000','https://hotel-part-dieu.example',2);
INSERT INTO Taxi (id_taxi, nom, telephone, site_web, id_gare) VALUES
  (1,'Taxi Paris Sud','0155555555',NULL,1),
  (2,'Taxi Rhône','0488888888','https://taxi-rhone.example',2);
INSERT INTO TransportPublic (id_tp, reseau, lignes, site_web, id_gare) VALUES
  (1,'RATP','M1,M14,Bus 29','https://www.ratp.fr',1),
  (2,'TCL','T1,T3,Bus C1','https://www.tcl.fr',2);

-- === INSERTION NoSQL (Le coeur du changement) ===
-- On insère directement les objets JSON définis précédemment

INSERT INTO Reservation_Collection (reference, data) VALUES
('RES-001', '{
    "reference_reservation": "RES-001",
    "date_reservation": "2025-11-10T10:15:00Z",
    "moyen_paiement": "CB",
    "voyageur": {
      "id_sql": 1,
      "nom": "Dupont",
      "prenom": "Alice",
      "statut": "Fidèle",
      "contact": { "adresse": "10 Rue des Fleurs, Paris", "tel": "0600000001" }
    },
    "billets": [
      {
        "id_billet_sql": 1,
        "num_place": 12,
        "assurance": { "incluse": true, "details": { "annuler": true, "modifier": false } },
        "parcours": [
          {
            "id_trajet_sql": 1, "id_voyage_sql": 1,
            "depart": { "gare": "Paris Gare de Lyon", "horaire": "08:00" },
            "arrivee": { "gare": "Lyon Part-Dieu", "horaire": "10:00" },
            "train": { "type": "TGV", "numero": 1001 }
          }
        ]
      },
      {
        "id_billet_sql": 2,
        "num_place": 13,
        "assurance": { "incluse": false, "details": null },
        "parcours": [
          {
            "id_trajet_sql": 2, "id_voyage_sql": 1,
            "depart": { "gare": "Lyon Part-Dieu", "horaire": "10:05" },
            "arrivee": { "gare": "Marseille Saint-Charles", "horaire": "12:00" },
            "train": { "type": "TGV", "numero": 1001 }
          }
        ]
      }
    ]
}'::jsonb),

('RES-002', '{
    "reference_reservation": "RES-002",
    "date_reservation": "2025-11-10T11:00:00Z",
    "moyen_paiement": "Especes",
    "voyageur": {
      "id_sql": 2,
      "nom": "Martin",
      "prenom": "Karim",
      "statut": "Nouveau",
      "contact": { "adresse": "25 Rue Mercière, Lyon", "tel": "0600000002" }
    },
    "billets": [
      {
        "id_billet_sql": 3,
        "num_place": 5,
        "assurance": { "incluse": true, "details": { "annuler": false, "modifier": true } },
        "parcours": [
          {
            "id_trajet_sql": 3, "id_voyage_sql": 2,
            "depart": { "gare": "Paris Gare de Lyon", "horaire": "13:00" },
            "arrivee": { "gare": "Marseille Saint-Charles", "horaire": "18:00" },
            "train": { "type": "TER", "numero": 2001 }
          }
        ]
      }
    ]
}'::jsonb);


-- =============================================
-- PARTIE 4 : NOUVEAUX SELECTS (Querying JSON)
-- =============================================

-- 1. Lire une réservation complète (Plus de JOINs !)
SELECT data 
FROM Reservation_Collection 
WHERE reference = 'RES-001';

-- 2. Rechercher par nom de voyageur (Recherche à l'intérieur du JSON)
-- L'opérateur ->> retourne du texte, -> retourne du JSON
SELECT 
    reference, 
    data->'voyageur'->>'nom' as nom, 
    data->'voyageur'->>'prenom' as prenom
FROM Reservation_Collection
WHERE data->'voyageur'->>'nom' = 'Dupont';

-- 3. Compter le nombre de billets par réservation (Aggregation NoSQL)
SELECT 
    reference,
    jsonb_array_length(data->'billets') as nb_billets
FROM Reservation_Collection;

-- 4. Trouver toutes les réservations qui contiennent un trajet en "TGV"
-- L'opérateur @? permet d'utiliser le langage JSONPath
SELECT reference 
FROM Reservation_Collection
WHERE data @? '$.billets[*].parcours[*].train ? (@.type == "TGV")';

-- 5. Liste des gares (Partie Relationnelle classique inchangée)
SELECT nom, ville FROM Gare;

COMMIT;