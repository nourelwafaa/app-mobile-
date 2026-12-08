const express = require("express");
const router = express.Router();
const dossierController = require("../controllers/dossierController");

// Pas de verifierToken ici : le lien contient son propre jeton, valable 5 minutes
// (un navigateur ou une application PDF ne peut pas envoyer le header Authorization).
router.get("/:token", dossierController.telechargerFichier);

module.exports = router;