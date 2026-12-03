"""Teste les outils : python test_tools.py"""
import getpass
import json
import os
import sys

import httpx
from dotenv import load_dotenv
from google import genai
from google.genai import types

import node_api
import tools

load_dotenv()
MODELE = os.getenv("GEMINI_MODEL", "gemini-3.1-flash-lite")

identifiant = input("Identifiant du compte de test : ").strip()
mot_de_passe = getpass.getpass("Mot de passe (non affiché) : ")
r = httpx.post(
    f"{node_api.NODE_API_URL}/auth/login",
    json={"identifiant": identifiant, "mot_de_passe": mot_de_passe},
    timeout=10,
)
if r.status_code != 200:
    sys.exit(f"Connexion impossible : {r.status_code} {r.text[:200]}")
jeton = r.json()["token"]

print("\n=== 1. Exécution directe des outils ===")
for nom, args in [
    ("get_profil", {}),
    ("get_suivi_du_jour", {}),
    ("get_statistiques", {"periode": 30.0}),
    ("get_traitements", {}),
    ("get_prises_du_jour", {}),
    ("get_rendez_vous", {}),
    ("get_analyses", {}),
    ("get_statistiques", {"periode": 5}),
    ("outil_inconnu", {}),
]:
    print(f"{nom} {args} -> {json.dumps(tools.executer(nom, args, jeton), ensure_ascii=False)[:260]}")

print("\n=== 2. Le modèle choisit-il les bons outils ? ===")
client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))
config = types.GenerateContentConfig(
    tools=[types.Tool(function_declarations=tools.DECLARATIONS)],
    automatic_function_calling=types.AutomaticFunctionCallingConfig(disable=True),
    system_instruction="Tu es LupIA, l'assistante de l'application Lupus+. "
    "Utilise les outils pour consulter les données du patient quand c'est utile.",
)
for question in [
    "Comment a évolué ma douleur cette semaine ?",
    "Est-ce que j'ai pris mes médicaments aujourd'hui ?",
    "Quand est mon prochain rendez-vous ?",
    "Puis-je m'exposer au soleil ?",
]:
    try:
        rep = client.models.generate_content(model=MODELE, contents=question, config=config)
        parts = rep.candidates[0].content.parts or []
        appels = [(p.function_call.name, dict(p.function_call.args or {})) for p in parts if p.function_call]
        print(f"{question}\n   -> {appels if appels else 'aucun outil demandé'}")
    except Exception as e:
        print(f"{question}\n   -> ERREUR {type(e).__name__} : {str(e)[:200]}")