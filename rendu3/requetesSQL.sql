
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