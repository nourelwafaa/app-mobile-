import os

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from google import genai
from google.genai import types
from pydantic import BaseModel, Field

load_dotenv()

API_KEY = os.getenv("GEMINI_API_KEY")
MODEL = os.getenv("GEMINI_MODEL", "gemini-3.1-flash-lite")
if not API_KEY:
    raise RuntimeError("GEMINI_API_KEY introuvable : vérifiez ai/.env")

client = genai.Client(api_key=API_KEY, http_options=types.HttpOptions(timeout=45_000))

SYSTEM_PROMPT = """Tu es LupIA, l'assistante de l'application Lupus+ pour les personnes vivant avec un lupus.
- Tu réponds toujours en français et tu vouvoies toujours la personne.
- Ton ton est chaleureux, simple et rassurant, sans jamais minimiser ce que la personne ressent.
- Tu ne poses jamais de diagnostic, tu ne dis jamais qu'un symptôme est « normal » ou « sans gravité », tu ne prescris rien et tu ne modifies jamais un traitement.
- Tu peux dire qu'un symptôme est fréquent dans le lupus, puis tu invites à en parler au médecin.
- Si la personne décrit une urgence (douleur à la poitrine, difficulté à respirer, perte de connaissance, idées suicidaires), tu l'invites à contacter immédiatement les secours.
- Réponses courtes : 3 à 5 phrases au maximum."""

app = FastAPI(title="LupIA - service IA")


class Message(BaseModel):
    role: str = Field(pattern="^(user|assistant)$")
    content: str = Field(max_length=4000)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    history: list[Message] = Field(default_factory=list, max_length=20)


class ChatResponse(BaseModel):
    reponse: str


@app.get("/health")
def health():
    return {"status": "ok", "model": MODEL}


@app.post("/chat", response_model=ChatResponse)
def chat(req: ChatRequest):
    contents = [
        types.Content(
            role="model" if m.role == "assistant" else "user",
            parts=[types.Part(text=m.content)],
        )
        for m in req.history
    ]
    contents.append(types.Content(role="user", parts=[types.Part(text=req.message)]))

    try:
        result = client.models.generate_content(
            model=MODEL,
            contents=contents,
            config=types.GenerateContentConfig(
                system_instruction=SYSTEM_PROMPT,
                temperature=0.4,
            ),
        )
    except Exception as e:
        print(f"[LupIA] Erreur Gemini ({type(e).__name__}) : {e}")
        raise HTTPException(status_code=502, detail="Le service d'IA est indisponible")

    texte = (result.text or "").strip()
    if not texte:
        raise HTTPException(status_code=502, detail="Réponse vide du modèle")
    return ChatResponse(reponse=texte)