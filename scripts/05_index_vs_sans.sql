-- 05_index_vs_sans.sql : temps avec et sans index (1 saisie, puis les 1000)
\c texte
\timing on
\echo '--- AVEC index GiST'
EXPLAIN ANALYZE SELECT lei, nom FROM entite
ORDER BY nom_norm <-> norm('SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT') LIMIT 5;
SELECT count(*) FROM requete r
CROSS JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b;

\echo '--- SANS index (désactivé le temps de la transaction)'
BEGIN;
DROP INDEX idx_nom_gist;
EXPLAIN ANALYZE SELECT lei, nom FROM entite
ORDER BY nom_norm <-> norm('SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT') LIMIT 5;
SELECT count(*) FROM requete r
CROSS JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b;
ROLLBACK;   -- l'index est restauré
