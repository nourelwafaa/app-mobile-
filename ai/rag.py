"""Recherche dans la base de connaissances : retrouve les passages pertinents pour une question.

Utilisé par le service IA (main.py). Test en ligne de commande :
    python rag.py "Puis-je m'exposer au soleil ?"
"""
import os
import sys
from pathlib import Path

import chromadb
from dotenv import load_dotenv
from google import genai
from google.genai import types

MODELE_EMBEDDING = "gemini-embedding-001"
DIMENSIONS = 768
NB_PASSAGES = 5  # passages demandés à ChromaDB
SEUIL = 0.35     # distance cosinus maximale pour garder un passage

_collection = chromadb.PersistentClient(
    path=str(Path(__file__).parent / "chroma_db")
).get_collection("lupus_kb")


def rechercher(client, question):
    """Retourne les passages pertinents (distance <= SEUIL), du plus proche au plus lointain."""
    res = client.models.embed_content(
        model=MODELE_EMBEDDING,
        contents=question,
        config=types.EmbedContentConfig(
            task_type="RETRIEVAL_QUERY", output_dimensionality=DIMENSIONS
        ),
    )
    r = _collection.query(
        query_embeddings=[res.embeddings[0].values], n_results=NB_PASSAGES
    )
    passages = []
    for distance, meta, texte in zip(r["distances"][0], r["metadatas"][0], r["documents"][0]):
        if distance <= SEUIL:
            passages.append({
                "texte": texte,
                "titre": meta["titre"],
                "url": meta["url"],
                "page": meta["page"],
                "distance": round(distance, 3),
            })
    return passages


if __name__ == "__main__":
    load_dotenv()
    client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))
    for question in sys.argv[1:] or ["Puis-je m'exposer au soleil ?"]:
        trouves = rechercher(client, question)
        print(f"\n? {question}  ->  {len(trouves)} passage(s) retenu(s) (seuil {SEUIL})")
        for p in trouves:
            print(f"  d={p['distance']} [{p['titre'][:40]} p.{p['page']}] {p['texte'][:120]}")