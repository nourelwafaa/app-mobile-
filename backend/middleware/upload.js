const multer = require("multer");
const path = require("path");
const crypto = require("crypto");
const fsp = require("fs/promises");

// Dossier où sont enregistrés les fichiers (ignoré par Git, jamais public)
const UPLOADS_DIR = path.join(__dirname, "..", "uploads");
const TAILLE_MAX = 10 * 1024 * 1024; // 10 Mo

// Le fichier reste en mémoire : on vérifie son contenu AVANT de l'écrire sur le disque
const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: TAILLE_MAX, files: 1, fields: 10 }
});

// Middleware : lit le champ « fichier » et renvoie un message clair en cas d'erreur
exports.recevoirFichier = (req, res, next) => {
    upload.single("fichier")(req, res, (err) => {
        if (!err) return next();
        if (err.code === "LIMIT_FILE_SIZE") {
            return res.status(400).json({ message: "Fichier trop volumineux (10 Mo maximum)" });
        }
        return res.status(400).json({ message: "Fichier invalide" });
    });
};

// Reconnaît le VRAI type d'après le contenu (pas d'après le nom ni le type envoyé par l'app)
// Renvoie { mime, ext } ou null si ce n'est ni un PDF, ni un PNG, ni un JPEG.
exports.detecterType = (buf) => {
    if (!buf || buf.length < 8) return null;
    if (buf.subarray(0, 5).toString("latin1") === "%PDF-") {
        return { mime: "application/pdf", ext: ".pdf" };
    }
    const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    if (png.every((octet, i) => buf[i] === octet)) {
        return { mime: "image/png", ext: ".png" };
    }
    if (buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) {
        return { mime: "image/jpeg", ext: ".jpg" };
    }
    return null;
};

// Écrit le fichier sous un nom aléatoire et renvoie ce nom
exports.enregistrerFichier = async (buf, ext) => {
    await fsp.mkdir(UPLOADS_DIR, { recursive: true });
    const nom = crypto.randomUUID() + ext;
    await fsp.writeFile(path.join(UPLOADS_DIR, nom), buf, { flag: "wx" });
    return nom;
};

// Supprime un fichier (sans erreur s'il n'existe pas)
exports.supprimerFichier = async (nom) => {
    try {
        await fsp.unlink(path.join(UPLOADS_DIR, path.basename(nom)));
    } catch (_) {
        /* déjà supprimé */
    }
};

exports.UPLOADS_DIR = UPLOADS_DIR;