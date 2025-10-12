# NF18 — Gestion de Trains  
## Rapport – Partie 1

### 👥 Équipe de projet

| Nom                  | Prénom   |
|----------------------|----------|
| Coequipier          | Coequipier   |
| Coequipier              | Coequipier    |
| Coequipier               | Coequipier   |
| DESROCHE             | Quentin  |

📍 **Université de Technologie de Compiègne**  
📅 **12 octobre 2025 – Compiègne**

---

## 1️⃣ Rappel du sujet — Gestion de trains

Les **gares** possèdent un nom, une adresse, une ville et une zone horaire (GMT).  
Plusieurs gares peuvent avoir le même nom, mais **les noms des gares d’une même ville sont uniques**.

Les **trains** sont identifiés par un numéro et peuvent être de type **TGV**, **TER** ou **INTERCITÉS**.  
- Pour les TGV, on enregistre la **vitesse maximale** et la **présence d’un wagon-bar**.  
- Pour les TGV et TER, on conserve le **nombre de places** en **1ʳᵉ** et **2ᵉ classe**.

Les **lignes de train** relient une gare de départ à une gare terminus.  
Elles comprennent un ou plusieurs **voyages**, définis par des heures de départ et d’arrivée dans chaque gare desservie.  
> *Un voyage peut ne pas s’arrêter dans toutes les gares de la ligne.*

Les voyages suivent un **calendrier hebdomadaire**, avec possibilité de **dates d’exception** (fériés, ajouts ou suppressions).  
👉 Tous les voyages d’une même ligne utilisent **le même type de train**.

La **réservation de billets** est effectuée par un **voyageur**, dont on stocke :
- nom, prénom, adresse, numéro de téléphone, moyen de paiement (carte, espèces, chèque…),  
- chaque billet peut contenir **plusieurs trajets**, avec leur **gare départ / arrivée**, **durée**, **train** et **numéro de place**.

Une **assurance** permet **d’annuler ou modifier sans frais**.  
Sans assurance → **modification impossible** et **20 % de pénalité** en cas d’annulation.

Le système peut recommander des **hôtels**, **taxis** ou **transports publics** proches de la gare d’arrivée.

Deux types de voyageurs :
- **Occasionnels**
- **Réguliers**, avec **carte numérotée** et **statut** (bronze, silver, gold, platine…)

---

## 2️⃣ Présentation de la modélisation

L’élément central de la modélisation est le **billet**, qui représente concrètement le voyage d’un **voyageur** sur un **train**, dans le cadre d’un **voyage** appartenant à une **ligne**.

Un **billet** est émis lors d’une **réservation**.  
Il contient un **trajet précis** (gare de départ, gare d’arrivée, train, place) et peut être **couvert par une assurance**, ce qui influe sur les droits d’annulation ou modification.

Le billet est donc le point d’articulation entre :

- le **voyageur** (acheteur),
- le **train** (moyen de transport),
- le **voyage** (itinéraire défini dans une ligne ferroviaire).

Les **voyages** sont organisés selon un **calendrier** et appartiennent à une **ligne** reliant plusieurs **gares**.

Les **trains** peuvent être de trois types (**TGV**, **TER**, **INTERCITÉS**), chacun avec ses propres attributs mais **liés de manière uniforme aux billets**.

Enfin, la **réservation**, en plus de contenir un ou plusieurs billets, peut inclure des **services complémentaires** comme :
- 🏨 Hôtels  
- 🚕 Taxis  
- 🚉 Transports publics

---

> ℹ️ Les sections **Note de Clarification (NDC)** et **Modèle Conceptuel de Données (MCD)** pourront être ajoutées dans un fichier séparé (`NDC.md` / `MCD.md`) ou directement intégrées en image dans ce README selon les besoins.