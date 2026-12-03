"""Outils de lecture proposés à Gemini : déclarations (le « menu ») et exécution.

Le modèle ne voit jamais le jeton du patient ni le code : il demande un outil par son nom,
et c'est notre code qui l'exécute avec le jeton du patient connecté.
"""
from google.genai import types

import node_api


def _outil(nom, description, parametres=None):
    return types.FunctionDeclaration(name=nom, description=description, parameters=parametres)


DECLARATIONS = [
    _outil("get_profil", "Donne le prénom, l'âge et le sexe du patient."),
    _outil(
        "get_suivi_du_jour",
        "Donne le suivi que le patient a saisi AUJOURD'HUI : douleur, fatigue, humeur (de 0 à 10), "
        "heures de sommeil, remarque et symptômes. Indique s'il n'a pas encore rempli son suivi du jour.",
    ),
    _outil(
        "get_statistiques",
        "Donne les statistiques du suivi du patient sur 7, 30 ou 90 jours : moyennes de douleur, fatigue "
        "et humeur (de 0 à 10) et de sommeil (heures), évolution de la fatigue, symptôme le plus "
        "fréquent et valeurs jour par jour. À utiliser pour toute question sur l'évolution ou la "
        "tendance de ses symptômes.",
        types.Schema(
            type="OBJECT",
            properties={
                "periode": types.Schema(type="INTEGER", description="Nombre de jours : 7, 30 ou 90.")
            },
            required=["periode"],
        ),
    ),
    _outil(
        "get_traitements",
        "Donne les médicaments enregistrés pour le patient (en cours ou à venir) : nom, dosage, "
        "nombre de prises par jour, heures de rappel, dates, et qui l'a ajouté.",
    ),
    _outil(
        "get_prises_du_jour",
        "Donne les prises de médicaments prévues AUJOURD'HUI et indique lesquelles sont déjà faites.",
    ),
    _outil("get_rendez_vous", "Donne les prochains rendez-vous médicaux du patient."),
    _outil("get_analyses", "Donne les prochaines analyses (examens) prévues pour le patient."),
]


def _sans_ids(x):
    """Retire les identifiants internes : inutiles pour le modèle."""
    if isinstance(x, list):
        return [_sans_ids(i) for i in x]
    if isinstance(x, dict):
        return {k: _sans_ids(v) for k, v in x.items() if k != "id" and not k.endswith("_id")}
    return x


def _liste(donnees, si_vide):
    return donnees if donnees else {"info": si_vide}


def _statistiques(jeton, periode):
    s = node_api.statistiques(jeton, periode)
    return {
        "periode_jours": s["periode"],
        "moyennes": s["moyennes"],
        "symptome_le_plus_frequent": s["symptome_frequent"],
        "evolution_fatigue": s["tendance_fatigue"],
        "jours_renseignes": [j for j in s["jours"] if j.get("douleur") is not None],
    }


def _traitements(jeton):
    resultat = []
    for t in node_api.traitements(jeton):
        t = dict(t)
        t["ajoute_par"] = "un médecin" if t.pop("prescrit_par", None) else "le patient"
        resultat.append(t)
    return _liste(resultat, "Aucun traitement enregistré.")


OUTILS = {
    "get_profil": lambda j, a: node_api.profil(j),
    "get_suivi_du_jour": lambda j, a: node_api.suivi_du_jour(j)
    or {"info": "Aucun suivi enregistré aujourd'hui."},
    "get_statistiques": lambda j, a: _statistiques(j, int(a.get("periode", 7))),
    "get_traitements": lambda j, a: _traitements(j),
    "get_prises_du_jour": lambda j, a: _liste(node_api.prises_du_jour(j), "Aucune prise prévue aujourd'hui."),
    "get_rendez_vous": lambda j, a: _liste(node_api.rendez_vous(j), "Aucun rendez-vous à venir."),
    "get_analyses": lambda j, a: _liste(node_api.analyses(j), "Aucune analyse à venir."),
}


def executer(nom, args, jeton):
    """Exécute l'outil demandé par le modèle ; retourne toujours un dictionnaire."""
    appel = OUTILS.get(nom)
    if appel is None:
        return {"erreur": f"Outil inconnu : {nom}"}
    try:
        return {"resultat": _sans_ids(appel(jeton, args or {}))}
    except node_api.NodeApiError as e:
        return {"erreur": str(e)}
    except (ValueError, TypeError):
        return {"erreur": "Paramètre invalide."}