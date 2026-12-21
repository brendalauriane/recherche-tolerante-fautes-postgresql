-- 03_index.sql : index trigrammes (GiST : permet le tri par distance <-> donc le "plus proche")
\c texte
ALTER TABLE entite ADD COLUMN IF NOT EXISTS nom_ville_norm text
  GENERATED ALWAYS AS (norm(nom || ' ' || coalesce(ville, ''))) STORED;
CREATE INDEX IF NOT EXISTS idx_nom_gist      ON entite USING gist (nom_norm gist_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_nomville_gist ON entite USING gist (nom_ville_norm gist_trgm_ops);
-- index plein texte pour la comparaison
CREATE INDEX IF NOT EXISTS idx_nom_fts ON entite USING gin (to_tsvector('simple', nom_norm));
ANALYZE entite;
\di+
