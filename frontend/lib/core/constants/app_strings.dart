// All the French texts of the app in one place.
class AppStrings {
  // General
  static const String appName = 'Lupus+';
  static const String espaceMedecin = 'Espace médecin';
  static const String bientotDisponible = 'Bientôt disponible';

  // Home page: header
  static const String bonjour = 'Bonjour';
  static const String apercu = 'Voici un aperçu de vos patients';

  // Home page: counters
  static const String patientsSuivis = 'Patients suivis';
  // Double quotes because the text contains an apostrophe.
  static const String alertesAujourdhui = "Alertes aujourd'hui";
  static const String rendezVousAVenir = 'Rendez-vous à venir';
  static const String ameliorationMoyenne = 'Amélioration moyenne';

  // Home page: recent patients
  static const String mesPatientsRecents = 'Mes patients récents';
  static const String voirTout = 'Voir tout';
  static const String derniereActivite = 'Dernière activité';

  // Bottom bar
  static const String navAccueil = 'Accueil';
  static const String navPatients = 'Patients';
  static const String navAgenda = 'Agenda';
  static const String navProfil = 'Profil';

    // Dates
  static const String aujourdhui = "Aujourd'hui";
  static const String hier = 'Hier';

    // Errors
  static const String erreurChargement = 'Impossible de charger les données';

    // Profile page
  static const String monProfil = 'Mon profil';
  static const String roleMedecin = 'Médecin';
  static const String specialite = 'Spécialité';
  static const String etablissement = 'Établissement';
  static const String adresse = 'Adresse';
  static const String email = 'Email';
  static const String telephone = 'Téléphone';
  static const String nonRenseigne = 'Non renseigné';
  static const String modifierProfil = 'Modifier mon profil';
  static const String seDeconnecter = 'Se déconnecter';

  // Logout popup
  static const String deconnexionMessage = 'Voulez-vous vous déconnecter ?';
  static const String annuler = 'Annuler';

  // Edit profile page
  static const String nomComplet = 'Nom complet';
  static const String ville = 'Ville';
  static const String enregistrer = 'Enregistrer';
  static const String champObligatoire = 'Ce champ est obligatoire';
  static const String numeroInvalide = 'Numéro invalide';
  // Double quotes because of the apostrophe.
  static const String emailNonModifiable = "L'email ne peut pas être modifié";
  static const String profilMisAJour = 'Profil mis à jour';

  // Agenda
  static const String nouveauRendezVous = '+ Nouveau rendez-vous';
  static const String rendezVous = 'rendez-vous';
  static const String aucunRdv = 'Aucun rendez-vous ce jour';
  static const String statutPlanifie = 'Planifié';
  static const String statutTermine = 'Terminé';
  static const String statutAnnule = 'Annulé';
  static const String marquerTermine = 'Marquer comme terminé';
  static const String annulerRdv = 'Annuler le rendez-vous';
  static const String rdvAjoute = 'Rendez-vous ajouté';

  // New appointment page
  static const String nouveauRdvTitre = 'Nouveau rendez-vous';
  static const String patient = 'Patient';
  static const String date = 'Date';
  static const String heure = 'Heure';
  static const String lieu = 'Lieu';
  static const String motif = 'Motif';
  static const String ajouter = 'Ajouter';

  // New lab test page (« Prescrire une analyse »)
  static const String typeAnalyse = "Type d'analyse";
  static const String laboratoire = 'Laboratoire (optionnel)';
  static const String prescrire = 'Prescrire';
  static const String analyseAjoutee = 'Analyse prescrite';

  // Patients list
  static const String mesPatients = 'Mes patients';
  static const String rechercherPatient = 'Rechercher un patient';
  static const String filtreTous = 'Tous';
  static const String filtreAlerte = 'Avec alerte';
  static const String filtreRdvSemaine = 'RDV cette semaine';
  static const String alerte = 'Alerte';
  static const String suiviDuJour = 'Suivi du jour';
  static const String groupe = 'Groupe';
  static const String ans = 'ans';
  static const String aucunPatient = 'Aucun patient trouvé';

  // Patient file
  static const String fichePatient = 'Fiche patient';
  static const String ongletSuivi = 'Suivi';
  static const String ongletTraitements = 'Traitements';
  static const String ongletDocuments = 'Documents';
  static const String douleur7Jours = 'Douleur · 7 derniers jours';
  static const String aucuneDonnee = 'Aucune donnée';
  static const String foisParJour = 'fois / jour';
  static const String aucunTraitement = 'Aucun traitement';
  static const String aucunDocument = 'Aucun document';
  static const String message = 'Message';
  static const String planifierRdv = 'Planifier un RDV';
  static const String ajouterMedicament = 'Ajouter un médicament';
  static const String ajouterDocument = 'Ajouter un document';
  static const String tout = 'Tout';

