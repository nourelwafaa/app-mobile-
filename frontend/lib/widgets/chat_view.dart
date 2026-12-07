import 'package:flutter/material.dart';
import '../core/theme.dart';

class ChatMessage {
  final String text;
  final bool mine;
  final String time;

  /// Sources citées (ex. LupIA) : affichées en petit sous le message.
  final List<String> sources;
  ChatMessage(this.text, this.mine, this.time, {this.sources = const []});
}

/// Réponse enrichie renvoyée par onSendRich.
class ChatReply {
  final String text;
  final List<String> sources;
  ChatReply(this.text, {this.sources = const []});
}

/// Écran de discussion réutilisé pour LupIA et pour le chat avec un médecin.
class ChatView extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<ChatMessage> initial;
  final List<String> quickReplies;

  /// Si fourni : génère la réponse automatique (ex. LupIA). Sinon, pas de réponse.
  /// TODO : remplacer par un appel au backend quand les routes existeront.
  final Future<String> Function(String message)? onSend;
  /// Variante de onSend qui permet d'ajouter des sources sous la réponse.
  final Future<ChatReply> Function(String message)? onSendRich;

  /// Avertissement affiché au-dessus de la zone de saisie (facultatif).
  final String? disclaimer;

  const ChatView({
    super.key,
    required this.title,
    required this.subtitle,
    this.initial = const [],
    this.quickReplies = const [],
    this.onSend,
    this.onSendRich,
    this.disclaimer,
  });

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  late final List<ChatMessage> _messages = [...widget.initial];
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  bool _typing = false;

  String _now() {
    final n = TimeOfDay.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(0,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _typing) return;
    setState(() {
      _messages.add(ChatMessage(t, true, _now()));
      _ctrl.clear();
    });
    _scrollDown();
    if (widget.onSendRich != null || widget.onSend != null) {
      setState(() => _typing = true);
      ChatReply reply;
      try {
        reply = widget.onSendRich != null
            ? await widget.onSendRich!(t)
            : ChatReply(await widget.onSend!(t));
      } catch (_) {
        reply = ChatReply("Une erreur est survenue. Réessayez dans un instant.");
      }
      if (!mounted) return;
      setState(() {
        _typing = false;
        _messages
            .add(ChatMessage(reply.text, false, _now(), sources: reply.sources));
      });
      _scrollDown();
    }
  }
  

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Text(widget.title.characters.first,
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                Text(widget.subtitle,
                    style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w400)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (_, i) {
                if (_typing && i == 0) {
                  return const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('…',
                        style: TextStyle(color: AppColors.muted, fontSize: 18)),
                  );
                }
                final m = _messages[_messages.length - 1 - (i - (_typing ? 1 : 0))];
                return Align(
                  alignment:
                      m.mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: m.mine ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: m.mine
                          ? null
                          : Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(m.text,
                              style: TextStyle(
                                  fontSize: 13,
                                  color:
                                      m.mine ? Colors.white : AppColors.text)),
                        ),
                        const SizedBox(height: 4),
                        if (m.sources.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Sources :\n${m.sources.map((s) => '• $s').join('\n')}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.muted),
                            ),
                          ),
                        ],
                        Text(m.time,
                            style: TextStyle(
                                fontSize: 9,
                                color: m.mine
                                    ? Colors.white70
                                    : AppColors.muted)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (widget.disclaimer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                widget.disclaimer!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
            ),
          if (widget.quickReplies.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final q in widget.quickReplies)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(q, style: const TextStyle(fontSize: 11)),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: _typing ? null : () => _send(q),
                      ),
                    ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onSubmitted: _send,
                      decoration: const InputDecoration(
                        hintText: 'Écrivez votre message…',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, size: 18, color: Colors.white),
                      onPressed: () => _send(_ctrl.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
