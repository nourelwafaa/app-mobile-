"""Client HTTPX vers les API du backend Node.js.

Le service IA n'accède jamais directement à la base : chaque appel utilise le jeton du
patient connecté, et c'est le backend qui applique les droits d'accès.
"""
import os

import httpx

NODE_API_URL = os.getenv("NODE_API_URL", "http://127.0.0.1:3001/api")


class NodeApiError(Exception):
    def __init__(self, message, status=None):
        super().__init__(message)
        self.status = status


def _get(jeton, chemin, params=None):
    try:
        r = httpx.get(
            f"{NODE_API_URL}{chemin}",
            headers={"Authorization": f"Bearer {jeton}"},
            params=params,
            timeout=10.0,
        )
    except httpx.HTTPError as e:
        raise NodeApiError("Le serveur de l'application est injoignable.") from e
    if r.status_code == 401:
        raise NodeApiError("Session expirée : le patient doit se reconnecter.", 401)
    if r.status_code == 403:
        raise NodeApiError("Accès refusé.", 403)
    if r.status_code >= 400:
        try:
            message = r.json().get("message", "Erreur du serveur.")
        except Exception:
            message = "Erreur du serveur."
        raise NodeApiError(message, r.status_code)
    return r.json()


def profil(jeton):
    """Prénom, âge et sexe uniquement (pas d'e-mail ni de téléphone)."""
    d = _get(jeton, "/patients/me")
    prenom = (d.get("nom_complet") or "").split(" ")[0]
    return {"prenom": prenom, "age": d.get("age"), "sexe": d.get("sexe")}


def suivi_du_jour(jeton):
    return _get(jeton, "/patients/me/suivi/aujourdhui")["suivi"]


def statistiques(jeton, periode=7):
    if periode not in (7, 30, 90):
        raise ValueError("La période doit être 7, 30 ou 90 jours.")
    return _get(jeton, "/patients/me/stats", {"periode": periode})


def traitements(jeton):
    return _get(jeton, "/patients/me/traitements")["traitements"]


def prises_du_jour(jeton):
    return _get(jeton, "/patients/me/prises/aujourdhui")["prises"]


def rendez_vous(jeton):
    return _get(jeton, "/patients/me/rendez-vous")["rendez_vous"]


def analyses(jeton):
    return _get(jeton, "/patients/me/analyses")["analyses"]