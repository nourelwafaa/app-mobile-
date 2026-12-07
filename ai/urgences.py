"""Détection déterministe des urgences, exécutée AVANT tout appel au modèle."""
import re
import unicodedata

# À vérifier auprès d'une source officielle algérienne avant la démonstration
NUMEROS = "Protection civile : 14 ou 1021 (numéro vert) · Assistance médicale : 115"

_MEDICAL = [
    r"douleurs?\s+(a|dans|au)\s+(la\s+|le\s+)?(poitrine|thorax|coeur)",
    r"douleurs?\s+thoracique",
    r"\b(mal|difficultes?|impossible)\s+(a|de|pour)\s+respirer",
    r"\b(peux|arrive)\s+(plus|pas)\s+(a\s+)?respirer",
    r"souffle\s+coupe",
    r"(perdu|perte\s+de)\s+connaissance",
    r"evanoui|evanouissement",
    r"convulsion|crise\s+d\s*epilepsie",
    r"paralysie|visage\s+(qui\s+)?(tombe|s\s*affaisse)|bouche\s+deviee",
    r"(crache|vomi|vomis)\s+(du\s+)?sang|vomissements?\s+de\s+sang",
]
_SUICIDE = [
    r"suicid",
    r"envie\s+de\s+mourir|(veux|veut)\s+mourir|vouloir\s+mourir",
    r"(veux|veut)\s+plus\s+vivre|plus\s+envie\s+de\s+vivre",
    r"mettre\s+fin\s+a\s+(mes|ma)\s+(jours|vie)|en\s+finir\s+avec\s+la\s+vie",
    r"me\s+faire\s+du\s+mal",
]

_PATRONS = {
    "suicide": [re.compile(p) for p in _SUICIDE],
    "medical": [re.compile(p) for p in _MEDICAL],
}

MESSAGES = {
    "medical": (
        "Ce que vous décrivez peut être une urgence. Appelez dès maintenant les secours "
        f"({NUMEROS}) ou rendez-vous aux urgences les plus proches. "
        "Si possible, ne restez pas seul(e) et prévenez une personne de votre entourage. "
        "LupIA ne peut pas évaluer une urgence."
    ),
    "suicide": (
        "Je suis vraiment désolée que vous traversiez un moment aussi douloureux. "
        "Votre sécurité est la priorité : si vous pensez à vous faire du mal ou si vous êtes en danger "
        f"immédiat, appelez dès maintenant les secours ({NUMEROS}) ou rendez-vous aux urgences les plus "
        "proches. Ne restez pas seul(e) : contactez maintenant une personne de confiance de votre "
        "entourage ou votre médecin, et demandez-lui de rester avec vous."
    ),
}


def _normaliser(texte):
    texte = texte.lower().replace("œ", "oe")
    texte = "".join(c for c in unicodedata.normalize("NFKD", texte) if not unicodedata.combining(c))
    texte = re.sub(r"[^a-z0-9\s]", " ", texte)
    return re.sub(r"\s+", " ", texte).strip()


def detecter(message):
    """Retourne 'suicide', 'medical' ou None."""
    texte = _normaliser(message)
    for type_urgence, patrons in _PATRONS.items():
        if any(p.search(texte) for p in patrons):
            return type_urgence
    return None