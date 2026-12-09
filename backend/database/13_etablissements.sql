-- =========================================
-- Creative Lupus+ : Partie 13 : établissements pour « Trouver un professionnel »
-- =========================================
-- À exécuter une fois dans pgAdmin (base creative_lupus), après les fichiers 01 à 12.
-- Le script peut être relancé sans erreur :
--   - un établissement n'est ajouté qu'une fois (même nom + même ville) ;
--   - s'il existe déjà sans coordonnées GPS, elles sont ajoutées (pour la carte).
-- Données fictives pour la démo (coordonnées approximatives dans chaque ville).

CREATE TEMP TABLE demo_etablissements (
    nom VARCHAR(150), type VARCHAR(20), adresse VARCHAR(255), ville VARCHAR(100),
    telephone VARCHAR(20), horaires VARCHAR(150), latitude NUMERIC(9,6), longitude NUMERIC(9,6)
);

INSERT INTO demo_etablissements VALUES
    -- Pharmacies
    ('Pharmacie El Amel',         'pharmacie',   '12 rue Didouche Mourad',         'Alger',       '021631245', '08:00 - 20:00', 36.764200,  3.050100),
    ('Pharmacie Ennour',          'pharmacie',   '5 boulevard Mohamed V',          'Alger',       '021745602', '08:30 - 19:30', 36.768900,  3.054700),
    ('Pharmacie de la Gare',      'pharmacie',   '3 place du 1er Novembre',        'Oran',        '041392187', '24h/24',        35.702900, -0.649200),
    ('Pharmacie Es Salam',        'pharmacie',   '27 rue Larbi Ben M''hidi',       'Constantine', '031926540', '08:00 - 21:00', 36.365500,  6.612300),
    -- Cliniques
    ('Clinique Les Oliviers',     'clinique',    '45 chemin des Crêtes',           'Alger',       '021607733', '24h/24',        36.748100,  3.033600),
    ('Clinique El Fadjr',         'clinique',    '18 avenue de l''ALN',            'Oran',        '041285511', '24h/24',        35.691700, -0.641800),
    ('Clinique Ibn Sina',         'clinique',    '9 rue Abane Ramdane',            'Constantine', '031884206', '08:00 - 18:00', 36.359800,  6.604100),
    -- Laboratoires
    ('Laboratoire Analyses Plus', 'laboratoire', '22 rue Hassiba Ben Bouali',      'Alger',       '021659018', '07:30 - 17:00', 36.759600,  3.062900),
    ('Laboratoire El Hayat',      'laboratoire', '7 boulevard de l''Indépendance', 'Oran',        '041337462', '07:00 - 16:00', 35.697300, -0.633500),
    ('Laboratoire Central',       'laboratoire', '14 rue Belouizdad',              'Constantine', '031907315', '07:30 - 16:30', 36.370200,  6.618900);

-- 1. Ajouter les coordonnées aux établissements déjà présents
UPDATE etablissements e
SET latitude = d.latitude, longitude = d.longitude
FROM demo_etablissements d
WHERE e.nom = d.nom AND e.ville = d.ville
  AND e.latitude IS NULL;

-- 2. Ajouter les établissements manquants
INSERT INTO etablissements (nom, type, adresse, ville, telephone, horaires, latitude, longitude)
SELECT d.nom, d.type, d.adresse, d.ville, d.telephone, d.horaires, d.latitude, d.longitude
FROM demo_etablissements d
WHERE NOT EXISTS (
    SELECT 1 FROM etablissements x WHERE x.nom = d.nom AND x.ville = d.ville
);

DROP TABLE demo_etablissements;
