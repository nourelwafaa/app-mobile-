import '../core/api_client.dart';
import '../models/lupia_message.dart';

/// Appels au backend pour LupIA.
/// Utilise l'ApiClient de AuthProvider (il contient déjà le token).
class LupiaService {
  final ApiClient api;
  LupiaService(this.api);

  /// GET /api/patients/me/lupia/historique
  Future<List<LupiaMessage>> getHistorique() async {
    final data = await api.get('/patients/me/lupia/historique');
    final liste = (data['messages'] as List?) ?? [];
    return liste.map((m) {
      final j = m as Map<String, dynamic>;
      final date = (j['date'] ?? '').toString();
      // "2026-11-30T15:14:35" -> "15:14"
      final heure = date.length >= 16 ? date.substring(11, 16) : '';
      return LupiaMessage(j['texte'].toString(), j['de_moi'] == true, heure);
    }).toList();
  }

  /// POST /api/patients/me/lupia/chat -> texte de la réponse de LupIA
  Future<String> envoyer(String message) async {
    final data = await api.post(
      '/patients/me/lupia/chat',
      {'message': message},
      timeout: const Duration(seconds: 60),
    );
    return data['reponse'].toString();
  }
}