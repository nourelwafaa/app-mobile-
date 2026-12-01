"""Étape 3G : teste la recherche dans la base de connaissances.

Usage :
    python search_test.py                       # 10 questions de test
    python search_test.py "ma question"         # une question libre
"""
import os
import sys
from pathlib import Path

import chromadb
from dotenv import load_dotenv
from google import genai
from google.genai import types

load_dotenv()
client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))
chroma = chromadb.PersistentClient(path=str(Path(__file__).parent / "chroma_db"))
collection = chroma.get_collection("lupus_kb")

QUESTIONS = [
    "Pourquoi suis-je toujours fatiguée ?",
    "Puis-je m'exposer au soleil ?",
    "À quoi sert le Plaquenil ?",
    "Est-ce que je peux avoir un enfant avec un lupus ?",
    "Que faire en cas de poussée ?",
    "Quels sont les effets indésirables de l'hydroxychloroquine ?",
    "Le lupus est-il contagieux ?",
    "J'ai mal aux articulations, est-ce le lupus ?",
    "Quel régime alimentaire suivre avec un lupus ?",
    "Comment faire un gâteau au chocolat ?",
]


def chercher(question, n=3):
    res = client.models.embed_content(
        model="gemini-embedding-001",
        contents=question,
        config=types.EmbedContentConfig(task_type="RETRIEVAL_QUERY", output_dimensionality=768),
    )
    r = collection.query(query_embeddings=[res.embeddings[0].values], n_results=n)
    return zip(r["distances"][0], r["metadatas"][0], r["documents"][0])


for q in (sys.argv[1:] or QUESTIONS):
    print(f"\n? {q}")
    for dist, meta, texte in chercher(q):
        print(f"  d={dist:.3f} [{meta['source'][:28]} p.{meta['page']}] {texte[:150]}")