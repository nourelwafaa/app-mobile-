# LupIA — AI companion of the Lupus+ app

LupIA is a conversational assistant built into **Lupus+**, a mobile application for people living with lupus. It answers questions from reliable medical documents (with the sources shown), reads the patient's own tracking data, and supports them day to day.

## 1. Overview

| Feature | How it works |
|---|---|
| Answers lupus questions, with sources | Retrieval over reliable French documents (FAI2R, HAS, ANSM, the official medicines database). Every answer shows the documents and pages it relies on. |
| Knows the patient's data | Seven read tools call the existing Lupus+ APIs with the patient's own token. |
| Summarises symptoms and trends | Averages of pain, fatigue, mood and sleep, fatigue trend and most frequent symptom over 7, 30 or 90 days. |
| Medication information | Official patient leaflet, plus the patient's recorded treatments and today's planned doses. |
| Appointments and consultation preparation | Reads upcoming appointments and tests, and prepares a short summary for the doctor: period, averages, treatments, next appointment, questions to ask. |
| Quick-reply buttons | "Rappel médicament" (today's doses) and "Suivre mes symptômes" (recent tracking). |
| Conversation memory | The last 10 messages are remembered; the history is reloaded when the chat opens. |
| Safety | Emergency detection with a fixed message, medical decisions always referred back to the doctor. |

## 2. Architecture

```mermaid
flowchart LR
    A["Flutter app<br/>LupIA screen"] -->|"JWT + message"| B["Node.js backend<br/>Express, port 3001"]
    B <-->|"history and sources"| DB[("PostgreSQL<br/>lupia_messages")]
    B -->|"shared secret + patient token"| C["FastAPI AI service<br/>port 8000"]
    C -->|"embeddings and answers"| G["Gemini API"]
    C -->|"closest passages"| V[("ChromaDB<br/>628 passages")]
    C -->|"read tools, patient token"| B
```

- The Flutter app talks **only to the Node backend**; it never calls the AI service.
- Node authenticates the patient, stores the conversation and calls the AI service.
- The AI service is **stateless**: it receives the message and the recent history, and returns the answer and its sources.
- The AI service reads patient data **only through the existing Node APIs**, with the patient's own token. It never accesses the database.

### One message, step by step

```mermaid
sequenceDiagram
    actor U as Patient
    participant F as Flutter app
    participant N as Node backend
    participant D as PostgreSQL
    participant P as FastAPI AI service
    participant K as ChromaDB
    participant G as Gemini API

    U->>F: Types a message
    F->>N: POST /api/patients/me/lupia/chat (JWT)
    N->>D: Load the last 10 messages
    N->>P: POST /chat (secret, patient token, history)
    alt Emergency keywords detected
        P-->>N: Fixed emergency message
    else Normal message
        P->>G: Embed the question
        P->>K: Search the 5 closest passages
        P->>G: Question, numbered passages and tool menu
        loop Up to 3 rounds, only when a tool is needed
            G-->>P: Tool request
            P->>N: Read patient data (patient token)
            N-->>P: Data
            P->>G: Tool result
        end
        G-->>P: Final answer with citations
        P-->>N: Answer and cited sources
    end
    N->>D: Save the exchange
    N-->>F: Answer and sources
    F-->>U: Shows the answer with its sources
```

## 3. Technologies

| Role | Technology | Why |
|---|---|---|
| AI service | Python 3.12, FastAPI, Uvicorn | Light, typed, automatic API documentation |
| Language model | Gemini API, model `gemini-3.5-flash-lite`, SDK `google-genai` | Free tier, tool calling, about 1 s per answer |
| Embeddings | `gemini-embedding-001`, 768 dimensions | Multilingual, one vector per text in batches |
| Vector store | ChromaDB (local files, cosine similarity) | No server, no extra database |
| PDF extraction | PyMuPDF | Fast, keeps page numbers and text blocks |
| Calls to the backend | HTTPX | Simple, timeouts and error handling |
| Backend | Node.js 22, Express 5, PostgreSQL (existing) | Reused as is |
| Application | Flutter (existing) | Reused as is |

Everything runs on free tiers and open-source licenses. No model runs locally, and no agent framework is used.

## 4. Project structure

```
ai/
├── main.py            FastAPI service: routes, system prompt, orchestration
├── agent.py           Tool-calling loop
├── tools.py           Tool menu for Gemini and tool execution
├── node_api.py        HTTPX client for the Lupus+ patient APIs
├── rag.py             Search in the knowledge base
├── urgences.py        Emergency detection
├── chunk_docs.py      Documents to passages
├── build_index.py     Passages to embeddings to ChromaDB
├── sources.json       Reference list of the documents
├── requirements.txt   Python dependencies
├── .env.example       Environment variables template
├── knowledge/         Source documents (not versioned)
└── chroma_db/         Vector store (generated, not versioned)
```

### 4.1 Runtime files

**`main.py` — the AI service**
- *Role:* receives a message from the Node backend and returns the answer and its sources.
- *Configuration:* `GEMINI_API_KEY`, `GEMINI_MODEL`, `INTERNAL_API_KEY` (read from `.env`).
- *Routes:* `GET /health`, `POST /chat` (see section 5).
- *Pipeline of `POST /chat`:*
  1. Emergency check (`urgences.detecter`): if triggered, returns the fixed message immediately.
  2. Knowledge search (`rag.rechercher`). A very short follow-up such as "et la grossesse ?" is searched again together with the previous question.
  3. The passages are numbered and attached to the patient's message.
  4. `agent.repondre` produces the answer, using tools when needed.
  5. The citations `[n]` found in the answer determine which sources are returned.
- *Key elements:* `SYSTEM_PROMPT` (content rules, safety rules, patient-data rules, style), `verifier_acces` (checks the shared secret and extracts the patient token), `erreur_gemini` (maps quota errors to 429 and others to 502).

**`agent.py` — the tool-calling loop**
- *Role:* lets Gemini request tools, executes them, and returns the results until the final answer.
- *Function:* `repondre(client, modele, instruction, contents, jeton)` returns the answer text and the list of tools used.
- *Behaviour:* up to 3 rounds (`MAX_TOURS`), then one last call without tools. Written directly with the SDK.

**`tools.py` — tools for Gemini**
- *Role:* declares the seven tools (the only thing the model sees) and executes them.
- *Tools:* `get_profil`, `get_suivi_du_jour`, `get_statistiques`, `get_traitements`, `get_prises_du_jour`, `get_rendez_vous`, `get_analyses`.
- *Key functions:* `DECLARATIONS` (names, descriptions, parameters), `executer(nom, args, jeton)` (runs a tool, always returns a dictionary), `_sans_ids` (removes internal identifiers), `_statistiques` (keeps only filled days).

**`node_api.py` — client for the patient APIs**
- *Role:* the only way the AI service reads patient data.
- *Behaviour:* every call carries the patient's token; 10-second timeout; 401, 403 and other errors become `NodeApiError` with a clear message.
- *Functions:* `profil` (first name, age, sex only), `suivi_du_jour`, `statistiques` (7, 30 or 90 days), `traitements`, `prises_du_jour`, `rendez_vous`, `analyses`.

**`rag.py` — knowledge search**
- *Role:* finds the passages relevant to a question.
- *Function:* `rechercher(client, question)` embeds the question (query mode), asks ChromaDB for the 5 closest passages and keeps those with cosine distance ≤ 0.35.
- *Returns:* for each passage, text, document title, page, URL and distance.
- *Quick check:* `python rag.py "your question"` prints the passages found.

**`urgences.py` — emergency detection**
- *Role:* detects emergencies before any model call.
- *How:* the message is lower-cased, accents are removed, and it is compared with expressions for chest pain, breathing difficulty, loss of consciousness, convulsions, bleeding, stroke signs and suicidal thoughts.
- *Output:* `detecter(message)` returns `"suicide"`, `"medical"` or `None`. `MESSAGES` holds the two fixed replies. The emergency numbers are defined in one constant, `NUMEROS`.

### 4.2 Knowledge-base files

**`chunk_docs.py` — documents to passages**
- *Input:* the documents listed in `sources.json` (PDF or text in `knowledge/`).
- *Steps:* text extraction by block (PyMuPDF), cleaning (Unicode normalisation, hyphenation, running headers and footers removed, tables of contents dropped), splitting into passages of at most 1000 characters with 150 characters of overlap, one page per passage.
- *Output:* `chunks.jsonl` with `id`, `source`, `titre`, `url`, `page`, `texte` for each passage.

**`build_index.py` — passages to vectors**
- *Input:* `chunks.jsonl`. *Output:* the ChromaDB collection `lupus_kb` (cosine similarity).
- *Behaviour:* embeds in batches of 16 with `gemini-embedding-001` (768 dimensions, document mode), pauses between batches and retries on quota errors, and resumes where it stopped. `--reset` rebuilds from scratch.

**`sources.json` — reference list**
- Maps each document file name to its title and URL. These values are what the answers show as sources.

### 4.3 Project files

| File | Role |
|---|---|
| `requirements.txt` | Python dependencies |
| `.env.example` | Template of the environment variables (the real `.env` is never versioned) |
| `.gitignore` | Excludes secrets, the vector store, the generated passages and the source documents |

### 4.4 Integration in the Lupus+ app

| File | Role |
|---|---|
| `backend/controllers/lupiaController.js` | Chat and history routes: loads the last 10 messages, calls the AI service, saves the exchange |
| `backend/middleware/lupiaLimiter.js` | 20 messages per patient per 10 minutes |
| `backend/routes/patientRoutes.js` | Registers the two LupIA routes (patient role required) |
| `backend/database/14_lupia_sources.sql` | Adds the `sources` column to `lupia_messages` |
| `frontend/lib/screens/patient/lupia_screen.dart` | LupIA screen: loads the history, sends messages |
| `frontend/lib/services/lupia_service.dart` | API calls and formatting of the sources |
| `frontend/lib/models/lupia_message.dart` | Message and reply models |
| `frontend/lib/core/api_client.dart` | Optional per-call timeout (60 s for LupIA) |
| `frontend/lib/widgets/chat_view.dart` | Shared chat widget, extended: sources under the answer, disclaimer line, send lock, error messages, conversation opens on the last message |

## 5. API reference

### Node backend (called by Flutter) — JWT required, patient role

**`POST /api/patients/me/lupia/chat`**

```json
{ "message": "Puis-je m'exposer au soleil ?" }
```

```json
{
  "message": "Réponse de LupIA",
  "reponse": "L'exposition au soleil est vivement déconseillée lorsqu'on est atteint de lupus [1] ...",
  "sources": [
    { "numeros": [1, 2], "titre": "FAI2R : Lupus, 100 questions (2024)", "page": 57, "url": "https://..." }
  ]
}
```

| Code | Meaning |
|---|---|
| 400 | Empty message, or more than 2000 characters |
| 401 / 403 | Missing or expired token, or not a patient |
| 429 | Too many messages (20 per 10 minutes), or free quota reached |
| 503 | AI service unavailable (the message recalls the emergency numbers) |
| 500 | Server error |

The exchange is saved in `lupia_messages` only when the AI service answered.

**`GET /api/patients/me/lupia/historique`** returns the last 50 messages, oldest first: `id`, `de_moi`, `texte`, `sources`, `date`.

### AI service (called only by the Node backend)

| Route | Description |
|---|---|
| `GET /health` | Status, model name, knowledge base available |
| `POST /chat` | Headers `X-Internal-Key` (shared secret) and `X-Patient-Token`. Body `{ "message", "history": [{ "role": "user\|assistant", "content" }] }`. Returns `{ "reponse", "sources": [{ "numeros", "titre", "page", "url" }] }`. |

Errors: 401 (wrong secret), 429 (Gemini quota), 502 (Gemini unavailable or empty answer). Interactive documentation: `http://127.0.0.1:8000/docs`.

## 6. Knowledge base

```mermaid
flowchart LR
    A["Documents in knowledge/<br/>PDF and text"] --> B["chunk_docs.py<br/>extract, clean, split"]
    S["sources.json<br/>titles and URLs"] --> B
    B --> C["chunks.jsonl<br/>about 630 passages"]
    C --> D["build_index.py<br/>gemini-embedding-001, 768 dimensions"]
    D --> E[("ChromaDB<br/>collection lupus_kb, cosine")]
    E --> F["rag.py<br/>search at question time"]
```

| Document | Publisher | Date |
|---|---|---|
| Lupus, 100 questions | FAI2R (national rare autoimmune disease network) | 2024 |
| PNDS summary for the treating doctor | HAS and the national lupus reference centre | January 2024 |
| Plaquenil patient leaflet | French public medicines database | Consulted on 01/12/2026 |
| Hydroxychloroquine and pregnancy | ANSM | 05/04/2023 |

| Parameter | Value |
|---|---|
| Passage size / overlap / minimum | 1000 / 150 / 80 characters |
| Passages indexed | 628 |
| Embedding model / dimensions | `gemini-embedding-001` / 768 |
| Passages requested per question | 5 |
| Relevance threshold | cosine distance ≤ 0.35 |

The threshold comes from measurement: the best passage for lupus questions sits between 0.18 and 0.31, while an unrelated question sits at 0.44. When no passage passes the threshold, the answer contains no medical information and refers the patient to the doctor.

## 7. Agent and tools

The document search is **automatic** (one search before every answer). Only the patient-data functions are tools.

| Tool | Returns | Backend API |
|---|---|---|
| `get_profil` | First name, age, sex | `GET /patients/me` |
| `get_suivi_du_jour` | Today's tracking | `GET /patients/me/suivi/aujourdhui` |
| `get_statistiques(periode)` | Averages, fatigue trend, most frequent symptom, filled days (7, 30 or 90 days) | `GET /patients/me/stats` |
| `get_traitements` | Recorded medications and reminder times | `GET /patients/me/traitements` |
| `get_prises_du_jour` | Today's planned doses and which are taken | `GET /patients/me/prises/aujourdhui` |
| `get_rendez_vous` | Upcoming appointments | `GET /patients/me/rendez-vous` |
| `get_analyses` | Upcoming tests | `GET /patients/me/analyses` |

```mermaid
flowchart TD
    A["Message, numbered passages and tool menu"] --> B["Gemini"]
    B --> C{"Tool requested?"}
    C -- "No" --> F["Final answer"]
    C -- "Yes" --> D["tools.executer<br/>runs the tool with the patient token"]
    D --> E["Result sent back to Gemini"]
    E --> G{"3 rounds reached?"}
    G -- "No" --> B
    G -- "Yes" --> H["Last call without tools"]
    H --> F
```

The model never sees the code or the patient token. It only sees tool names and descriptions, and the cleaned results (internal identifiers removed, statistics shortened). The loop is capped at 3 rounds because the free model tier allows 15 requests per minute.

## 8. Security and safeguards

```mermaid
flowchart TD
    M["Patient message"] --> L1["Layer 1 - Access control<br/>JWT, patient role, shared secret, 20 messages per 10 minutes"]
    L1 --> L2["Layer 2 - Emergency detection<br/>fixed message, model not called"]
    L2 --> L3["Layer 3 - Retrieval threshold<br/>no relevant passage means no medical information"]
    L3 --> L4["Layer 4 - System prompt rules<br/>no diagnosis, no dose, no treatment change, nuances kept"]
    L4 --> L5["Layer 5 - Data minimisation<br/>tools return only what is needed, with the patient token only"]
    L5 --> R["Answer with cited sources"]
```

- **Access:** the Node backend verifies the JWT and the patient role. The AI service accepts only calls carrying the shared secret (compared in constant time). The patient's token is forwarded, so the existing authorization rules apply to every data read.
- **Emergencies:** chest pain, breathing difficulty, loss of consciousness, convulsions, bleeding, stroke signs and suicidal thoughts trigger a fixed message, without calling the model. The numbers are defined in one constant (`NUMEROS` in `urgences.py`). Node's own error messages also recall them.
- **Grounding:** medical information comes only from numbered passages, and each statement is cited with `[n]`. Passages are treated as data, never as instructions.
- **Rules in the system prompt:** medical decisions are referred back to the doctor; doses and treatment changes are never suggested; a symptom is never called "normal"; improvement is never promised; the nuances and exceptions of the sources are kept.
- **Data minimisation:** the profile tool returns only first name, age and sex; no e-mail or phone number reaches the model.
- **Secrets:** `.env` files are never versioned. The project uses fictitious data only.

## 9. Installation and launch

**Prerequisites:** Python 3.12 (conda), Node.js 22, PostgreSQL with the Lupus+ database, Flutter, a free Gemini API key (Google AI Studio).

| File | Variable | Meaning |
|---|---|---|
| `ai/.env` | `GEMINI_API_KEY` | Gemini key |
| `ai/.env` | `GEMINI_MODEL` | `gemini-3.5-flash-lite` |
| `ai/.env` | `INTERNAL_API_KEY` | Shared secret with the backend |
| `ai/.env` | `NODE_API_URL` (optional) | Backend API address, default `http://127.0.0.1:3001/api` |
| `backend/.env` | `AI_INTERNAL_KEY` | Same value as `INTERNAL_API_KEY` |
| `backend/.env` | `AI_SERVICE_URL` (optional) | AI service address, default `http://127.0.0.1:8000` |

Generate a secret: `node -e "console.log(require('crypto').randomBytes(24).toString('hex'))"`

```bash
# 1. Database: apply the migration
#    backend/database/14_lupia_sources.sql

# 2. Python environment
conda create -n lupia python=3.12 -y
conda activate lupia
cd ai
pip install -r requirements.txt

# 3. Knowledge base: either copy the ready-made ai/chroma_db/ folder shared by the team,
#    or rebuild it: put the documents in ai/knowledge/ (names as in sources.json), then
python chunk_docs.py
python build_index.py --reset
python rag.py "Puis-je m'exposer au soleil ?"     # quick search check

# 4. Start the AI service
uvicorn main:app --reload --port 8000

# 5. Start the backend (new terminal)
cd backend
npm run dev

# 6. Start the app (new terminal): set kDemoMode = false in auth_provider.dart
cd frontend
flutter run
```

If the AI service is not running, the rest of the application works normally and the LupIA chat answers that it is temporarily unavailable.

## 10. Technical decisions

| Decision | Reason |
|---|---|
| The Flutter app talks only to the Node backend | One entry point: authentication, history and rate limiting stay in the existing backend |
| Stateless AI service | The history lives in PostgreSQL on the Node side; the service can be restarted at any time |
| The patient's token is forwarded to the AI service | The existing authorization rules apply to every read; the service holds no database credentials |
| `gemini-3.5-flash-lite` | Fast "lite" model; `gemini-3.1-flash-lite` (1.1 s per answer, against 54 s for `gemini-3.5-flash`) was often unavailable (503). The service retries up to 3 times on a 503 |
| `gemini-embedding-001` | A batch of 4 texts returns 4 vectors; `gemini-embedding-2` returned a single vector |
| Automatic document search, not a tool | Saves model requests (15 per minute) and guarantees every medical answer is built from retrieved passages |
| Tool loop written by hand with the SDK | Full control of the loop, no framework dependency |
| Threshold 0.35, passages of 1000 characters with 150 overlap | Chosen from distance measurements and readable cited passages |
| Fixed emergency messages before the model | Immediate and predictable response in a critical situation |
| Patient leaflet rather than the professional product sheet | Avoids dosage details meant for prescribers |
| Nothing saved if the AI service fails | No orphan messages after a retry |