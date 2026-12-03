# LupIA — assistante IA de Lupus+

Documentation du composant IA de l'application Lupus+ (projet de Master 2).
Ce document décrit uniquement LupIA ; il est mis à jour à chaque étape du projet.

**État : jour 6 sur 10** — LupIA consulte les données du patient par appels d'outils et détecte les urgences ; enregistrement avec confirmation à venir (jour 7).

## 1. Objectif

LupIA est une assistante pour les patients atteints de lupus. Elle répond aux questions, accompagne le patient et (prévu) consulte son suivi et enregistre des informations **après confirmation**.
Elle **ne pose pas de diagnostic, ne prescrit pas et ne remplace pas un médecin.**

## 2. Architecture

```
Flutter ──► Node.js (port 3001) ──► FastAPI (port 8000, local) ──► API Gemini
  JWT        authentification            service IA
             historique (PostgreSQL)
```

- L'application Flutter ne communique **qu'avec le backend Node** ; elle ne connaît pas le service Python.
- Node vérifie le token du patient, garde l'historique dans la table `lupia_messages` et appelle le service Python.
- Le service Python (`ai/`) est sans état : il reçoit le message et les derniers échanges, appelle Gemini et renvoie le texte.
- Prévu : le service Python lira les données du patient **uniquement via les API Node existantes**, avec le token du patient. Il n'accède jamais directement à la base.

## 3. Technologies

| Rôle | Choix |
|---|---|
| Service IA | Python 3.12, FastAPI, Uvicorn |
| Modèle de langage | API Gemini (palier gratuit), modèle `gemini-3.1-flash-lite`, SDK `google-genai` |
| Prévu | Embeddings Gemini, ChromaDB (RAG), PyMuPDF (extraction PDF), HTTPX (appels vers Node) |
| Intégration | Backend Node.js/Express existant, appel via `fetch` natif (Node 22) |
| Application | Flutter (écran `lupia_screen.dart`, service `lupia_service.dart`) |

## 4. Routes

### Backend Node (appelées par Flutter) — token obligatoire, rôle patient

**`POST /api/patients/me/lupia/chat`**

```json
{ "message": "Bonjour, je me sens fatiguée ces derniers jours." }
```

- `message` : obligatoire, 2000 caractères maximum.
- Node envoie à l'IA les 10 derniers messages de la conversation, puis enregistre l'échange **seulement si l'IA a répondu**.
- Réponse **200** : `{ "message": "Réponse de LupIA", "reponse": "..." }`
- Erreurs : **400** (message vide ou trop long), **503** (service IA arrêté ou en erreur), **500**.

**`GET /api/patients/me/lupia/historique`**

- Les 50 derniers messages, du plus ancien au plus récent.
- Réponse **200** : `{ "message": "Historique LupIA", "messages": [ { "id", "de_moi", "texte", "date" } ] }`

### Service Python (appelé uniquement par Node)

| Route | Rôle |
|---|---|
| `GET /health` | Vérifie que le service tourne et indique le modèle utilisé |
| `POST /chat` | Reçoit `{ message, history }`, renvoie `{ reponse }` ; erreur **502** si Gemini échoue |

Documentation interactive : `http://127.0.0.1:8000/docs`

## 5. Déroulement d'un échange

1. Le patient écrit dans l'écran LupIA ; Flutter appelle `POST /chat` du backend Node (délai maximum 60 s).
2. Node vérifie le token, charge les 10 derniers messages de `lupia_messages` et appelle le service Python (délai maximum 50 s).
3. Python appelle Gemini avec les consignes de LupIA (délai maximum 45 s).
4. Si tout réussit, Node enregistre la question et la réponse, puis renvoie la réponse à Flutter.
5. Si le service IA est arrêté ou en erreur, Node répond 503 avec un message clair et **rien n'est enregistré**.

## 6. Sécurité et limites

