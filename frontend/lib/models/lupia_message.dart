/// Un message de la conversation avec LupIA.
class LupiaMessage {
  final String texte;
  final bool deMoi;
  final String heure; // "HH:MM"
  LupiaMessage(this.texte, this.deMoi, this.heure);
}