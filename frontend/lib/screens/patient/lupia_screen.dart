import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../models/lupia_message.dart';
import '../../providers/auth_provider.dart';
import '../../services/lupia_service.dart';
import '../../widgets/chat_view.dart';

/// Assistant LupIA : POST /api/patients/me/lupia/chat
/// L'historique est rechargé avec GET /api/patients/me/lupia/historique.
class LupiaScreen extends StatefulWidget {
  const LupiaScreen({super.key});

  @override
  State<LupiaScreen> createState() => _LupiaScreenState();
}

class _LupiaScreenState extends State<LupiaScreen> {
  late final LupiaService _service;
  late final Future<List<LupiaMessage>> _historique;

  @override
  void initState() {
    super.initState();
    _service = LupiaService(context.read<AuthProvider>().api);
    _historique = _service.getHistorique();
  }

  String _maintenant() {
    final n = TimeOfDay.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<LupiaMessage>>(
      future: _historique,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(title: const Text('LupIA')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        // Si l'historique ne se charge pas, on ouvre quand même le chat
        final anciens = snap.data ?? const <LupiaMessage>[];
        final initial = anciens.isEmpty
            ? [
                ChatMessage(
                    "Bonjour, je suis LupIA, votre assistante. Comment vous sentez-vous aujourd'hui ?",
                    false,
                    _maintenant()),
              ]
            : [
                for (final m in anciens)
                  ChatMessage(m.texte, m.deMoi, m.heure, sources: m.sources)
              ];

        return ChatView(
          title: 'LupIA',
          subtitle: 'En ligne',
          initial: initial,
          quickReplies: const ['Rappel médicament', 'Suivre mes symptômes'],
          disclaimer: "LupIA ne remplace pas l'avis de votre médecin.",
          onSendRich: (msg) async {
            try {
              final r = await _service.envoyer(msg);
              return ChatReply(r.texte, sources: r.sources);
            } on ApiException catch (e) {
              return ChatReply(e.message);
            } catch (_) {
              return ChatReply("Une erreur est survenue. Réessayez dans un instant.");
            }
          },
        );
      },
    );
  }
}