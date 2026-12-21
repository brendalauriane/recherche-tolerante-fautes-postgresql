-- =============================================================================
-- 05_index_vs_sans.sql : effet de l'index GiST sur le temps de réponse
-- On mesure la même recherche avec puis sans index, pour une saisie et pour les 1 000.
-- =============================================================================
\c texte
\timing on

-- AVEC index : EXPLAIN ANALYZE montre le plan (« Index Scan using idx_nom_gist »)
-- et le temps réel d'exécution.
\echo '--- AVEC index GiST'
EXPLAIN ANALYZE SELECT lei, nom FROM entite
ORDER BY nom_norm <-> norm('SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT') LIMIT 5;

-- Les 1 000 saisies, chacune avec son plus proche voisin.
SELECT count(*) FROM requete r
CROSS JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b;

-- SANS index : on le supprime dans une transaction, puis on annule (ROLLBACK).
-- PostgreSQL doit alors calculer la distance pour toutes les entités et trier.
\echo '--- SANS index (désactivé le temps de la transaction)'
BEGIN;
DROP INDEX idx_nom_gist;
EXPLAIN ANALYZE SELECT lei, nom FROM entite
ORDER BY nom_norm <-> norm('SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT') LIMIT 5;
SELECT count(*) FROM requete r
CROSS JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b;
ROLLBACK;   -- l'index est restauré, la base reste dans son état d'origine
