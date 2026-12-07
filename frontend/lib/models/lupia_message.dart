/// Un message de la conversation avec LupIA.
class LupiaMessage {
  final String texte;
  final bool deMoi;
  final String heure; // "HH:MM"
  final List<String> sources;
  LupiaMessage(this.texte, this.deMoi, this.heure, {this.sources = const []});
}

/// Réponse de LupIA à un message.
class LupiaReponse {
  final String texte;
  final List<String> sources;
  LupiaReponse(this.texte, this.sources);
}