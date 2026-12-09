/// Un résultat de « Trouver un professionnel »
/// (GET /api/patients/me/recherche?type=...&q=...).
/// type : medecin, pharmacie, clinique ou laboratoire.
class ResultatRecherche {
  final int id;
  final String type;
  final String nom; // médecin : nom complet ; sinon : nom de l'établissement
  final String? specialite; // médecin seulement
  final String? etablissement; // médecin seulement
  final String? adresse;
  final String? ville;
  final double? latitude; // pour la carte (null = pas d'épingle)
  final double? longitude;
  final String? telephone; // établissements seulement
  final String? horaires; // établissements seulement
  final bool suitPatient; // médecin qui me suit déjà (messagerie possible)

  const ResultatRecherche({
    required this.id,
    required this.type,
    required this.nom,
    this.specialite,
    this.etablissement,
    this.adresse,
    this.ville,
    this.latitude,
    this.longitude,
    this.telephone,
    this.horaires,
    this.suitPatient = false,
  });

  bool get estMedecin => type == 'medecin';

  bool get aPosition => latitude != null && longitude != null;

  /// « Dr Karim Martin » pour un médecin, le nom sinon.
  String get titre => estMedecin ? 'Dr $nom' : nom;

  factory ResultatRecherche.fromJson(Map<String, dynamic> j) =>
      ResultatRecherche(
        id: (j['id'] as num).toInt(),
        type: (j['type'] as String?) ?? 'medecin',
        nom: (j['nom'] as String?) ?? '',
        specialite: j['specialite'] as String?,
        etablissement: j['etablissement'] as String?,
        adresse: j['adresse'] as String?,
        ville: j['ville'] as String?,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        telephone: j['telephone'] as String?,
        horaires: j['horaires'] as String?,
        suitPatient: j['suit_patient'] == true,
      );
}
