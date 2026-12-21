-- =============================================================================
-- 01_init.sql : création de la base et des extensions
-- À lancer depuis la base « postgres » :  psql -U postgres -f scripts/01_init.sql
-- =============================================================================

-- On repart d'une base vide à chaque exécution, pour que le projet soit rejouable.
DROP DATABASE IF EXISTS texte;
CREATE DATABASE texte;

-- Connexion à la nouvelle base (commande psql).
\c texte

-- pg_trgm : similarité par trigrammes (morceaux de 3 lettres), opérateurs % et <->,
--           et classes d'index GiST / GIN pour les accélérer.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
-- unaccent : retire les accents (« Société » -> « Societe »).
CREATE EXTENSION IF NOT EXISTS unaccent;

-- Fonction de normalisation : minuscules + sans accents.
-- unaccent() n'est pas déclarée IMMUTABLE par PostgreSQL, donc elle est refusée
-- dans un index ou une colonne générée. On l'enveloppe dans une fonction IMMUTABLE
-- en précisant le dictionnaire, ce qui rend le résultat stable et indexable.
CREATE OR REPLACE FUNCTION norm(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT AS
$$ SELECT lower(public.unaccent('public.unaccent'::regdictionary, t)) $$;

-- Vérification : liste des extensions installées.
\dx
