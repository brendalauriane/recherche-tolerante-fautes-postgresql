-- =============================================================================
-- 02_load.sql : création des tables et chargement du jeu A
-- Les chemins des fichiers sont relatifs au dossier du projet :
-- lancer psql depuis le dossier qui contient scripts/ et data/.
-- =============================================================================
\c texte

DROP TABLE IF EXISTS entite, requete;

-- Le référentiel : une ligne par entité, identifiée par son LEI.
CREATE TABLE entite (lei text PRIMARY KEY, nom text, ville text, pays text);

-- Les saisies à rapprocher : le texte saisi (avec fautes) et le LEI attendu,
-- qui sert uniquement à mesurer si la méthode a trouvé la bonne entité.
CREATE TABLE requete (id serial PRIMARY KEY, saisie text, lei_attendu text);

-- Chargement des fichiers CSV (\copy lit le fichier côté client, sans droits superutilisateur).
\copy entite (lei, nom, ville, pays) FROM 'data/jeuA/lei_noms.csv' WITH (FORMAT csv, HEADER true)
\copy requete (saisie, lei_attendu) FROM 'data/jeuA/requetes_bruitees.csv' WITH (FORMAT csv, HEADER true)

-- Nom normalisé, calculé une fois au chargement et stocké (colonne générée).
-- C'est sur cette colonne que porteront les index et les comparaisons.
ALTER TABLE entite ADD COLUMN nom_norm text GENERATED ALWAYS AS (norm(nom)) STORED;

-- Mise à jour des statistiques pour que l'optimiseur choisisse de bons plans.
ANALYZE entite; ANALYZE requete;

-- Contrôle du chargement : nombre d'entités et de saisies.
SELECT (SELECT count(*) FROM entite) AS nb_entites, (SELECT count(*) FROM requete) AS nb_saisies;
