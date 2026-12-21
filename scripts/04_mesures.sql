-- =============================================================================
-- 04_mesures.sql : comparaison de 5 méthodes de rapprochement
-- Indicateur : taux de bonnes réponses au rang 1, c'est-à-dire la part des
-- 1 000 saisies pour lesquelles la 1re proposition est le LEI attendu.
-- =============================================================================
\c texte
\timing on

-- M0 : la saisie doit être exactement égale au nom du référentiel.
-- Sert de point de départ : la moindre faute ou différence de casse fait échouer.
\echo '--- M0 : égalité exacte'
SELECT round(100.0 * count(*) FILTER (WHERE EXISTS (
         SELECT 1 FROM entite e WHERE e.nom = r.saisie AND e.lei = r.lei_attendu)) / count(*), 1) AS rang1_pct
FROM requete r;

-- M1 : même comparaison, mais sur les textes normalisés (minuscules, sans accents).
-- Corrige la casse et les accents, pas les fautes de frappe.
\echo '--- M1 : égalité après normalisation (minuscules, sans accents)'
SELECT round(100.0 * count(*) FILTER (WHERE EXISTS (
         SELECT 1 FROM entite e WHERE e.nom_norm = norm(r.saisie) AND e.lei = r.lei_attendu)) / count(*), 1) AS rang1_pct
FROM requete r;

-- M2 : recherche plein texte. Tous les mots de la saisie doivent être présents
-- dans le nom ; les résultats sont classés par pertinence (ts_rank).
-- Un mot mal orthographié n'est pas trouvé : la méthode reste fragile aux fautes.
\echo '--- M2 : plein texte (tsvector / tsquery, tous les mots doivent être présents)'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct,
       count(b.lei) AS saisies_avec_reponse
FROM requete r
LEFT JOIN LATERAL (                       -- pour chaque saisie, la meilleure entité
  SELECT lei FROM entite
  WHERE to_tsvector('simple', nom_norm) @@ plainto_tsquery('simple', norm(r.saisie))
  ORDER BY ts_rank(to_tsvector('simple', nom_norm), plainto_tsquery('simple', norm(r.saisie))) DESC
  LIMIT 1) b ON true;

-- M3 : trigrammes. L'opérateur <-> donne une distance (1 - similarité) :
-- on prend l'entité la plus proche, trouvée rapidement grâce à l'index GiST.
\echo '--- M3 : trigrammes sur le nom (plus proche voisin, index GiST)'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct
FROM requete r
LEFT JOIN LATERAL (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 1) b ON true;

-- M3 bis : la bonne entité figure-t-elle parmi les 5 plus proches ?
-- Utile si l'application propose une liste de choix à l'utilisateur.
\echo '--- M3 bis : bonne réponse dans les 5 premières propositions'
SELECT round(100.0 * count(*) FILTER (WHERE r.lei_attendu = ANY (b.l)) / count(*), 1) AS top5_pct
FROM requete r
LEFT JOIN LATERAL (SELECT array_agg(lei) l FROM
  (SELECT lei FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 5) x) b ON true;

-- M4 : deux temps. 1) les 20 entités au nom le plus proche (rapide, index GiST) ;
-- 2) parmi elles, on reclasse avec la somme des similarités sur le nom et sur
-- « nom + ville », ce qui départage les homonymes quand la ville est saisie.
\echo '--- M4 : trigrammes en 2 temps : 20 candidats par le nom, départage par nom + ville'
SELECT round(100.0 * count(*) FILTER (WHERE b.lei = r.lei_attendu) / count(*), 1) AS rang1_pct
FROM requete r
LEFT JOIN LATERAL (
  SELECT lei FROM (SELECT lei, nom_norm, nom_ville_norm FROM entite
                   ORDER BY nom_norm <-> norm(r.saisie) LIMIT 20) c
  ORDER BY similarity(c.nom_norm, norm(r.saisie)) + similarity(c.nom_ville_norm, norm(r.saisie)) DESC
  LIMIT 1) b ON true;

-- Seuil de confiance : on calcule pour chaque saisie le score de la réponse M4
-- (moyenne des deux similarités, entre 0 et 1), puis, pour plusieurs seuils,
-- combien de réponses seraient acceptées automatiquement et quelle part est juste.
\echo '--- Seuil de confiance (méthode M4) : précision selon le score minimal accepté'
CREATE TEMP TABLE res AS
SELECT r.lei_attendu, b.lei, b.score FROM requete r
CROSS JOIN LATERAL (
  SELECT lei, (similarity(c.nom_norm, norm(r.saisie)) + similarity(c.nom_ville_norm, norm(r.saisie))) / 2 AS score
  FROM (SELECT lei, nom_norm, nom_ville_norm FROM entite ORDER BY nom_norm <-> norm(r.saisie) LIMIT 20) c
  ORDER BY score DESC LIMIT 1) b;

SELECT s AS seuil,
       count(*) FILTER (WHERE score >= s) AS acceptes,               -- réponses acceptées
       round(100.0 * count(*) FILTER (WHERE score >= s AND lei = lei_attendu)
             / nullif(count(*) FILTER (WHERE score >= s), 0), 1) AS precision_pct  -- part de justes
FROM res, (VALUES (0.3), (0.4), (0.5), (0.6), (0.7)) v(s)
GROUP BY s ORDER BY s;
