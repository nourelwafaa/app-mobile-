const express = require("express");
const router = express.Router();
const { verifierToken, autoriserRoles } = require("../middleware/authMiddleware");
const patientController = require("../controllers/patientController");
const suiviController = require("../controllers/suiviController");
const traitementController = require("../controllers/traitementController");
const agendaController = require("../controllers/agendaController");
const dossierController = require("../controllers/dossierController");
const messagesController = require("../controllers/messagesController");
const demandesController = require("../controllers/demandesController");
const lupiaController = require("../controllers/lupiaController");
const rechercheController = require("../controllers/rechercheController");
const { limiteLupia } = require("../middleware/lupiaLimiter");

// Toutes ces routes : connecté + rôle patient
router.use(verifierToken, autoriserRoles("patient"));

// Profil
router.get("/me", patientController.getMonProfil);
router.put("/me/infos", patientController.majInfos);

// Suivi du jour + statistiques
router.post("/me/suivi", suiviController.enregistrerSuivi);
router.get("/me/suivi/aujourdhui", suiviController.suiviDuJour);
router.get("/me/stats", suiviController.statistiques);

// Traitements + prises du jour (séance 3)
router.get("/me/traitements", traitementController.mesTraitements);
router.post("/me/traitements", traitementController.ajouterMonTraitement);
router.get("/me/prises/aujourdhui", traitementController.prisesDuJour);
router.post("/me/prises", traitementController.marquerPrise);

// Rendez-vous + analyses à venir (séance 4 ; créés par le médecin)
router.get("/me/rendez-vous", agendaController.mesRendezVous);
router.get("/me/analyses", agendaController.mesAnalyses);

// Dossier médical (séance 5 ; documents ajoutés par le médecin)
router.get("/me/documents", dossierController.mesDocuments);
router.get("/me/documents/:id/lien", dossierController.lienDocumentPatient);
router.get("/me/partages", dossierController.mesPartages);

// Messagerie avec les médecins qui me suivent (séance 7)
router.get("/me/medecins", messagesController.mesMedecins);
router.get("/me/messages/:medecinId", messagesController.messagesAvecMedecin);
router.post("/me/messages/:medecinId", messagesController.ecrireAuMedecin);

// Demandes de suivi des médecins : le patient accepte ou refuse (consentement)
router.get("/me/demandes", demandesController.mesDemandes);
router.put("/me/demandes/:id", demandesController.repondreDemande);

// Trouver un professionnel : médecins, pharmacies, cliniques, laboratoires
router.get("/me/recherche", rechercheController.rechercher);

// LupIA : assistante IA (service Python dans ai/)
router.post("/me/lupia/chat", limiteLupia, lupiaController.envoyerMessage);
router.get("/me/lupia/historique", lupiaController.historique);

module.exports = router;