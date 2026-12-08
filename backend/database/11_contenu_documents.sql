-- =========================================
-- Creative Lupus+ : Partie 11 : texte des documents (compte rendu)
-- =========================================
-- À exécuter une fois dans pgAdmin (base creative_lupus), après les fichiers 01 à 10.
-- Le script peut être relancé sans erreur.

ALTER TABLE documents_medicaux
    ADD COLUMN IF NOT EXISTS contenu TEXT;