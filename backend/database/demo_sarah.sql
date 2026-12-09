-- =========================================
-- Creative Lupus+ : données de démo pour Sarah (soutenance)
-- =========================================
-- À exécuter dans pgAdmin (base creative_lupus), après les fichiers 01 à 14.
-- Le script peut être relancé autant de fois que nécessaire : il remet
-- toujours Sarah dans le même état propre.
--
-- Il touche UNIQUEMENT :
--   - les données de Sarah (sarah@test.com) ;
--   - le lien médecin ↔ Sarah (medecin@test.com) ;
--   - le profil du médecin s'il est vide (établissement, adresse, ville, position sur la carte).
-- Les messages de Sarah ne sont pas modifiés. Les autres comptes non plus.
--
-- Résultat :
--   - 14 jours de suivi (de J-14 à J-1). AUJOURD'HUI reste vide pour pouvoir
--     remplir le suivi en direct pendant la démo.
--     La douleur baisse : environ 6/10 la 1re semaine, environ 3/10 la 2e semaine
--     → « amélioration moyenne » positive sur l'accueil du médecin.
--     Pas de douleur ≥ 8 : la seule alerte sera celle créée en direct.
--   - 2 traitements prescrits par le médecin (rappels 08:00 et 20:00, et 08:00)
--   - 2 rendez-vous à venir
--   - 1 analyse prévue (bilan sanguin dans 2 jours, 08:00)
--   - 1 document (compte rendu)
--   - le médecin suit Sarah (suivi_medical + acces_dossier + demande acceptée)

BEGIN;

DO $$
DECLARE
    v_sarah   INT;
    v_medecin INT;
    v_t1      INT;
    v_t2      INT;
