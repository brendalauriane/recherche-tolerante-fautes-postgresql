-- 04_mesures.sql : taux de bonnes réponses au rang 1 sur les 1000 saisies bruitées
-- (part des saisies pour lesquelles la 1re proposition est le LEI attendu)
\c texte
\timing on

\echo '--- M0 : égalité exacte'
SELECT round(100.0 * count(*) FILTER (WHERE EXISTS (
         SELECT 1 FROM entite e WHERE e.nom = r.saisie AND e.lei = r.lei_attendu)) / count(*), 1) AS rang1_pct
FROM requete r;

\echo '--- M1 : égalité après normalisation (minuscules, sans accents)'
SELECT round(100.0 * count(*) FILTER (WHERE EXISTS (
         SELECT 1 FROM entite e WHERE e.nom_norm = norm(r.saisie) AND e.lei = r.lei_attendu)) / count(*), 1) AS rang1_pct
FROM requete r;

\echo '--- M2 : plein texte (tsvector / tsquery, tous les mots doivent être présents)'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct,
       count(b.lei) AS saisies_avec_reponse
FROM requete r
LEFT JOIN LATERAL (
  SELECT lei FROM entite
  WHERE to_tsvector('simple', nom_norm) @@ plainto_tsquery('simple', norm(r.saisie))
  ORDER BY ts_rank(to_tsvector('simple', nom_norm), plainto_tsquery('simple', norm(r.saisie))) DESC
  LIMIT 1) b ON true;

\echo '--- M3 : trigrammes sur le nom (plus proche voisin, index GiST)'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct
FROM requete r
LEFT JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b ON true;

\echo '--- M3 bis : bonne réponse dans les 5 premières propositions'
SELECT round(100.0 * count(*) FILTER (WHERE r.lei_attendu = ANY (b.l)) / count(*), 1) AS top5_pct
FROM requete r
LEFT JOIN LATERAL (SELECT array_agg(lei) l FROM
  (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 5) x) b ON true;

\echo '--- M4 : trigrammes en 2 temps : 20 candidats par le nom, départage par nom + ville'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct
FROM requete r
LEFT JOIN LATERAL (
  SELECT lei FROM (SELECT lei, nom_norm, nom_ville_norm FROM entite
                   ORDER BY nom_norm <-> norm(r.saisie) LIMIT 20) c
  ORDER BY similarity(c.nom_norm, norm(r.saisie)) + similarity(c.nom_ville_norm, norm(r.saisie)) DESC
  LIMIT 1) b ON true;

\echo '--- Seuil de confiance (méthode M4) : précision selon le score minimal accepté'
CREATE TEMP TABLE res AS
SELECT r.lei_attendu, b.lei, b.score FROM requete r
CROSS JOIN LATERAL (
  SELECT lei, (similarity(c.nom_norm, norm(r.saisie)) + similarity(c.nom_ville_norm, norm(r.saisie))) / 2 AS score
  FROM (SELECT lei, nom_norm, nom_ville_norm FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 20) c
  ORDER BY score DESC LIMIT 1) b;
SELECT s AS seuil, count(*) FILTER (WHERE score >= s) AS acceptes,
       round(100.0 * count(*) FILTER (WHERE score >= s AND lei = lei_attendu)
             / nullif(count(*) FILTER (WHERE score >= s), 0), 1) AS precision_pct
FROM res, (VALUES (0.3), (0.4), (0.5), (0.6), (0.7)) v(s)
GROUP BY s ORDER BY s;
