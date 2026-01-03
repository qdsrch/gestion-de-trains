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


-- Table Gare (en BCNF avec l'hypothèse nom -> ville)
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
  (1,'08:00','12:00','04:00'::interval,1,1),   -- Paris -> Marseille (via Lyon)
  (2,'13:00','18:00','05:00'::interval,1,1);   -- second voyage sur la même ligne

-- Voyage ↔ Train
INSERT INTO RefVoyageTrain (id_voyage, num_train) VALUES
  (1,1001),   -- TGV
  (2,2001);   -- TER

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
  (1,1,1,12),     -- billet assuré
  (2,1,NULL,13),  -- billet sans assurance
  (3,2,2,5);      -- billet avec option "modifier"

-- === TRAJETS (segments d’un billet sur une ligne ordonnée) ===
-- Billet 1 : Paris (ordre 1) -> Lyon (ordre 2) sur le Voyage 1
INSERT INTO Trajet (id_trajet, id_billet, id_voyage, rang, ordre_depart, ordre_arrivee) VALUES
  (1,1,1,1,1,2);

-- Billet 2 : Lyon (ordre 2) -> Marseille (ordre 3) sur le Voyage 1
INSERT INTO Trajet (id_trajet, id_billet, id_voyage, rang, ordre_depart, ordre_arrivee) VALUES
  (2,2,1,1,2,3);

-- Billet 3 : Paris (1) -> Marseille (3) sur le Voyage 2 (TER)
INSERT INTO Trajet (id_trajet, id_billet, id_voyage, rang, ordre_depart, ordre_arrivee) VALUES
  (3,3,2,1,1,3);

-- ====== SELECTS DE TEST ======
--liste des gares
SELECT nom, ville, zone_horaire
FROM Gare;

-- Liste des lignes avec leurs gares dans l’ordre
SELECT l.nom AS ligne, lg.ordre, g.nom AS gare
FROM Ligne l
JOIN LigneGare lg ON l.id_ligne = lg.id_ligne
JOIN Gare g ON lg.id_gare = g.id_gare
ORDER BY l.nom, lg.ordre;

-- Liste des trains avec leur type et caractéristiques
SELECT t.num_train, 
       CASE 
           WHEN tg.num_train IS NOT NULL THEN 'TGV'
           WHEN te.num_train IS NOT NULL THEN 'TER'
           WHEN i.num_train IS NOT NULL THEN 'INTERCITE'
           ELSE 'Autre'
       END AS type_train,
       tg.v_max, tg.wagon_bar, te.nb_places_1ere, te.nb_places_2nde
FROM Train t
LEFT JOIN TGV tg ON t.num_train = tg.num_train
LEFT JOIN TER te ON t.num_train = te.num_train
LEFT JOIN INTERCITE i ON t.num_train = i.num_train;

-- Détails des voyages (avec gare de départ et d’arrivée)
SELECT * 
FROM vue_voyage_details;

-- Liste des réservations avec le voyageur et le moyen de paiement
SELECT r.id_reservation, v.nom, v.prenom, r.moyen_paiement, r.date_reservation
FROM Reservation r
JOIN Voyageur v ON r.id_voyageur = v.id_voyageur;

-- Billets avec assurance ou non
SELECT b.id_billet, b.num_place, a.annuler, a.modifier
FROM Billet b
LEFT JOIN Assurance a ON b.id_assurance = a.id_assurance;

-- Liste des trajets avec les gares de départ et d’arrivée
SELECT t.id_trajet, b.id_billet, v.id_voyage, lgd.ordre AS depart, lga.ordre AS arrivee
FROM Trajet t
JOIN Billet b ON t.id_billet = b.id_billet
JOIN Voyage v ON t.id_voyage = v.id_voyage
JOIN LigneGare lgd ON lgd.ordre = t.ordre_depart AND lgd.id_ligne = v.id_ligne
JOIN LigneGare lga ON lga.ordre = t.ordre_arrivee AND lga.id_ligne = v.id_ligne;

-- Services disponibles dans chaque gare
SELECT g.nom AS gare, h.nom AS hotel, tx.nom AS taxi, tp.reseau AS transport_public
FROM Gare g
LEFT JOIN Hotel h ON g.id_gare = h.id_gare
LEFT JOIN Taxi tx ON g.id_gare = tx.id_gare
LEFT JOIN TransportPublic tp ON g.id_gare = tp.id_gare;

-- === GROUP BY===
-- Nombre de gares par ville
SELECT ville, COUNT(*) AS nb_gares
FROM Gare
GROUP BY ville;

-- Nombre de gares par ligne
SELECT l.nom AS ligne, COUNT(lg.id_gare) AS nb_gares
FROM Ligne l
JOIN LigneGare lg ON l.id_ligne = lg.id_ligne
GROUP BY l.nom;

-- Nombre de trains par type
SELECT 
    CASE 
        WHEN tg.num_train IS NOT NULL THEN 'TGV'
        WHEN te.num_train IS NOT NULL THEN 'TER'
        WHEN i.num_train IS NOT NULL THEN 'INTERCITE'
    END AS type_train,
    COUNT(t.num_train) AS nb_trains
FROM Train t
LEFT JOIN TGV tg ON t.num_train = tg.num_train
LEFT JOIN TER te ON t.num_train = te.num_train
LEFT JOIN INTERCITE i ON t.num_train = i.num_train
GROUP BY type_train;

-- Nombre de billets par réservation
SELECT id_reservation, COUNT(*) AS nb_billets
FROM Billet
GROUP BY id_reservation;

-- Nombre de billets avec assurance ou sans assurance
SELECT 
    CASE WHEN id_assurance IS NULL THEN 'Sans assurance' ELSE 'Avec assurance' END AS type_billet,
    COUNT(*) AS nb_billets
FROM Billet
GROUP BY type_billet;


-- Nombre de réservations par moyen de paiement
SELECT moyen_paiement, COUNT(*) AS nb_reservations
FROM Reservation
GROUP BY moyen_paiement;

-- Nombre de services par gare
SELECT g.nom AS gare,
       COUNT(DISTINCT h.id_hotel) AS nb_hotels,
       COUNT(DISTINCT tx.id_taxi) AS nb_taxis,
       COUNT(DISTINCT tp.id_tp) AS nb_transport_publics
FROM Gare g
LEFT JOIN Hotel h ON g.id_gare = h.id_gare
LEFT JOIN Taxi tx ON g.id_gare = tx.id_gare
LEFT JOIN TransportPublic tp ON g.id_gare = tp.id_gare
GROUP BY g.nom;

-- Nombre total de trajets par voyage
SELECT id_voyage, COUNT(*) AS nb_trajets
FROM Trajet
GROUP BY id_voyage;




COMMIT;