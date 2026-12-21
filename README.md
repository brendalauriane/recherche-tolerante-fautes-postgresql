# Recherche tolérante aux fautes avec PostgreSQL (pg_trgm, tsvector)

Projet de groupe (4 étudiants), MSc Data Management (décembre 2026).

**Le problème :** retrouver la bonne entité dans un référentiel quand la saisie contient des fautes de frappe, des abréviations ou des accents manquants. Par exemple, la saisie `SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT` doit renvoyer la bonne société et son identifiant LEI.

**Le cas d'usage :** rapprocher 1 000 saisies bruitées d'un référentiel de 14 229 entités, chacune identifiée par son LEI (Legal Entity Identifier). La mesure de qualité est la part des saisies pour lesquelles la première proposition est le bon LEI.

## Résultats (PostgreSQL 16)

| Méthode | Bonne réponse en 1re position |
|---|---|
| M0 : égalité exacte | 7,7 % |
| M1 : égalité après normalisation (casse, accents) | 11,4 % |
| M2 : recherche plein texte (`tsvector`, mots exacts) | 22,0 % |
| M3 : trigrammes sur le nom (plus proche voisin, index GiST) | 88,1 % (dans les 5 premières : 96,4 %) |
| M4 : trigrammes, 20 candidats puis départage par le nom et la ville | **94,3 %** |

- **Seuil de confiance (M4) :** avec un score d'au moins 0,6, 536 saisies sont acceptées automatiquement et 99,1 % d'entre elles sont justes. Les autres peuvent être vérifiées à la main.
- **Effet de l'index GiST :** 1 000 saisies traitées en 2,6 s au lieu de 46,3 s sans index (5,6 ms par saisie au lieu de 50 ms). Les temps varient selon la machine.

## Points techniques

- **Trigrammes :** le texte est découpé en morceaux de 3 lettres. Une faute ne casse que quelques morceaux, donc la similarité reste élevée.
- **Normalisation :** `unaccent` n'est pas `IMMUTABLE` et ne peut pas servir dans un index. Elle est enveloppée dans une fonction `norm()` déclarée `IMMUTABLE`, dont le résultat est stocké dans une colonne générée.
- **GiST ou GIN :** GIN accélère le filtre de similarité (`%`), mais seul GiST sait trier par distance (`<->`), ce qui est nécessaire pour trouver « le plus proche ».
- **Plein texte :** il découpe en mots exacts. C'est parfait pour chercher des documents, mais inadapté aux fautes de frappe.
- **Homonymes :** 57 noms sont partagés par plusieurs entités. La ville présente dans la saisie permet de les départager (méthode M4).

## Rejouer le projet

1. Placer les fichiers de données dans `data/` (voir [data/LISEZMOI.md](data/LISEZMOI.md)).
2. Ouvrir un terminal dans le dossier du projet, puis lancer :

```
psql -U postgres -f scripts/01_init.sql          # base "texte", extensions, fonction norm()
psql -U postgres -f scripts/02_load.sql          # tables entite et requete, chargement des CSV
psql -U postgres -f scripts/03_index.sql         # colonnes normalisées, index GiST et GIN
psql -U postgres -f scripts/04_mesures.sql       # comparaison des 5 méthodes et du seuil (environ 15 s)
psql -U postgres -f scripts/05_index_vs_sans.sql # temps avec et sans index (environ 50 s)
psql -U postgres -f scripts/06_demo.sql          # requête de démonstration
```

Sous Windows, si `psql` n'est pas reconnu : `"C:\Program Files\PostgreSQL\<version>\bin\psql.exe"`.

## Contenu du dépôt

- `scripts/` : les 6 scripts SQL, de la création de la base aux mesures
- `data/` : emplacement des fichiers de données (non publiés)

## Outils

PostgreSQL 16, extensions `pg_trgm` et `unaccent`, index GiST et GIN, recherche plein texte.

## Équipe

Projet réalisé en groupe de 4 étudiants, dont Lauriane AGHOUKENG, MSc Data Management.
