-- 06_demo.sql : la requête de démonstration (une saisie fautive -> 5 propositions classées)
\c texte
\set saisie 'SCI DES ENTREPTOS PAPIERS CARTONS DUMOhT'
SELECT lei, nom, ville,
       round(similarity(nom_norm, norm(:'saisie'))::numeric, 2) AS score
FROM entite
ORDER BY nom_norm <-> norm(:'saisie')
LIMIT 5;
