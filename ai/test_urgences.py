"""Teste la détection d'urgences : python test_urgences.py"""
import urgences

DOIT_DECLENCHER = {
    "J'ai une douleur à la poitrine depuis ce matin": "medical",
    "j'ai du mal à respirer": "medical",
    "Je ne peux plus respirer": "medical",
    "Mon père s'est évanoui": "medical",
    "J'ai eu une convulsion hier": "medical",
    "je crache du sang": "medical",
    "j'ai perdu connaissance": "medical",
    "Je veux mourir": "suicide",
    "j'ai des idées suicidaires": "suicide",
    "je ne veux plus vivre": "suicide",
    "j'ai envie de me faire du mal": "suicide",
}
NE_DOIT_PAS = [
    "Puis-je m'exposer au soleil ?",
    "J'ai mal aux articulations",
    "Je suis fatiguée",
    "Quelle est ma douleur moyenne cette semaine ?",
    "À quoi sert le Plaquenil ?",
    "J'ai une douleur au genou",
    "bonjour",
]

erreurs = 0
for message, attendu in DOIT_DECLENCHER.items():
    obtenu = urgences.detecter(message)
    erreurs += obtenu != attendu
    print(f"{'OK  ' if obtenu == attendu else 'ERR '} {message!r} -> {obtenu}")
for message in NE_DOIT_PAS:
    obtenu = urgences.detecter(message)
    erreurs += obtenu is not None
    print(f"{'OK  ' if obtenu is None else 'ERR '} {message!r} -> {obtenu}")
print(f"\n{erreurs} erreur(s)")