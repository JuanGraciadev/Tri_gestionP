import 'package:flutter/material.dart';
import '../../../../core/config/app_router.dart';
import '../../../../core/config/injection_container.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/panel_scaffold.dart';

class AsistenteIAPage extends StatefulWidget {
  const AsistenteIAPage({super.key});

  @override
  State<AsistenteIAPage> createState() => _AsistenteIAPageState();
}

class _AsistenteIAPageState extends State<AsistenteIAPage> {
  final _msgController = TextEditingController();
  final List<_ChatMsg> _messages = [
    const _ChatMsg(
      text: '¡Hola! Soy el asistente IA de TRIGESTION. Pregúntame sobre productos, inventario, ventas o producción.',
      isUser: false,
    ),
  ];
  bool _sending = false;

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _sending) return;
    _msgController.clear();
    setState(() {
      _messages.add(_ChatMsg(text: text, isUser: true));
      _sending = true;
    });

    try {
      final response = await sl<DioClient>().post(
        ApiConstants.iaChat,
        data: {'mensaje': text, 'message': text},
      );
      if (!mounted) return;
      final body = response.data;
      final reply = body is Map
          ? (body['respuesta'] ?? body['reply'] ?? body['message'] ?? 'Sin respuesta').toString()
          : body.toString();
      setState(() {
        _messages.add(_ChatMsg(text: reply, isUser: false));
        _sending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          const _ChatMsg(
            text: 'No pude conectarme con el asistente IA en este momento.',
            isUser: false,
          ),
        );
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelScaffold(
      title: 'Asistente IA',
      subtitle: 'Consultas inteligentes del negocio',
      currentRoute: AppRouter.asistenteIa,
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                return Align(
                  alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: m.isUser ? AppTheme.primaryDarkColor : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: m.isUser ? null : Border.all(color: AppTheme.borderColor),
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(
                        color: m.isUser ? Colors.white : AppTheme.textPrimaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(minHeight: 2),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      decoration: const InputDecoration(
                        hintText: 'Escribe tu consulta...',
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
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

class _ChatMsg {
  final String text;
  final bool isUser;

  const _ChatMsg({required this.text, required this.isUser});
}
