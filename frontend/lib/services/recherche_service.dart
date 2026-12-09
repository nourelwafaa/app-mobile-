import '../core/api_client.dart';
import '../models/professionnel.dart';

/// Appels au backend pour « Trouver un professionnel » (patient).
/// Utilise l'ApiClient de AuthProvider (il contient déjà le token).
class RechercheService {
  final ApiClient api;
  RechercheService(this.api);

  /// Types dans l'ordre des onglets : Médecins, Pharmacies, Cliniques, Labos
  static const types = ['medecin', 'pharmacie', 'clinique', 'laboratoire'];

  /// GET /api/patients/me/recherche?type=...&q=...
  Future<List<ResultatRecherche>> rechercher(String type, String q) async {
    final params = Uri(queryParameters: {
      'type': type,
      if (q.trim().isNotEmpty) 'q': q.trim(),
    }).query;
    final data = await api.get('/patients/me/recherche?$params');
    return ((data['resultats'] as List?) ?? [])
        .map((r) => ResultatRecherche.fromJson(r as Map<String, dynamic>))
        .toList();
  }
}