BEGIN
    -- 0. Retrouver les deux comptes
    SELECT id INTO v_sarah   FROM users WHERE email = 'sarah@test.com'   AND role = 'patient';
    SELECT id INTO v_medecin FROM users WHERE email = 'medecin@test.com' AND role = 'medecin';

    IF v_sarah IS NULL THEN
        RAISE EXCEPTION 'Compte sarah@test.com (patient) introuvable';
    END IF;
    IF v_medecin IS NULL THEN
        RAISE EXCEPTION 'Compte medecin@test.com (medecin) introuvable';
    END IF;

    -- Les lignes « patients » et « professionnels » doivent exister (clés étrangères)
    INSERT INTO patients (user_id) VALUES (v_sarah) ON CONFLICT (user_id) DO NOTHING;
    INSERT INTO professionnels (user_id) VALUES (v_medecin) ON CONFLICT (user_id) DO NOTHING;

    -- 1. Nettoyer les anciennes données de Sarah
    --    (les rappels et prises partent avec les traitements : ON DELETE CASCADE)
    DELETE FROM suivi_quotidien    WHERE patient_id = v_sarah;
    DELETE FROM symptomes          WHERE patient_id = v_sarah;
    DELETE FROM alertes            WHERE patient_id = v_sarah;
    DELETE FROM traitements        WHERE patient_id = v_sarah;
    DELETE FROM rendez_vous        WHERE patient_id = v_sarah;
    DELETE FROM analyses           WHERE patient_id = v_sarah;
    DELETE FROM documents_medicaux WHERE patient_id = v_sarah;

    -- Notifications du médecin qui pointaient vers les alertes / RDV supprimés
    DELETE FROM notifications
    WHERE user_id = v_medecin
      AND patient_id = v_sarah
      AND type IN ('alerte', 'rendez_vous');

    -- 1 bis. Profil du médecin (seulement s'il est vide : ne remplace pas ce qui a été saisi)
    UPDATE professionnels
    SET specialite    = COALESCE(specialite, 'Rhumatologue'),
        etablissement = 'Clinique Les Oliviers',
        adresse       = '45 chemin des Crêtes',
        ville         = 'Alger'
    WHERE user_id = v_medecin
      AND etablissement IS NULL;

    -- Position sur la carte « Trouver un pro » (l'app ne permet pas de la saisir) :
    -- celle de son établissement s'il est dans la liste, sinon le centre d'Alger.
    UPDATE professionnels p
    SET latitude  = COALESCE((SELECT e.latitude  FROM etablissements e WHERE e.nom = p.etablissement LIMIT 1), 36.753800),
        longitude = COALESCE((SELECT e.longitude FROM etablissements e WHERE e.nom = p.etablissement LIMIT 1), 3.058800)
    WHERE p.user_id = v_medecin
      AND p.latitude IS NULL;

    -- 2. Le médecin suit Sarah
    INSERT INTO suivi_medical (medecin_id, patient_id, date_debut)
    VALUES (v_medecin, v_sarah, CURRENT_DATE - 30)
    ON CONFLICT (medecin_id, patient_id) DO NOTHING;

    INSERT INTO acces_dossier (patient_id, professionnel_id)
    VALUES (v_sarah, v_medecin)
    ON CONFLICT (patient_id, professionnel_id) DO NOTHING;

    INSERT INTO demandes_suivi (medecin_id, patient_id, statut, date_reponse)
    VALUES (v_medecin, v_sarah, 'acceptee', CURRENT_TIMESTAMP)
    ON CONFLICT (medecin_id, patient_id) DO UPDATE
    SET statut = 'acceptee',
        date_reponse = COALESCE(demandes_suivi.date_reponse, CURRENT_TIMESTAMP);

    -- 3. 14 jours de suivi (J-14 → J-1)
    --    jour = nombre de jours avant aujourd'hui
    INSERT INTO suivi_quotidien (patient_id, date_suivi, douleur, fatigue, humeur, sommeil_heures, remarque, created_at)
    SELECT v_sarah, CURRENT_DATE - s.jour, s.douleur, s.fatigue, s.humeur, s.sommeil, s.remarque,
           (CURRENT_DATE - s.jour) + TIME '20:30'
    FROM (VALUES
        -- 1re semaine : poussée modérée
        (14, 6, 7, 4, 6.0, 'Douleurs aux poignets au réveil'),
        (13, 7, 8, 3, 5.5, 'Journée difficile, très fatiguée'),
        (12, 7, 7, 4, 6.0, NULL),
        (11, 6, 7, 4, 6.5, 'Un peu de fièvre le soir'),
        (10, 6, 6, 5, 7.0, NULL),
        ( 9, 5, 6, 5, 7.0, 'Plaques rouges sur les joues'),
        ( 8, 6, 6, 5, 6.5, NULL),
        -- 2e semaine : amélioration avec le traitement
        ( 7, 5, 5, 6, 7.0, 'Mieux depuis quelques jours'),
        ( 6, 4, 5, 6, 7.5, NULL),
        ( 5, 4, 4, 7, 7.5, 'Petite marche de 20 minutes'),
        ( 4, 3, 4, 7, 8.0, NULL),
        ( 3, 4, 5, 6, 7.0, 'Maux de tête l''après-midi'),
        ( 2, 3, 3, 7, 8.0, NULL),
        ( 1, 3, 3, 8, 8.0, 'Bonne journée')
    ) AS s(jour, douleur, fatigue, humeur, sommeil, remarque);

    -- Symptômes (mêmes noms que l'écran « Suivi du jour »)
    INSERT INTO symptomes (patient_id, nom, date_symptome)
    SELECT v_sarah, s.nom, (CURRENT_DATE - s.jour) + TIME '20:30'
    FROM (VALUES
        (14, 'Douleurs articulaires'), (14, 'Fatigue'),
        (13, 'Douleurs articulaires'), (13, 'Fatigue'),
        (12, 'Douleurs articulaires'), (12, 'Fatigue'),
        (11, 'Douleurs articulaires'), (11, 'Fièvre'),
        (10, 'Douleurs articulaires'), (10, 'Fatigue'),
        ( 9, 'Douleurs articulaires'), ( 9, 'Éruptions cutanées'),
        ( 8, 'Douleurs articulaires'), ( 8, 'Fatigue'),
        ( 7, 'Douleurs articulaires'),
        ( 6, 'Fatigue'),
        ( 5, 'Douleurs articulaires'),
        ( 3, 'Maux de tête'),
        ( 2, 'Douleurs articulaires')
    ) AS s(jour, nom);

    -- 4. Deux traitements prescrits par le médecin
    --    (même format que l'API : frequence = « N fois par jour » + heures de rappel)
    INSERT INTO traitements (patient_id, prescrit_par, nom_medicament, dosage, frequence, date_debut, date_fin)
    VALUES (v_sarah, v_medecin, 'Hydroxychloroquine (Plaquenil)', '200 mg', '2 fois par jour',
            CURRENT_DATE - 30, NULL)
    RETURNING id INTO v_t1;

    INSERT INTO rappels_medicament (traitement_id, heure)
    VALUES (v_t1, '08:00'), (v_t1, '20:00');

    INSERT INTO traitements (patient_id, prescrit_par, nom_medicament, dosage, frequence, date_debut, date_fin)
    VALUES (v_sarah, v_medecin, 'Prednisone (Cortancyl)', '5 mg', '1 fois par jour',
            CURRENT_DATE - 10, CURRENT_DATE + 20)
    RETURNING id INTO v_t2;

    INSERT INTO rappels_medicament (traitement_id, heure)
    VALUES (v_t2, '08:00');

    -- 5. Deux rendez-vous à venir avec le médecin
    INSERT INTO rendez_vous (patient_id, medecin_id, date_heure, lieu, motif, statut)
    VALUES
        (v_sarah, v_medecin, (CURRENT_DATE + 3)  + TIME '10:00',
         'Cabinet du médecin', 'Consultation de contrôle', 'planifie'),
        (v_sarah, v_medecin, (CURRENT_DATE + 21) + TIME '14:30',
         'Cabinet du médecin', 'Bilan après traitement', 'planifie');

    -- 5 bis. Une analyse prévue (Rappels → Analyses et agenda de Sarah)
    INSERT INTO analyses (patient_id, type_analyse, date_prevue, laboratoire, statut)
    VALUES (v_sarah, 'Bilan sanguin (NFS, CRP, anticorps anti-ADN)',
            (CURRENT_DATE + 2) + TIME '08:00', 'Laboratoire Analyses Plus', 'prevue');

    -- 6. Un document dans le dossier (pas de fichier : fichier_url facultatif, voir 07)
    INSERT INTO documents_medicaux (patient_id, titre, type_document, fichier_url, date_document)
    VALUES (v_sarah, 'Compte rendu de consultation', 'compte_rendu', NULL, CURRENT_DATE - 10);

    RAISE NOTICE 'Démo prête : Sarah (id %) suivie par le médecin (id %)', v_sarah, v_medecin;
END $$;

COMMIT;