- Consignes de LupIA : réponses en français avec vouvoiement, aucun diagnostic, aucun conseil de traitement, ne dit jamais qu'un symptôme est « normal », renvoie vers le médecin, invite à contacter les secours en cas d'urgence.
- Les données de l'application sont des **données fictives uniquement** : le palier gratuit de Gemini peut utiliser les contenus pour améliorer les produits de Google.
- La clé Gemini reste dans `ai/.env` (jamais publiée sur GitHub).
- Pour l'instant, LupIA ne lit pas les données du patient et n'enregistre rien : elle peut répondre de façon trompeuse si on le lui demande. Cela sera traité avec les outils (jours 5 à 7).
- Détection automatique des urgences : prévue (jour 6).

## 6 bis. Lancer LupIA en local

Prérequis : Python 3.12 (environnement conda `lupia`), Node.js, PostgreSQL, une clé Gemini gratuite (Google AI Studio).

1. Dans `ai/.env` : `GEMINI_API_KEY=votre_clé` et `GEMINI_MODEL=gemini-3.1-flash-lite`
2. Dans `ai/` : `pip install -r requirements.txt` puis `uvicorn main:app --reload --port 8000`
3. Dans `backend/` : `npm run dev` (variable facultative `AI_SERVICE_URL` dans `backend/.env`, par défaut `http://127.0.0.1:8000`)
4. Dans `frontend/` : mettre `kDemoMode = false` (fichier `auth_provider.dart`), puis `flutter run`
5. Se connecter avec un compte **patient** et ouvrir LupIA.

Si le service Python n'est pas lancé, le reste de l'application fonctionne normalement ; seul LupIA répond « momentanément indisponible ».

## 7. Décisions techniques

| Décision | Raison |
|---|---|
| Routes sous `/api/patients/me/lupia/` | Même convention que les autres API patient ; le rôle patient est vérifié par le middleware existant |
| Modèle `gemini-3.1-flash-lite` | 1,1 s pour une réponse courte contre 54 s pour `gemini-3.5-flash` lors du test |
| Service Python sans état | L'historique reste dans PostgreSQL, côté Node |
| Rien n'est enregistré si l'IA échoue | Évite les messages orphelins après une nouvelle tentative |
| Actions d'écriture avec boutons Confirmer / Annuler | La confirmation ne dépend pas de l'interprétation du texte par le modèle |
| Français uniquement dans un premier temps | Cohérent avec l'application |
| Pas de framework d'agent | La boucle d'appel d'outils sera écrite directement avec le SDK |

## 8. Avancement

| Jour | Objectif | État |
|---|---|---|
| 1 | Analyse, architecture, MVP | Fait |
| 2 | Service FastAPI + Gemini, chat connecté à Flutter | Fait |
| 3 | Base de connaissances (extraction, découpage, embeddings, ChromaDB) | Fait |
| 4 | RAG avec références aux sources | Fait |
| 5 | Lecture des données patient via les API Node | Fait |
| 6 | Boucle d'appel d'outils, détection d'urgence | Fait |
| 7 | Enregistrement de symptômes et prises après confirmation, résumé de consultation | À faire |
| 8 | Finitions Flutter (boutons, sources, erreurs) | À faire |
| 9 | Tests et sécurité | À faire |
| 10 | Démonstration et présentation | À faire |

## 9. Base de connaissances (jour 3)

