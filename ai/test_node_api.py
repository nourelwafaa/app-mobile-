"""Teste le client Node avec le compte de test : python test_node_api.py"""
import getpass
import json
import sys

import httpx

import node_api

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


def resume_stats(periode):
    s = node_api.statistiques(jeton, periode)
    return {
        "jours_remplis": s["moyennes"]["jours_remplis"],
        "moyennes": s["moyennes"],
        "symptome_frequent": s["symptome_frequent"],
        "tendance_fatigue": s["tendance_fatigue"],
    }


essais = [
    ("profil", lambda: node_api.profil(jeton)),
    ("suivi du jour", lambda: node_api.suivi_du_jour(jeton)),
    ("stats 7 jours", lambda: resume_stats(7)),
    ("stats 30 jours", lambda: resume_stats(30)),
    ("traitements", lambda: node_api.traitements(jeton)),
    ("prises du jour", lambda: node_api.prises_du_jour(jeton)),
    ("rendez-vous", lambda: node_api.rendez_vous(jeton)),
    ("analyses", lambda: node_api.analyses(jeton)),
    ("mauvais jeton", lambda: node_api.profil("abc")),
]
for nom, appel in essais:
    try:
        print(f"OK  {nom} : {json.dumps(appel(), ensure_ascii=False)[:300]}")
    except node_api.NodeApiError as e:
        print(f"ERR {nom} : {e} (statut {e.status})")