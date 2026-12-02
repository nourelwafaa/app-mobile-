import '../core/api_client.dart';
import '../models/lupia_message.dart';

/// Appels au backend pour LupIA.
/// Utilise l'ApiClient de AuthProvider (il contient déjà le token).
class LupiaService {
  final ApiClient api;
  LupiaService(this.api);

  /// Ajoute sous la réponse la liste des documents cités.
  /// (Affichage riche avec liens prévu plus tard dans ChatView.)
  static String _avecSources(String texte, dynamic sources) {
    if (sources is! List || sources.isEmpty) return texte;
    final lignes = sources.map((s) {
      final m = s as Map<String, dynamic>;
      final numeros = (m['numeros'] as List?)?.join(', ') ?? '';
      return '[$numeros] ${m['titre']}, p. ${m['page']}';
    }).join('\n');
    return '$texte\n\nSources :\n$lignes';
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
      final texte = _avecSources(j['texte'].toString(), j['sources']);
      return LupiaMessage(texte, j['de_moi'] == true, heure);
    }).toList();
  }

  /// POST /api/patients/me/lupia/chat -> réponse de LupIA (avec ses sources)
  Future<String> envoyer(String message) async {
    final data = await api.post(
      '/patients/me/lupia/chat',
      {'message': message},
      timeout: const Duration(seconds: 60),
    );
    return _avecSources(data['reponse'].toString(), data['sources']);
  }
}