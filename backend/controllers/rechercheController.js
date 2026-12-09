const db = require("../config/db");

// Écran « Trouver un professionnel » (patient) : onglets Médecins, Pharmacies, Cliniques, Labos
const TYPES = ["medecin", "pharmacie", "clinique", "laboratoire"];

// Texte de recherche -> motif ILIKE (les caractères % et _ sont cherchés tels quels)
function motif(q) {
    return `%${q.replace(/[\\%_]/g, (c) => "\\" + c)}%`;
}

// GET /api/patients/me/recherche?type=medecin|pharmacie|clinique|laboratoire&q=texte
// q (facultatif) : cherche dans le nom, la spécialité, l'établissement, l'adresse ou la ville.
// Chaque résultat a les mêmes champs ; ceux qui ne servent pas valent null.
exports.rechercher = async (req, res) => {
    const type = String(req.query.type || "medecin");
    const q = String(req.query.q || "").trim().slice(0, 100);

    if (!TYPES.includes(type)) {
        return res.status(400).json({ message: "Type invalide (medecin, pharmacie, clinique ou laboratoire)" });
    }

    try {
        let result;

        if (type === "medecin") {
            // Médecins inscrits. Pas d'email ni de téléphone personnel.
            // suit_patient = ce médecin me suit déjà (la messagerie est alors possible).
            result = await db.query(
                `SELECT u.id,
                        'medecin' AS type,
                        u.nom_complet AS nom,
                        p.specialite,
                        p.etablissement,
                        p.adresse,
                        p.ville,
                        p.latitude::float AS latitude,
                        p.longitude::float AS longitude,
                        NULL AS telephone,
                        NULL AS horaires,
                        EXISTS (
                            SELECT 1 FROM suivi_medical s
                            WHERE s.medecin_id = u.id AND s.patient_id = $1
                        ) AS suit_patient
                 FROM users u
                 JOIN professionnels p ON p.user_id = u.id
                 WHERE u.role = 'medecin'
                   AND ($2 = '' OR u.nom_complet ILIKE $3 OR p.specialite ILIKE $3
                        OR p.etablissement ILIKE $3 OR p.adresse ILIKE $3 OR p.ville ILIKE $3)
                 ORDER BY suit_patient DESC, u.nom_complet
                 LIMIT 50`,
                [req.user.id, q, motif(q)]
            );
        } else {
            result = await db.query(
                `SELECT id,
                        type,
                        nom,
                        NULL AS specialite,
                        NULL AS etablissement,
                        adresse,
                        ville,
                        latitude::float AS latitude,
                        longitude::float AS longitude,
                        telephone,
                        horaires,
                        FALSE AS suit_patient
                 FROM etablissements
                 WHERE type = $1
                   AND ($2 = '' OR nom ILIKE $3 OR adresse ILIKE $3 OR ville ILIKE $3)
                 ORDER BY ville, nom
                 LIMIT 50`,
                [type, q, motif(q)]
            );
        }

        res.json({ message: "Résultats de la recherche", resultats: result.rows });
    } catch (error) {
        console.error("Erreur recherche :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};
