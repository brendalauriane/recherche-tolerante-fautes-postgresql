-- =============================================================================
-- 03_index.sql : colonnes normalisées et index
-- =============================================================================
\c texte

-- Nom + ville normalisés dans une seule colonne : sert à départager les homonymes
-- (même nom, villes différentes) quand la ville apparaît dans la saisie.
ALTER TABLE entite ADD COLUMN IF NOT EXISTS nom_ville_norm text
  GENERATED ALWAYS AS (norm(nom || ' ' || coalesce(ville, ''))) STORED;

-- Index trigrammes GiST : seul GiST sait trier par distance (opérateur <->),
-- ce qui permet de trouver rapidement « le plus proche » sans parcourir toute la table.
CREATE INDEX IF NOT EXISTS idx_nom_gist      ON entite USING gist (nom_norm gist_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_nomville_gist ON entite USING gist (nom_ville_norm gist_trgm_ops);

-- Index plein texte GIN, utilisé par la méthode M2 (comparaison avec les trigrammes).
-- Le dictionnaire 'simple' découpe en mots sans racinisation, adapté à des noms propres.
CREATE INDEX IF NOT EXISTS idx_nom_fts ON entite USING gin (to_tsvector('simple', nom_norm));

ANALYZE entite;

-- Vérification : liste des index et de leur taille.
\di+
