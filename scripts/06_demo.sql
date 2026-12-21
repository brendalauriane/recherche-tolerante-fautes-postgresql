-- =============================================================================
-- 06_demo.sql : requête de démonstration
-- Une saisie avec des fautes -> les 5 entités les plus proches, avec leur score.
-- =============================================================================
\c texte

-- Saisie à rechercher (variable psql) : « ENTREPTOS » et « DUMOhT » contiennent des fautes.
\set saisie 'SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT'

SELECT lei, nom, ville,
       round(similarity(nom_norm, norm(:'saisie'))::numeric, 2) AS score  -- 1 = identique, 0 = rien en commun
FROM entite
ORDER BY nom_norm <-> norm(:'saisie')   -- du plus proche au moins proche (index GiST)
LIMIT 5;
