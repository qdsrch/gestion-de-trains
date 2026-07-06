# Gestion de trains

Conception et implémentation d'une **base de données** pour un système de gestion
ferroviaire — gares, lignes, voyages, trains, réservations et billets — de la
modélisation conceptuelle (MCD) jusqu'à une application Python d'accès par rôle et
une variante **NoSQL**. Projet réalisé dans le cadre de l'UV **NF18**
(Bases de données, Génie Informatique, UTC), sous **PostgreSQL**.

<p align="center">
  <img src="docs/img/mcd.png" alt="Modèle conceptuel de données" width="820">
</p>

## Le sujet

Une société ferroviaire gère des **gares** (nom, adresse, ville, zone horaire), des
**lignes** reliant une gare de départ à un terminus, et des **voyages** qui parcourent
ces lignes selon un **calendrier hebdomadaire** avec des dates d'exception. Les
**trains** se déclinent en **TGV**, **TER** et **INTERCITÉS**, chacun avec ses
caractéristiques (vitesse max et wagon-bar pour le TGV, nombre de places en 1re/2nde
pour TGV et TER).

Un **voyageur** effectue une **réservation** payée par un moyen au choix (carte,
espèces, chèque…) et obtient un ou plusieurs **billets**. Chaque billet couvre un
**trajet** (gare de départ, gare d'arrivée, train, place) et peut être couvert par une
**assurance**, qui conditionne les droits d'annulation et de modification. Lors de la
réservation, le système peut recommander des **hôtels**, **taxis** et **transports
publics** proches de la gare d'arrivée.

## Modélisation

Le cœur du modèle est le **billet** : il relie un **voyageur** (via sa réservation),
un **train** et un **voyage** appartenant à une **ligne**. Quelques choix de conception :

- **Héritage.** `Train` est une entité abstraite spécialisée en `TGV` / `TER` /
  `INTERCITE` ; de même, un `Service` abstrait se décline en `Hotel` / `Taxi` /
  `TransportPublic`. L'héritage est traduit en relationnel par une table par
  sous-type partageant la clé de la table mère.
- **Ordre des gares sur une ligne.** L'association `LigneGare` porte un attribut
  `ordre` : une ligne est une **suite ordonnée** de gares, ce qui permet de définir
  des trajets qui ne s'arrêtent pas à toutes les gares.
- **Voyage ↔ Train (N–N).** Un voyage peut être assuré par plusieurs trains et un
  train sert plusieurs voyages : l'association est matérialisée par la table
  `RefVoyageTrain`.
- **Trajet comme segment.** Un billet peut comporter plusieurs `Trajet` ordonnés
  (`rang`), chacun défini par ses bornes `ordre_depart` / `ordre_arrivee` sur la ligne.
- **Calendrier.** Un `Voyage` suit un `Calendrier` qui regroupe des `Jour` de
  circulation et des jours fériés.

Le modèle conceptuel (source PlantUML) est dans
[`docs/uml/MCD.puml`](docs/uml/MCD.puml).

## Schéma relationnel

```
Gare(#id_gare, nom, adresse, ville, zone_horaire)              UNIQUE(ville, nom)
Ligne(#id_ligne, nom UNIQUE)
LigneGare(#id_ligne→Ligne, #ordre, id_gare→Gare)              UNIQUE(id_ligne, id_gare)

Train(#num_train)
TGV(#num_train→Train, v_max, wagon_bar, nb_places_1ere, nb_places_2nde)
TER(#num_train→Train, nb_places_1ere, nb_places_2nde)
INTERCITE(#num_train→Train)

Calendrier(#id_calendrier, jours_feries)
Jour(#id_jour, id_calendrier→Calendrier, date: jour_semaine)
Voyage(#id_voyage, depart, arrivee, duree, id_ligne→Ligne, id_calendrier→Calendrier)
RefVoyageTrain(#id_voyage→Voyage, #num_train→Train)

Hotel(#id_hotel, nom, adresse, telephone, site_web, id_gare→Gare)
Taxi(#id_taxi, nom, telephone, site_web, id_gare→Gare)
TransportPublic(#id_tp, reseau, lignes, site_web, id_gare→Gare)

Voyageur(#id_voyageur, nom, prenom, type, adresse, num_tel, statut)
Reservation(#id_reservation, id_voyageur→Voyageur, moyen_paiement, date_reservation)
Assurance(#id_assurance, annuler, modifier)
Billet(#id_billet, id_reservation→Reservation, id_assurance→Assurance NULL, num_place)
Trajet(#id_trajet, id_billet→Billet, id_voyage→Voyage, rang,
       ordre_depart, ordre_arrivee)                          UNIQUE(id_billet, rang)
```

Le schéma est protégé par des **contraintes** (clés étrangères avec `ON DELETE
CASCADE`, `UNIQUE`, `CHECK` sur les horaires et l'ordre des trajets) et deux **vues**
(`vue_voyage_details`, `vue_reservations_completes`). L'ensemble — DDL, jeu de
données de démonstration et requêtes — est dans
[`sql/schema.sql`](sql/schema.sql).

## Normalisation (BCNF)

Le schéma a été analysé et mis en **forme normale de Boyce-Codd**. Le cas le plus
intéressant est celui de `Gare` : sous l'hypothèse « le nom d'une gare détermine sa
ville », la table présentait une dépendance fonctionnelle qui a guidé le choix des
clés et de la contrainte d'unicité `(ville, nom)`.

## Application Python (accès par rôle)

Une application console (`psycopg2`) simule une **gestion des droits par rôle** :
selon le login saisi, l'utilisateur obtient un menu adapté et n'accède qu'aux données
et actions qui le concernent.

| Rôle | Peut notamment |
|---|---|
| `admin` | tout consulter, ajouter une gare / un TGV, supprimer un train |
| `planificateur` | gérer les trains et les calendriers de circulation |
| `agent_vente` | consulter l'offre et les réservations |
| `agent_gare` | gérer les gares et les infrastructures locales |
| `voyageur` | consulter trains, gares, lignes et ses réservations |

<p align="center">
  <img src="docs/img/app-planificateur.png" alt="Menu planificateur" width="430">
  <img src="docs/img/app-agent.png" alt="Menu agent de gare" width="430">
</p>
<p align="center"><sub>Menu du planificateur (ajout d'un TGV) · Menu de l'agent de gare</sub></p>

Point d'entrée : [`app/script.py`](app/script.py) (boucle de connexion et de rôle),
les menus et requêtes étant dans [`app/display.py`](app/display.py).
[`app/create_table.py`](app/create_table.py) reconstruit le schéma et les données
depuis Python, en s'appuyant sur des **transactions** explicites.

## Variante NoSQL (JSONB)

La dernière partie explore une approche **hybride** : l'infrastructure (gares, lignes,
trains, calendriers) reste relationnelle, mais les **réservations** — par nature
imbriquées (une réservation → des billets → des trajets) — sont stockées comme
**documents JSON** dans une table `Reservation_Collection (reference, data JSONB)`,
indexée par un index **GIN**.

Les requêtes exploitent les opérateurs JSON de PostgreSQL : navigation (`->`, `->>`),
`jsonb_array_length`, et le langage **JSONPath** (`@?`) pour, par exemple, retrouver
toutes les réservations contenant un trajet en TGV :

```sql
SELECT reference
FROM Reservation_Collection
WHERE data @? '$.billets[*].parcours[*].train ? (@.type == "TGV")';
```

<p align="center">
  <img src="docs/img/nosql-requetes.png" alt="Requêtes NoSQL" width="620">
</p>

Le script SQL est dans [`sql/nosql.sql`](sql/nosql.sql) et une console de démonstration
dans [`app/display_nosql.py`](app/display_nosql.py).

## Organisation du dépôt

```
gestion-de-trains/
├── docs/
│   ├── uml/              # MCD (PlantUML) — modèle conceptuel
│   └── img/              # MCD rendu + captures de l'application
├── sql/
│   ├── schema.sql        # relationnel : schéma, contraintes, vues, données, requêtes
│   └── nosql.sql         # variante hybride relationnel / JSONB
├── app/
│   ├── create_table.py   # (re)construction du schéma depuis Python
│   ├── script.py         # console d'accès par rôle (point d'entrée)
│   ├── display.py        # menus et requêtes par rôle
│   └── display_nosql.py  # console des requêtes NoSQL
└── README.md
```

## Installation et exécution

Prérequis : **PostgreSQL** et **Python 3** avec `psycopg2`.

### 1. Base de données
```bash
createdb -U postgres gestion_trains
psql -U postgres -d gestion_trains -f sql/schema.sql   # version relationnelle
# ou, pour la variante NoSQL :
psql -U postgres -d gestion_trains -f sql/nosql.sql
```

### 2. Configuration
La connexion est lue depuis des **variables d'environnement**, avec des valeurs par
défaut pointant sur une base locale (`localhost` · base `gestion_trains` · utilisateur
`postgres`). En général, seul le mot de passe est à renseigner :

```bash
export NF18_DB_PASSWORD=...          # PowerShell :  $env:NF18_DB_PASSWORD="..."
```

Variables disponibles : `NF18_DB_HOST`, `NF18_DB_NAME`, `NF18_DB_USER`,
`NF18_DB_PASSWORD`, `NF18_DB_SSLMODE`.

### 3. Lancement
```bash
pip install psycopg2-binary
python app/create_table.py     # (option) reconstruit schéma + données
python app/script.py           # console d'accès par rôle
python app/display_nosql.py    # console des requêtes NoSQL
```

## Équipe

Projet de groupe (4 étudiants) réalisé dans le cadre de l'UV NF18
(Génie Informatique, UTC).
