"""Boucle d'appel d'outils écrite à la main avec le SDK Gemini.

Le modèle demande des outils, notre code les exécute (tools.executer) avec le jeton du patient,
puis renvoie les résultats au modèle, jusqu'à ce qu'il écrive sa réponse finale.
"""
import time

from google.genai import types

import tools

MAX_TOURS = 3  # nombre maximal d'allers-retours avec des outils (quota : 15 requêtes/min)
ESSAIS_503 = 3  # Gemini surchargé (503 UNAVAILABLE) : on réessaie avant d'abandonner


def _generer(client, modele, contents, config):
    """generate_content, avec de nouveaux essais (1 s, puis 2 s) si Gemini est surchargé."""
    for essai in range(ESSAIS_503):
        try:
            return client.models.generate_content(model=modele, contents=contents, config=config)
        except Exception as e:
            surcharge = "503" in str(e) or "UNAVAILABLE" in str(e)
            if not surcharge or essai == ESSAIS_503 - 1:
                raise
            print(f"[LupIA] Gemini surchargé (503), nouvel essai {essai + 2}/{ESSAIS_503}")
            time.sleep(essai + 1)


def _config(instruction, avec_outils):
    return types.GenerateContentConfig(
        system_instruction=instruction,
        temperature=0.2,
        tools=[types.Tool(function_declarations=tools.DECLARATIONS)] if avec_outils else None,
        automatic_function_calling=types.AutomaticFunctionCallingConfig(disable=True),
    )


def _parties(reponse):
    if not reponse.candidates or not reponse.candidates[0].content:
        return []
    return reponse.candidates[0].content.parts or []


def repondre(client, modele, instruction, contents, jeton):
    """Retourne (texte de la réponse, liste des noms d'outils utilisés)."""
    outils_utilises = []
    config = _config(instruction, avec_outils=bool(jeton))

    for _ in range(MAX_TOURS):
        reponse = _generer(client, modele, contents, config)
        appels = [p.function_call for p in _parties(reponse) if p.function_call]
        if not appels:
            return (reponse.text or "").strip(), outils_utilises

        # On garde tel quel le message du modèle (ses demandes d'outils) dans la conversation
        contents.append(reponse.candidates[0].content)
        resultats = []
        for appel in appels:
            outils_utilises.append(appel.name)
            resultat = tools.executer(appel.name, dict(appel.args or {}), jeton)
            resultats.append(types.Part.from_function_response(name=appel.name, response=resultat))
        contents.append(types.Content(role="user", parts=resultats))

    # Trop d'allers-retours : on demande la réponse finale sans outils
    reponse = _generer(client, modele, contents, _config(instruction, avec_outils=False))
    return (reponse.text or "").strip(), outils_utilises