-- 01_init.sql : création de la base et des extensions (à lancer depuis la base postgres)
DROP DATABASE IF EXISTS texte;
CREATE DATABASE texte;
\c texte
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS unaccent;
-- unaccent() n'est pas IMMUTABLE : on l'enveloppe pour pouvoir l'utiliser dans un index
CREATE OR REPLACE FUNCTION norm(t text) RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE STRICT AS
$$ SELECT lower(public.unaccent('public.unaccent'::regdictionary, t)) $$;
\dx
