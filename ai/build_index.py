"""Étape 3F : calcule les embeddings des passages (chunks.jsonl) et les stocke dans ChromaDB.

Usage :
    python build_index.py           # reprend là où il s'est arrêté
    python build_index.py --reset   # repart de zéro
"""
import json
import os
import sys
import time
from itertools import groupby
from pathlib import Path

import chromadb
from dotenv import load_dotenv
from google import genai
from google.genai import types

load_dotenv()
api_key = os.getenv("GEMINI_API_KEY")
if not api_key:
    sys.exit("GEMINI_API_KEY introuvable : vérifiez ai/.env")
client = genai.Client(api_key=api_key)

BASE = Path(__file__).parent
MODELE = "gemini-embedding-001"
DIMENSIONS = 768
TAILLE_LOT = 16
PAUSE = 6  # secondes entre deux lots (quota gratuit)

chroma = chromadb.PersistentClient(path=str(BASE / "chroma_db"))
if "--reset" in sys.argv:
    try:
        chroma.delete_collection("lupus_kb")
        print("Collection supprimée.")
    except Exception:
        pass
collection = chroma.get_or_create_collection(
    name="lupus_kb",
    embedding_function=None,  # on fournit nous-mêmes les vecteurs (Gemini)
    configuration={"hnsw": {"space": "cosine"}},
    metadata={"modele_embeddings": MODELE, "dimensions": DIMENSIONS},
)

chunks = [json.loads(l) for l in (BASE / "chunks.jsonl").read_text(encoding="utf-8").splitlines()]
deja = set()
for i in range(0, len(chunks), 500):
    ids = [c["id"] for c in chunks[i:i + 500]]
    deja.update(collection.get(ids=ids)["ids"])
restants = [c for c in chunks if c["id"] not in deja]
print(f"{len(chunks)} passages, {len(deja)} déjà indexés, {len(restants)} à faire.")


def vecteurs(textes, titre):
    for essai in range(1, 6):
        try:
            res = client.models.embed_content(
                model=MODELE,
                contents=textes,
                config=types.EmbedContentConfig(
                    task_type="RETRIEVAL_DOCUMENT",
                    output_dimensionality=DIMENSIONS,
                    title=titre,
                ),
            )
            if len(res.embeddings) != len(textes):
                raise RuntimeError(f"{len(res.embeddings)} vecteurs pour {len(textes)} textes")
            return [e.values for e in res.embeddings]
        except Exception as e:
            quota = "429" in str(e) or "RESOURCE_EXHAUSTED" in str(e)
            if not quota or essai == 5:
                raise
            attente = 30 * essai
            print(f"  Quota atteint, nouvelle tentative dans {attente} s...")
            time.sleep(attente)


fait = 0
for source, groupe in groupby(restants, key=lambda c: c["source"]):
    groupe = list(groupe)
    for i in range(0, len(groupe), TAILLE_LOT):
        lot = groupe[i:i + TAILLE_LOT]
        embeddings = vecteurs([c["texte"] for c in lot], lot[0]["titre"])
        collection.add(
            ids=[c["id"] for c in lot],
            embeddings=embeddings,
            documents=[c["texte"] for c in lot],
            metadatas=[
                {"source": c["source"], "titre": c["titre"], "url": c["url"], "page": c["page"]}
                for c in lot
            ],
        )
        fait += len(lot)
        print(f"{fait}/{len(restants)}  ({source})")
        time.sleep(PAUSE)

print(f"\nTerminé : {collection.count()} passages dans ChromaDB ({MODELE}, {DIMENSIONS} dimensions).")