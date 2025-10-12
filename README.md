# NF18 — Gestion de Trains  
**Université de Technologie de Compiègne**

### Équipe de projet

| Nom                  | Prénom   |
|----------------------|----------|
| Coequipier          | Coequipier   |
| Coequipier              | Coequipier    |
| Coequipier               | Coequipier   |
| DESROCHE             | Quentin  |

---

## Rappel du sujet — Gestion de trains

## 🧾 Rappel du sujet — Gestion de trains

Les **gares** possèdent un nom, une adresse, une ville et une zone horaire (GMT). Il est possible que plusieurs gares aient le même nom, mais les noms des gares d'une même ville sont tous différents.

Les **trains** sont caractérisés par un numéro et peuvent être de trois types : **TGV**, **TER** ou **INTERCITÉS**. Pour les TGV, on enregistrera leur **vitesse maximale** et la **disponibilité d’un wagon-bar**. On conservera aussi, pour les TGV et les TER, le **nombre de places** en première et en seconde classe.

La société gère des **lignes de trains** reliant une gare de départ à une gare terminus. Chaque ligne comprend un ou plusieurs **voyages**, chacun étant défini par des heures de départ et d’arrivée pour chaque gare desservie. Un voyage ne s’arrête pas nécessairement dans toutes les gares de la ligne.

Les voyages sont programmés selon un **calendrier hebdomadaire**, avec possibilité de **dates d’exception** (jours fériés, ajouts ou suppressions). Tous les voyages d’une même ligne sont assurés par un **même type de train**.

La **réservation de billets** est effectuée par un voyageur, dont on garde le nom, prénom, adresse, numéro de téléphone et moyen de paiement (carte, espèces, chèque, etc.). Un billet peut comprendre plusieurs trajets, chacun défini par sa gare de départ, d’arrivée, sa durée, le numéro de train et de place.

Il est possible de souscrire une **assurance** pour pouvoir annuler ou modifier sans frais. Sans assurance, la modification est impossible et une pénalité de 20% est retenue en cas d’annulation.

Lors de la réservation, le système peut recommander des **hôtels**, **taxis** et **transports publics** proches de la gare d’arrivée.

Il existe deux types de voyageurs : les **occasionnels** et les **réguliers**, ces derniers disposant d’une **carte numérotée** et d’un **statut** (bronze, silver, gold, platine…).

---

## 🧱 Présentation de la modélisation

L’élément central de la modélisation est le **billet**, qui matérialise concrètement le voyage d’un **voyageur** sur un **train**, dans le cadre d’un **voyage** appartenant à une **ligne**. Toute la structure de données s’organise autour de ce lien.

Un **billet** est émis lors d’une **réservation**. Il contient un **trajet précis** composé d’une gare de départ, d’une gare d’arrivée, d’un numéro de **train** et d’une **place**. Il peut être **couvert par une assurance**, laquelle conditionne les droits d’annulation ou de modification.

Le billet est donc le point d’articulation entre :

- le **voyageur** qui achète une réservation;
- le **train** qui assure le déplacement;
- le **voyage** qui décrit les différentes lignes de train utilisées.

Les **voyages** sont organisés selon un **calendrier**. Ils s’inscrivent dans une **ligne** reliant plusieurs **gares**, sans obligation de s’arrêter à toutes.

Les **trains** utilisés pour ces voyages sont spécialisés en trois sous-types : **TGV**, **TER** et **INTERCITÉS**, chacun avec des attributs propres mais un lien similaire avec le billet.

Enfin, la **réservation** payée par le voyageur, en plus de contenir un ou plusieurs billets, peut proposer des **services complémentaires** : **hôtels**, **taxis** ou **transports publics**.