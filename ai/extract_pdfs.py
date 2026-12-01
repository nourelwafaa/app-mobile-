"""Étape 3D : extrait le texte de chaque PDF de ai/knowledge/ et affiche un résumé."""
from pathlib import Path

import pymupdf

DOSSIER = Path(__file__).parent / "knowledge"

for pdf in sorted(DOSSIER.glob("*.pdf")):
    with pymupdf.open(pdf) as doc:
        pages = [page.get_text() for page in doc]
    total = sum(len(p) for p in pages)
    vides = sum(1 for p in pages if len(p.strip()) < 50)
    print(f"\n=== {pdf.name} ===")
    print(f"Pages : {len(pages)} | caractères : {total} | pages quasi vides : {vides}")
    exemple = next((p for p in pages[1:] if len(p.strip()) > 200), pages[0])
    print("Extrait :", " ".join(exemple.split())[:300])