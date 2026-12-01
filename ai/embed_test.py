"""Compare gemini-embedding-001 et gemini-embedding-2 sur quelques phrases en français.

Usage : python embed_test.py
"""
import math
import os
import sys

from dotenv import load_dotenv
from google import genai
from google.genai import types

load_dotenv()
api_key = os.getenv("GEMINI_API_KEY")
if not api_key:
    sys.exit("GEMINI_API_KEY introuvable : vérifiez ai/.env")
client = genai.Client(api_key=api_key)

MODELES = ["gemini-embedding-001", "gemini-embedding-2"]

DOCS = [
    "La fatigue est un symptôme très fréquent du lupus et elle peut persister malgré le repos.",
    "L'hydroxychloroquine est un médicament de fond utilisé dans le lupus pour aider à prévenir les poussées.",
    "Il est conseillé de se protéger du soleil, car les rayons UV peuvent déclencher une poussée de lupus.",
    "Une grossesse doit être préparée avec le médecin, de préférence quand la maladie est calme.",
]
QUESTIONS = [
    "Pourquoi suis-je toujours épuisée ?",
    "Dois-je mettre de la crème solaire ?",
    "À quoi sert le Plaquenil ?",
    "Puis-je avoir un bébé ?",
]
ATTENDU = [0, 2, 1, 3]  # index du document attendu pour chaque question


def preparer(modele, texte, est_question):
    """Retourne (texte, config) au format attendu par le modèle."""
    if modele == "gemini-embedding-2":
        if est_question:
            return f"task: search result | query: {texte}", None
        return f"title: none | text: {texte}", None
    tache = "RETRIEVAL_QUERY" if est_question else "RETRIEVAL_DOCUMENT"
    return texte, types.EmbedContentConfig(task_type=tache)


def vecteur(modele, texte, est_question):
    contenu, config = preparer(modele, texte, est_question)
    res = client.models.embed_content(model=modele, contents=contenu, config=config)
    return res.embeddings[0].values


def cosinus(a, b):
    produit = sum(x * y for x, y in zip(a, b))
    return produit / (math.sqrt(sum(x * x for x in a)) * math.sqrt(sum(y * y for y in b)))


for modele in MODELES:
    print(f"\n===== {modele} =====")
    try:
        docs_v = [vecteur(modele, d, False) for d in DOCS]
        print(f"Dimension par défaut : {len(docs_v[0])}")

        bons = 0
        for q, attendu in zip(QUESTIONS, ATTENDU):
            qv = vecteur(modele, q, True)
            scores = sorted(
                ((cosinus(qv, dv), i) for i, dv in enumerate(docs_v)), reverse=True
            )
            ok = scores[0][1] == attendu
            bons += ok
            print(
                f"{'OK ' if ok else 'RATE'} | {q} -> doc {scores[0][1]} "
                f"({scores[0][0]:.3f}), attendu doc {attendu} "
                f"({next(s for s, i in scores if i == attendu):.3f})"
            )
        print(f"Bonnes réponses : {bons}/{len(QUESTIONS)}")

        # Un envoi groupé donne-t-il un vecteur par texte ?
        lot = [preparer(modele, d, False)[0] for d in DOCS]
        res = client.models.embed_content(
            model=modele, contents=lot, config=preparer(modele, DOCS[0], False)[1]
        )
        print(f"Envoi groupé : {len(DOCS)} textes -> {len(res.embeddings)} vecteur(s)")

        # Dimension réduite possible ?
        try:
            res = client.models.embed_content(
                model=modele,
                contents=preparer(modele, DOCS[0], False)[0],
                config=types.EmbedContentConfig(output_dimensionality=768),
            )
            print(f"Dimension 768 : acceptée ({len(res.embeddings[0].values)} valeurs)")
        except Exception as e:
            print(f"Dimension 768 : refusée ({type(e).__name__}) {str(e)[:150]}")
    except Exception as e:
        print(f"Erreur ({type(e).__name__}) : {str(e)[:300]}")