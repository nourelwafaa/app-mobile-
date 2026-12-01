"""Test rapide de la clé Gemini : liste les modèles, puis teste un modèle.

Usage :
    python hello_gemini.py                         # liste les modèles
    python hello_gemini.py gemini-3.1-flash-lite   # teste ce modèle
"""
import os
import sys
import time

from dotenv import load_dotenv
from google import genai

load_dotenv()
api_key = os.getenv("GEMINI_API_KEY")
if not api_key:
    sys.exit("GEMINI_API_KEY introuvable : vérifiez ai/.env")

client = genai.Client(api_key=api_key)

if len(sys.argv) < 2:
    print("Modèles Flash / embedding disponibles avec votre clé :")
    for m in client.models.list():
        nom = m.name.removeprefix("models/")
        if "flash" in nom or "embedding" in nom:
            print(f" - {nom}  {getattr(m, 'supported_actions', None)}")
    sys.exit(0)

modele = sys.argv[1]
debut = time.time()
try:
    reponse = client.models.generate_content(
        model=modele,
        contents="Dis bonjour en français, en une seule phrase.",
    )
    print(reponse.text)
    print(f"Durée : {time.time() - debut:.1f} s")
    print(f"Tokens : {reponse.usage_metadata.total_token_count}")
except Exception as e:
    print(f"Erreur ({type(e).__name__}) : {e}")