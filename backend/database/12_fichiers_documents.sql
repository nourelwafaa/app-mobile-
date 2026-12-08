-- =========================================
-- Creative Lupus+ : Partie 12 : fichiers des documents
-- =========================================
-- À exécuter une fois dans pgAdmin (base creative_lupus), après les fichiers 01 à 11.
-- Le script peut être relancé sans erreur.
-- fichier_url (chemin dans backend/uploads/) existe déjà et est facultatif (07_documents.sql).

ALTER TABLE documents_medicaux
    ADD COLUMN IF NOT EXISTS fichier_nom VARCHAR(255),
    ADD COLUMN IF NOT EXISTS fichier_mime VARCHAR(100);