"""Étape 3E : découpe les documents de ai/knowledge/ en passages avec leur source et leur page.

Usage : python chunk_docs.py
Écrit ai/chunks.jsonl (ignoré par git : contient le texte des documents).
"""
import json
import random
import re
import unicodedata
from collections import Counter
from pathlib import Path

import pymupdf

BASE = Path(__file__).parent
DOSSIER = BASE / "knowledge"
SOURCES = json.loads((BASE / "sources.json").read_text(encoding="utf-8"))
SORTIE = BASE / "chunks.jsonl"

MAX_CAR = 1000   # taille maximale d'un passage
MIN_CAR = 80     # en dessous, le passage est ignoré (numéros de page, en-têtes)
CHEVAUCHE = 150  # caractères repris du passage précédent


def nettoyer(texte):
    texte = unicodedata.normalize("NFKC", texte)
    texte = texte.replace("\u00ad", "")
    texte = re.sub(r"-\s*\n\s*", "", texte)
    return re.sub(r"\s+", " ", texte).strip()


def blocs_pdf(chemin):
    pages = []
    with pymupdf.open(chemin) as doc:
        for numero, page in enumerate(doc, start=1):
            blocs = [nettoyer(b[4]) for b in page.get_text("blocks", sort=True) if b[6] == 0]
            pages.append((numero, [b for b in blocs if b]))
    return pages


def blocs_txt(chemin):
    texte = chemin.read_text(encoding="utf-8")
    paragraphes = [nettoyer(p) for p in re.split(r"\n\s*\n", texte)]
    return [(1, [p for p in paragraphes if p])]


def couper_long(bloc):
    phrases = re.split(r"(?<=[.!?])\s+", bloc)
    morceaux, courant = [], ""
    for ph in phrases:
        if courant and len(courant) + len(ph) + 1 > MAX_CAR:
            morceaux.append(courant)
            courant = ph
        else:
            courant = f"{courant} {ph}".strip()
    if courant:
        morceaux.append(courant)
    return morceaux


def passages_page(blocs):
    unites = []
    for b in blocs:
        unites.extend(couper_long(b) if len(b) > MAX_CAR else [b])
    passages, courant = [], ""
    for u in unites:
        if courant and len(courant) + len(u) + 1 > MAX_CAR:
            passages.append(courant)
            queue = courant[-CHEVAUCHE:]
            courant = f"{queue[queue.find(' ') + 1:]} {u}".strip()
        else:
            courant = f"{courant} {u}".strip()
    if courant:
        passages.append(courant)
    return passages


toutes = []
for nom, meta in SOURCES.items():
    chemin = DOSSIER / nom
    if not chemin.exists():
        print(f"ABSENT : {nom} (ignoré)")
        continue
    pages = blocs_pdf(chemin) if nom.endswith(".pdf") else blocs_txt(chemin)

    # En-têtes et pieds de page : blocs courts répétés sur au moins 3 pages
    compte = Counter(b for _, blocs in pages for b in set(blocs) if len(b) < 200)
    repetes = {b for b, n in compte.items() if n >= 3}

    n_doc = 0
    for numero, blocs in pages:
        blocs = [b for b in blocs if b not in repetes]
        for i, p in enumerate(passages_page(blocs), start=1):
            if len(p) < MIN_CAR or p.count("....") >= 2:  # trop court ou table des matières
                continue
            toutes.append({
                "id": f"{Path(nom).stem}-p{numero}-{i}",
                "source": nom,
                "titre": meta["titre"],
                "url": meta["url"],
                "page": numero,
                "texte": p,
            })
            n_doc += 1
    print(f"{nom} : {n_doc} passages")

with SORTIE.open("w", encoding="utf-8") as f:
    for c in toutes:
        f.write(json.dumps(c, ensure_ascii=False) + "\n")

tailles = [len(c["texte"]) for c in toutes]
print(f"\nTotal : {len(toutes)} passages | taille moyenne {sum(tailles) // max(len(tailles), 1)} | "
      f"min {min(tailles)} | max {max(tailles)} | ~{sum(tailles) // 4} tokens à vectoriser")

random.seed(1)
print("\n--- Un passage au hasard par document ---")
for nom in SOURCES:
    du_doc = [c for c in toutes if c["source"] == nom]
    if du_doc:
        c = random.choice(du_doc)
        print(f"\n[{c['id']}] {c['texte'][:300]}")