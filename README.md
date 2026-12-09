# Creative Lupus+

Application mobile de suivi pour les personnes atteintes de **lupus**, et pour le médecin qui les suit.
Projet de Master 2 (ISII).

Le **patient** suit son état au quotidien, ses médicaments, ses rendez-vous et son dossier médical.
Le **médecin** suit ses patients à distance, avec leur accord : alertes, prescriptions, documents, messagerie.

---

## Fonctionnalités

### Patient
- Inscription et connexion sécurisées (email ou téléphone)
- **Suivi du jour** : douleur, fatigue, humeur, sommeil, symptômes. Une douleur ≥ 8/10 crée une **alerte** pour le médecin
- **Statistiques** sur 7, 30 et 90 jours
- **Médicaments** avec heures de rappel et prises du jour
- **Rendez-vous** et **analyses** prévus (agenda)
- **Dossier médical** : documents (PDF, images) ajoutés par le médecin, et liste des médecins qui y ont accès
- **Messagerie** avec ses médecins
- Accepter ou refuser une **demande de suivi** d'un médecin (consentement)
- **Trouver un professionnel** : médecins, pharmacies, cliniques, laboratoires, avec carte
- **Conseils** (activité physique, alimentation)
- **LupIA** : assistante IA qui répond sur le lupus en citant ses sources, et sur les données du patient (médicaments, rendez-vous…)

### Médecin
- **Accueil** : patients suivis, rendez-vous de la semaine, alertes, amélioration moyenne de la douleur
- **Patients** : recherche, demande de suivi, fiche patient (suivi, traitements, documents)
- **Prescrire** un traitement ou une **analyse**, ajouter un **document** avec fichier
- **Agenda** : créer, terminer ou annuler des rendez-vous
- **Alertes** et **notifications** (nouveau message, alerte, rendez-vous proche)
- **Messagerie** avec ses patients
- **Profil**

---

## Architecture

```
App Flutter  ──HTTP──▶  API Node.js / Express (port 3001)  ──▶  PostgreSQL
                              │
                              └──▶  Service IA Python / FastAPI (port 8000)  ──▶  Gemini + ChromaDB
```

| Partie | Technologies |
|---|---|
| Application | Flutter (Android, web) |
| API | Node.js, Express, JWT, bcrypt, multer, express-rate-limit |
| Base de données | PostgreSQL (24 tables) |
| LupIA | Python 3.12, FastAPI, Gemini, ChromaDB (base de connaissances) |
| Carte | flutter_map + OpenStreetMap |

**Sécurité** : mots de passe chiffrés (bcrypt), jetons JWT, chaque route vérifie le rôle (patient ou médecin), limite de tentatives de connexion, un médecin n'accède au dossier d'un patient qu'après son accord, fichiers jamais publics (lien temporaire de 5 minutes).

---

## Structure du dépôt

```
├── README.md
├── API.md                 Documentation de toutes les routes de l'API
├── backend/               API Node.js
│   ├── server.js
│   ├── config/            Connexion PostgreSQL
│   ├── middleware/        Vérification du jeton et du rôle, envoi de fichiers
│   ├── controllers/       Logique de chaque fonctionnalité
│   ├── routes/            /api/auth, /api/patients, /api/medecin, /api/fichiers
│   ├── utils/             Règles de validation
│   └── database/          Scripts SQL, à exécuter dans l'ordre (01 → 14) + demo_sarah.sql
├── ai/                    Service LupIA (Python), voir ai/README.md
└── frontend/lib/          Application Flutter
    ├── core/              Client API, thème, textes
    ├── models/            Modèles de données
    ├── services/          Appels à l'API
    ├── screens/           Écrans patient et connexion
    ├── features/medecin/  Écrans médecin
    └── widgets/           Composants communs
```

---

## Installation

**Prérequis** : Node.js 22+, PostgreSQL 16+, Flutter 3.3x+, Python 3.12 (seulement pour LupIA).

### 1. Base de données
1. Créer une base `creative_lupus` (avec pgAdmin ou `createdb`).
2. Exécuter les scripts de `backend/database/` **dans l'ordre**, de `01_comptes.sql` à `14_lupia_sources.sql`.

### 2. Backend
```
cd backend
copy .env.example .env        (Linux/Mac : cp .env.example .env)
```
Remplir `.env` (mot de passe PostgreSQL, `JWT_SECRET`), puis :
```
npm install
npm run dev
```
Test : http://localhost:3001/api/test-db doit répondre « PostgreSQL connecté ».

### 3. Service IA LupIA (facultatif)
Voir [ai/README.md](ai/README.md). En résumé :
```
cd ai
py -3.12 -m venv .venv
.venv\Scripts\activate        (Linux/Mac : source .venv/bin/activate)
pip install -r requirements.txt
copy .env.example .env        (remplir GEMINI_API_KEY et INTERNAL_API_KEY)
uvicorn main:app --port 8000
```
La même valeur que `INTERNAL_API_KEY` doit être mise dans `AI_INTERNAL_KEY` de `backend/.env`.
Sans ce service, toute l'application fonctionne sauf LupIA.

### 4. Application
```
cd frontend
flutter pub get
flutter run
```
- Émulateur Android : l'app appelle `http://10.0.2.2:3001/api`.
- Navigateur (`flutter run -d chrome`) : l'app appelle `http://localhost:3001/api`.

---

## Comptes de test et données de démo

Créer deux comptes depuis l'application (écran d'inscription) :
- un **patient** : `sarah@test.com`
- un **médecin** : `medecin@test.com`

Puis exécuter `backend/database/demo_sarah.sql` : il remplit Sarah avec 14 jours de suivi, 2 traitements, 2 rendez-vous, 1 analyse prévue et 1 document, et fait suivre Sarah par le médecin. Le script peut être relancé à tout moment pour remettre les données à zéro.

Les mots de passe doivent faire au moins 8 caractères, avec des lettres et des chiffres (ex. `Lupus2026`).

---

## Documentation
- [API.md](API.md) : toutes les routes de l'API (paramètres, réponses, erreurs)
- [ai/README.md](ai/README.md) : fonctionnement de LupIA (base de connaissances, sources, sécurité)