  // New medication / new document
  static const String nouveauMedicamentTitre = 'Nouveau médicament';
  static const String nomMedicament = 'Nom du médicament';
  static const String dosage = 'Dosage';
  static const String foisParJourLabel = 'Fois par jour';
  static const String dateDebut = 'Date de début';
  static const String dateFin = 'Date de fin (optionnel)';
  static const String finAvantDebut = 'La date de fin doit être après le début';
  static const String medicamentAjoute = 'Médicament ajouté';
  static const String nouveauDocumentTitre = 'Nouveau document';
  static const String titreDocument = 'Titre';
  static const String typeDocument = 'Type';
  static const String documentAjoute = 'Document ajouté';

  // Messages
  static const String messages = 'Messages';
  static const String rechercherConversation = 'Rechercher une conversation';
  static const String uniquementPatientsSuivis = 'Uniquement avec vos patients suivis';
  static const String uniquementMesMedecins = 'Uniquement avec les médecins qui vous suivent';
  static const String ecrireSeulementMedecinSuivi =
      "Vous ne pouvez écrire qu'à un médecin qui vous suit (icône Messages de l'accueil)";
  static const String aucuneConversation = 'Aucune conversation';
  static const String vous = 'Vous';
  static const String fiche = 'Fiche';
  static const String ecrivezMessage = 'Écrivez votre message…';
  static const String aucunMessage = 'Aucun message, écrivez le premier';
  static const String patienteSuivie = 'patiente suivie';
  static const String patientSuivi = 'patient suivi';

  // Quick actions
  static const String queFaire = 'Que voulez-vous faire ?';
  static const String actionsRapides = 'Actions rapides';
  static const String actionAjouterPatient = 'Ajouter un patient';
  static const String actionAjouterPatientSous = 'Par son email ou son téléphone';
  static const String actionRdvSous = 'Planifier une consultation';
  static const String actionPrescrire = 'Prescrire un traitement';
  static const String actionPrescrireSous = 'Ajouter un médicament à un patient';
  static const String actionAnalyse = 'Prescrire une analyse';
  static const String actionAnalyseSous = 'Prise de sang, bilan… à faire au laboratoire';
  static const String actionCompteRendu = 'Ajouter un compte rendu';
  // Double quotes because of the apostrophe.
  static const String actionCompteRenduSous = "Dans le dossier d'un patient";
  static const String actionMessage = 'Envoyer un message';
  static const String actionMessageSous = "À l'un de vos patients";

  // Add a patient
  static const String emailOuTelephone = 'Email ou téléphone';
  static const String rechercher = 'Rechercher';
  static const String ajouterAMesPatients = 'Envoyer une demande de suivi';
  static const String patientAjoute = 'Demande envoyée au patient';
  static const String demandeEnAttente =
      'Demande envoyée : en attente de la réponse du patient';
  static const String infoConsentement =
      "Le patient doit accepter votre demande avant que vous puissiez voir son dossier.";
  static const String patientIntrouvable = 'Aucun patient trouvé avec cet email ou ce numéro';
  static const String dejaDansListe = 'Ce patient est déjà dans votre liste';
  static const String choisirPatient = 'Choisir un patient';

  // Alerts
  static const String alertes = 'Alertes';
  static const String aTraiter = 'À traiter';
  static const String traitees = 'Traitées';
  static const String traitee = 'Traitée';
  static const String marquerTraitee = 'Marquer comme traitée';
  static const String alerteTraitee = 'Alerte marquée comme traitée';
  static const String niveauEleve = 'Élevé';
  static const String niveauMoyen = 'Moyen';
  static const String niveauFaible = 'Faible';
  static const String aucuneAlerte = 'Aucune alerte';

  // Profile photo
  static const String prendrePhoto = 'Prendre une photo';
  static const String choisirGalerie = 'Choisir dans la galerie';
  static const String supprimerPhoto = 'Supprimer la photo';
  // Double quotes because of the apostrophe.
  static const String photoErreur = "Impossible d'accéder à la photo";

  // Notifications
  static const String notifications = 'Notifications';
  static const String toutMarquerLu = 'Tout marquer comme lu';
  static const String aucuneNotification = 'Aucune notification';
  static const String plusAncien = 'Plus ancien';

    // Document text
  static const String texteCompteRendu = 'Texte du compte rendu';
  static const String notesOptionnel = 'Notes (optionnel)';
  static const String texteTropLong = 'Texte trop long (10 000 caractères max)';
  static const String detailDocument = 'Document';
  static const String aucunContenu = 'Aucun contenu';

    // Document file
  static const String fichierObligatoire = 'Sélectionnez un fichier';
  static const String choisirFichier = 'Choisir un fichier';
  static const String formatsAcceptes = 'PDF, JPG ou PNG · 10 Mo maximum';
  static const String changerFichier = 'Changer';
  static const String fichierTropVolumineux = 'Fichier trop volumineux (10 Mo maximum)';
  static const String formatNonAccepte = 'Format non accepté (PDF, JPG ou PNG)';
  static const String lectureFichierErreur = 'Impossible de lire le fichier';
  static const String fichierJoint = 'Fichier joint';
  static const String aucunFichier = 'Aucun fichier joint';
  static const String ouvrirFichier = 'Ouvrir le fichier';
  // Double quotes because of the apostrophe.
  static const String ouvertureErreur = "Impossible d'ouvrir le fichier";
  static const String notes = 'Notes';
}