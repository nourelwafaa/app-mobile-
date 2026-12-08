const jwt = require("jsonwebtoken");
const path = require("path");
const db = require("../config/db");
const {
    UPLOADS_DIR,
    detecterType,
    enregistrerFichier,
    supprimerFichier
} = require("../middleware/upload");

// Dossier médical : le médecin ajoute les documents (avec un fichier), le patient les consulte.
// Le fichier est enregistré dans backend/uploads/ et n'est jamais servi publiquement :
// on obtient d'abord un lien temporaire (5 minutes) après vérification des droits.

// Types acceptés (mêmes valeurs que la base)
const TYPES_DOCUMENT = ["ordonnance", "analyse", "compte_rendu", "imagerie", "autre"];

// Colonnes renvoyées pour un document (le chemin du fichier n'est jamais renvoyé)
const COLONNES_DOCUMENT = `
    d.id,
    d.titre,
    d.type_document,
    d.date_document,
    (d.fichier_url IS NOT NULL) AS a_fichier,
    d.fichier_nom,
    d.fichier_mime,
    d.contenu`;

// ---------- Routes patient ----------

// GET /api/patients/me/documents : écran « Dossier médical », du plus récent au plus ancien
exports.mesDocuments = async (req, res) => {
    try {
        const result = await db.query(
            `SELECT ${COLONNES_DOCUMENT}
             FROM documents_medicaux d
             WHERE d.patient_id = $1
             ORDER BY d.date_document DESC, d.id DESC`,
            [req.user.id]
        );
        res.json({ message: "Documents du dossier", documents: result.rows });
    } catch (error) {
        console.error("Erreur documents patient :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// GET /api/patients/me/partages : section « Partagé avec » (médecins qui ont accès au dossier)
exports.mesPartages = async (req, res) => {
    try {
        const result = await db.query(
            `SELECT a.professionnel_id AS medecin_id,
                    u.nom_complet AS medecin_nom,
                    p.specialite AS medecin_specialite,
                    to_char(a.date_autorisation, 'YYYY-MM-DD') AS date_autorisation
             FROM acces_dossier a
             JOIN users u ON u.id = a.professionnel_id
             LEFT JOIN professionnels p ON p.user_id = a.professionnel_id
             WHERE a.patient_id = $1
             ORDER BY u.nom_complet`,
            [req.user.id]
        );
        res.json({ message: "Dossier partagé avec", partages: result.rows });
    } catch (error) {
        console.error("Erreur partages :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// ---------- Liens temporaires et téléchargement ----------

// Secret propre aux liens de fichiers : un jeton de connexion ne peut pas servir de lien
function secretFichier() {
    return `${process.env.JWT_SECRET}:fichier`;
}

// Lien valable 5 minutes, à ajouter à l'adresse de l'API (…/api + chemin)
function creerLien(documentId) {
    const token = jwt.sign({ d: documentId }, secretFichier(), { expiresIn: "5m" });
    return `/fichiers/${token}`;
}

// Lit :id dans l'URL. Renvoie l'id, ou null après avoir répondu 400.
function lireDocumentId(req, res) {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) {
        res.status(400).json({ message: "Identifiant de document invalide" });
        return null;
    }
    return id;
}

// GET /api/patients/me/documents/:id/lien : lien temporaire vers le fichier d'un de MES documents
exports.lienDocumentPatient = async (req, res) => {
    const id = lireDocumentId(req, res);
    if (id === null) return;

    try {
        const result = await db.query(
            `SELECT d.id FROM documents_medicaux d
             WHERE d.id = $1 AND d.patient_id = $2 AND d.fichier_url IS NOT NULL`,
            [id, req.user.id]
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ message: "Fichier introuvable" });
        }
        res.json({ message: "Lien du fichier", chemin: creerLien(id), expire_en_secondes: 300 });
    } catch (error) {
        console.error("Erreur lien fichier (patient) :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// GET /api/medecin/documents/:id/lien : lien temporaire, seulement si le patient a partagé son dossier
exports.lienDocumentMedecin = async (req, res) => {
    const id = lireDocumentId(req, res);
    if (id === null) return;

    try {
        const result = await db.query(
            `SELECT d.id
             FROM documents_medicaux d
             JOIN acces_dossier a
               ON a.patient_id = d.patient_id AND a.professionnel_id = $2
             WHERE d.id = $1 AND d.fichier_url IS NOT NULL`,
            [id, req.user.id]
        );
        if (result.rows.length === 0) {
            return res.status(404).json({ message: "Fichier introuvable ou dossier non partagé avec vous" });
        }
        res.json({ message: "Lien du fichier", chemin: creerLien(id), expire_en_secondes: 300 });
    } catch (error) {
        console.error("Erreur lien fichier (médecin) :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// GET /api/fichiers/:token : envoie le fichier si le lien est valide (route sans connexion)
exports.telechargerFichier = async (req, res) => {
    let payload;
    try {
        payload = jwt.verify(req.params.token, secretFichier());
    } catch (error) {
        return res.status(401).json({ message: "Lien expiré ou invalide" });
    }

    try {
        const result = await db.query(
            `SELECT fichier_url, fichier_nom, fichier_mime
             FROM documents_medicaux
             WHERE id = $1 AND fichier_url IS NOT NULL`,
            [Number(payload.d)]
        );
        const f = result.rows[0];
        if (!f) return res.status(404).json({ message: "Fichier introuvable" });

        // path.basename : on ne sort jamais du dossier uploads
        const nomStocke = path.basename(f.fichier_url);
        const nomAffiche = (f.fichier_nom || nomStocke).replace(/[\r\n"]/g, "");

        res.set({
            "Content-Type": f.fichier_mime || "application/octet-stream",
            "Content-Disposition": `inline; filename*=UTF-8''${encodeURIComponent(nomAffiche)}`,
            "X-Content-Type-Options": "nosniff",
            "Cache-Control": "private, no-store"
        });
        res.sendFile(nomStocke, { root: UPLOADS_DIR, cacheControl: false }, (err) => {
            if (err && !res.headersSent) {
                res.status(404).json({ message: "Fichier introuvable" });
            }
        });
    } catch (error) {
        console.error("Erreur téléchargement fichier :", error.message);
        if (!res.headersSent) res.status(500).json({ message: "Erreur serveur" });
    }
};

// ---------- Routes médecin ----------

// Vérifie qu'une date est au format "AAAA-MM-JJ" et existe (pas de 2026-02-31)
function dateValide(v) {
    if (typeof v !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(v)) return false;
    const d = new Date(`${v}T00:00:00Z`);
    return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === v;
}

// Lit :patientId dans l'URL. Renvoie l'id, ou null après avoir répondu 400.
function lirePatientId(req, res) {
    const patientId = Number(req.params.patientId);
    if (!Number.isInteger(patientId) || patientId <= 0) {
        res.status(400).json({ message: "Identifiant de patient invalide" });
        return null;
    }
    return patientId;
}

// Nom du fichier tel qu'affiché : sans chemin, sans caractères de contrôle, accents corrigés
function nomAffichable(brut) {
    let nom = path.basename(String(brut || "document").replace(/\\/g, "/"));
    // Certains envois arrivent en latin1 : on tente de relire en UTF-8
    const converti = Buffer.from(nom, "latin1").toString("utf8");
    if (!converti.includes("\uFFFD")) nom = converti;
    nom = nom.replace(/[\u0000-\u001f<>:"|?*]/g, "").trim();
    return (nom || "document").slice(0, 150);
}

// GET /api/medecin/patients/:patientId/documents : onglet « Documents » de la fiche patient
// Le patient doit avoir partagé son dossier avec ce médecin (acces_dossier).
exports.documentsPatient = async (req, res) => {
    const patientId = lirePatientId(req, res);
    if (patientId === null) return;

    try {
        const acces = await db.query(
            "SELECT 1 FROM acces_dossier WHERE patient_id = $1 AND professionnel_id = $2",
            [patientId, req.user.id]
        );
        if (acces.rows.length === 0) {
            return res.status(404).json({ message: "Dossier introuvable ou non partagé avec vous" });
        }

        const result = await db.query(
            `SELECT ${COLONNES_DOCUMENT}
             FROM documents_medicaux d
             WHERE d.patient_id = $1
             ORDER BY d.date_document DESC, d.id DESC`,
            [patientId]
        );
        res.json({ message: "Documents du dossier", documents: result.rows });
    } catch (error) {
        console.error("Erreur documents (médecin) :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// POST /api/medecin/patients/:patientId/documents : écran « Nouveau document »
// Envoi en multipart/form-data : champ « fichier » (obligatoire) + titre, type_document,
// date_document?, contenu? (notes). Seulement pour un patient suivi.
exports.ajouterDocument = async (req, res) => {
    const patientId = lirePatientId(req, res);
    if (patientId === null) return;

    const { titre, type_document, date_document, contenu } = req.body || {};
    const t = typeof titre === "string" ? titre.trim() : "";
    if (!t) return res.status(400).json({ message: "Le titre est obligatoire" });
    if (t.length > 150) return res.status(400).json({ message: "Titre trop long (150 caractères max)" });
    if (!TYPES_DOCUMENT.includes(type_document)) {
        return res.status(400).json({
            message: "Type invalide (ordonnance, analyse, compte_rendu, imagerie ou autre)"
        });
    }
    const avecDate = date_document !== undefined && date_document !== null && date_document !== "";
    if (avecDate && !dateValide(date_document)) {
        return res.status(400).json({ message: "Date invalide (format AAAA-MM-JJ)" });
    }

    // Notes : facultatives
    const texte = typeof contenu === "string" ? contenu.trim() : "";
    if (texte.length > 10000) {
        return res.status(400).json({ message: "Texte trop long (10 000 caractères max)" });
    }

    // Fichier : obligatoire, PDF / PNG / JPEG reconnus d'après leur contenu
    if (!req.file) return res.status(400).json({ message: "Le fichier est obligatoire" });
    const type = detecterType(req.file.buffer);
    if (!type) return res.status(400).json({ message: "Format non accepté (PDF, JPG ou PNG)" });

    let nomStocke = null;
    try {
        const suivi = await db.query(
            "SELECT 1 FROM suivi_medical WHERE medecin_id = $1 AND patient_id = $2",
            [req.user.id, patientId]
        );
        if (suivi.rows.length === 0) {
            return res.status(404).json({ message: "Patient introuvable parmi vos patients" });
        }

        nomStocke = await enregistrerFichier(req.file.buffer, type.ext);

        const result = await db.query(
            `INSERT INTO documents_medicaux AS d
                 (patient_id, titre, type_document, date_document, contenu,
                  fichier_url, fichier_nom, fichier_mime)
             VALUES ($1, $2, $3, COALESCE($4::date, CURRENT_DATE), $5, $6, $7, $8)
             RETURNING ${COLONNES_DOCUMENT}`,
            [
                patientId,
                t,
                type_document,
                avecDate ? date_document : null,
                texte || null,
                `uploads/${nomStocke}`,
                nomAffichable(req.file.originalname),
                type.mime
            ]
        );
        res.status(201).json({ message: "Document ajouté", document: result.rows[0] });
    } catch (error) {
        // Si l'enregistrement en base échoue, on ne garde pas le fichier orphelin
        if (nomStocke) await supprimerFichier(nomStocke);
        console.error("Erreur ajout document :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};