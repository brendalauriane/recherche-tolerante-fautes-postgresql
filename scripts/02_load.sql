-- 02_load.sql : chargement du jeu A (chemins relatifs au dossier du projet)
\c texte
DROP TABLE IF EXISTS entite, requete;
CREATE TABLE entite (lei text PRIMARY KEY, nom text, ville text, pays text);
CREATE TABLE requete (id serial PRIMARY KEY, saisie text, lei_attendu text);
\copy entite (lei, nom, ville, pays) FROM 'data/jeuA/lei_noms.csv' WITH (FORMAT csv, HEADER true)
\copy requete (saisie, lei_attendu) FROM 'data/jeuA/requetes_bruitees.csv' WITH (FORMAT csv, HEADER true)
ALTER TABLE entite ADD COLUMN nom_norm text GENERATED ALWAYS AS (norm(nom)) STORED;
ANALYZE entite; ANALYZE requete;
SELECT (SELECT count(*) FROM entite) AS nb_entites, (SELECT count(*) FROM requete) AS nb_saisies;