Documents en français (PDF ou texte), placés dans `ai/knowledge/` (non versionnés : droits d'auteur). Les références sont dans `ai/sources.json`.

| Document | Éditeur |
|---|---|
| Lupus, 100 questions (2024) | Filière FAI2R |
| Synthèse du PNDS pour le médecin traitant (janvier 2024) | HAS / centre de référence du lupus |
| Notice patient du Plaquenil (consultée le 01/12/2026) | Base de données publique des médicaments |
| Hydroxychloroquine et grossesse (publié le 05/04/2023) | ANSM |

Chaîne de traitement (scripts dans `ai/`) :

1. `chunk_docs.py` : extraction du texte (PyMuPDF), nettoyage, découpage en passages d'environ 1000 caractères avec chevauchement de 150 ; chaque passage garde sa source et sa page → `chunks.jsonl` (non versionné).
2. `build_index.py` : embeddings `gemini-embedding-001` en 768 dimensions, envoyés par lots avec pauses (quota gratuit), stockés dans ChromaDB (`chroma_db/`, similarité cosinus, vecteurs fournis par nous).
3. `search_test.py` : test de recherche sur 10 questions.

Choix et mesures :

- `gemini-embedding-2` écarté : un envoi groupé de 4 textes n'a renvoyé qu'un seul vecteur ; `gemini-embedding-001` renvoie un vecteur par texte.
- 628 passages indexés.
- Distance cosinus du meilleur passage : 0,18 à 0,31 pour des questions sur le lupus, 0,44 pour une question hors sujet. Seuil de pertinence retenu : 0,35.
- Quota gratuit observé : 100 requêtes par minute pour les embeddings (chaque texte d'un lot compte), d'où des pauses entre les lots.
- Précaution : la notice du médicament contient des posologies ; LupIA ne doit jamais indiquer de dose.

## 10. Réponses appuyées sur les sources (jour 4)

Déroulement d'un message dans le service Python (`ai/main.py`, `ai/rag.py`) :

1. Le message est vectorisé (`gemini-embedding-001`, 768 dimensions, type « question ») et comparé aux 628 passages de ChromaDB : 5 passages demandés, seuls ceux de distance cosinus ≤ 0,35 sont gardés.
2. Une relance très courte (« et la grossesse ? ») sans résultat est recherchée à nouveau avec la question précédente.
3. Les passages gardés sont numérotés et joints au message ; le modèle doit citer le numéro `[n]` à la fin de chaque phrase appuyée par un passage.
4. Si aucun passage n'est pertinent, LupIA ne donne aucune information médicale : elle l'indique et renvoie vers le médecin.
5. Les sources renvoyées sont uniquement celles citées dans la réponse (titre, page, URL).

Règles de sécurité de la consigne : pas de diagnostic, jamais « normal », aucune dose, aucun conseil de commencer/arrêter/modifier un traitement (renvoi vers le médecin), invitation à appeler les secours en cas d'urgence, conservation des nuances des sources, refus de prétendre accéder aux données du patient.

Mise à jour des routes :

- Service Python `POST /chat` : renvoie `{ reponse, sources: [ { numeros, titre, page, url } ] }` ; erreur **429** si le quota Gemini est atteint.
- Node `POST /api/patients/me/lupia/chat` : renvoie aussi `sources` ; **429** avec le message « LupIA est très sollicitée en ce moment. Réessayez dans une minute. » ; les sources sont enregistrées dans `lupia_messages.sources` (migration `backend/database/11_lupia_sources.sql`, à appliquer sur chaque base locale).
- Node `GET /api/patients/me/lupia/historique` : chaque message contient `sources`.
- Flutter : les sources sont ajoutées en texte sous la réponse ; un affichage dédié est prévu au jour 8.

Limites connues :

- Une citation `[n]` prouve que le passage a été fourni au modèle, pas qu'il soutient exactement la phrase : vérification par échantillon dans les tests (jour 9).
- La notice du médicament contient des posologies : elles peuvent être récupérées par la recherche, l'interdiction de donner une dose repose sur la consigne, à tester.
- Le numéro de page est celui du PDF (visionneuse), pas toujours celui imprimé dans le document.
- La base ne contient que 4 documents.

## 11. Sécurité du lien Node ↔ Python et lecture des données (jour 5)

- Le service Python n'accepte que les appels du backend Node : en-tête `X-Internal-Key` (secret partagé, comparé en temps constant), sinon **401**.
- Node transmet aussi le jeton du patient (`X-Patient-Token`). Le service Python s'en sert pour appeler les API existantes du backend (`ai/node_api.py`, HTTPX) : les droits d'accès restent appliqués par le backend, et Python n'accède jamais à la base.
- Limite de 20 messages LupIA par patient et par 10 minutes (`backend/middleware/lupiaLimiter.js`) pour protéger le quota gratuit de Gemini.
- Variables d'environnement : `ai/.env` (`GEMINI_API_KEY`, `GEMINI_MODEL`, `INTERNAL_API_KEY`, facultatif `NODE_API_URL`) et `backend/.env` (`AI_INTERNAL_KEY`, même valeur que `INTERNAL_API_KEY`, facultatif `AI_SERVICE_URL`). Générer un secret : `node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"`. Les fichiers `.env` ne sont jamais versionnés (modèle : `ai/.env.example`).

Fonctions de lecture de `ai/node_api.py` : profil (prénom, âge, sexe uniquement), suivi du jour, statistiques (7, 30 ou 90 jours), traitements, prises du jour, rendez-vous, analyses. Test : `python test_node_api.py` (connexion avec un compte de test, mot de passe saisi sans affichage).

Limites de l'API existante qui s'imposent à LupIA :

- Le suivi ne s'enregistre que pour le jour même et remplace le suivi du jour : toute modification devra relire le suivi du jour, le fusionner, puis le renvoyer en entier.
- Les statistiques donnent le symptôme le plus fréquent, pas la liste des symptômes jour par jour.
- Rendez-vous et analyses sont créés par le médecin, en lecture seule pour le patient ; pas d'historique des prises passées.

## 12. Appels d'outils et détection d'urgence (jour 6)

**Outils** (`ai/tools.py`). Sept outils de lecture sont déclarés à Gemini (nom, description, paramètres) : profil, suivi du jour, statistiques (7, 30 ou 90 jours), traitements, prises du jour, rendez-vous, analyses. Le modèle ne voit ni le code ni le jeton du patient. Notre code exécute l'outil demandé avec le jeton du patient (`node_api.py`), retire les identifiants internes, abrège les statistiques et renvoie le résultat au modèle.

**Boucle** (`ai/agent.py`, écrite avec le SDK, sans framework) : le modèle demande des outils, Python les exécute et lui renvoie les résultats, jusqu'à la réponse finale ; 3 allers-retours maximum (quota gratuit : 15 requêtes par minute pour le modèle), puis réponse sans outils.

**Recherche documentaire** : elle reste automatique (une recherche avant chaque réponse). Elle n'est pas un outil, pour économiser le quota du modèle et empêcher le modèle de répondre à une question médicale sans passages.

**Règles ajoutées à la consigne** : les outils ne servent que pour les données propres au patient ; aucune valeur inventée ; le dosage enregistré peut être rappelé mais jamais conseillé ; aucune interprétation médicale des chiffres ; aucune promesse d'amélioration ; aucune action d'enregistrement tant que la confirmation n'existe pas.

**Détection d'urgence** (`ai/urgences.py`) : avant tout appel au modèle, le message est normalisé (minuscules, sans accents) et comparé à des expressions (douleur thoracique, difficulté à respirer, perte de connaissance, convulsions, saignements, signes d'AVC, idées suicidaires). Un message fixe est renvoyé, sans appel au modèle. Numéros cités : Protection civile 14, assistance médicale 115 (**à confirmer auprès d'une source officielle algérienne**). Aucun numéro d'écoute psychologique n'est cité faute de source vérifiée. Les messages de secours de Node (429, 503) rappellent aussi ces numéros.

Limites :

- La détection repose sur des mots-clés : elle ne couvre pas toutes les formulations (faux négatifs possibles) et peut se déclencher sur un message qui évoque le suicide sans détresse (choix prudent).
- Elle se trouve dans le service Python : si ce service est arrêté, seul le rappel des numéros dans le message d'erreur subsiste.
- Chaque outil appelé coûte une requête de plus au modèle.

Tests : `python test_tools.py` (outils et choix d'outils par le modèle), `python test_urgences.py` (18 cas).