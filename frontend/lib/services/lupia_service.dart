import '../core/api_client.dart';
import '../models/lupia_message.dart';

/// Appels au backend pour LupIA.
/// Utilise l'ApiClient de AuthProvider (il contient déjà le token).
class LupiaService {
  final ApiClient api;
  LupiaService(this.api);

  /// ["[1, 2] Titre, p. 57", ...] à partir du champ `sources` du backend.
  static List<String> _formaterSources(dynamic sources) {
    if (sources is! List) return [];
    return sources.map((s) {
      final m = s as Map<String, dynamic>;
      final numeros = (m['numeros'] as List?)?.join(', ') ?? '';
      return '[$numeros] ${m['titre']}, p. ${m['page']}';
    }).toList();
  }

  /// GET /api/patients/me/lupia/historique
  Future<List<LupiaMessage>> getHistorique() async {
    final data = await api.get('/patients/me/lupia/historique');
    final liste = (data['messages'] as List?) ?? [];
    return liste.map((m) {
      final j = m as Map<String, dynamic>;
      final date = (j['date'] ?? '').toString();
      // "2026-11-30T15:14:35" -> "15:14"
      final heure = date.length >= 16 ? date.substring(11, 16) : '';
      return LupiaMessage(
        j['texte'].toString(),
        j['de_moi'] == true,
        heure,
        sources: _formaterSources(j['sources']),
      );
    }).toList();
  }

  /// POST /api/patients/me/lupia/chat
  Future<LupiaReponse> envoyer(String message) async {
    final data = await api.post(
      '/patients/me/lupia/chat',
      {'message': message},
      timeout: const Duration(seconds: 60),
    );
    return LupiaReponse(
        data['reponse'].toString(), _formaterSources(data['sources']));
  }
}