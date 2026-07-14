import 'package:flutter/material.dart';

class ChatwootWebEmbed extends StatelessWidget {
  const ChatwootWebEmbed({
    super.key,
    required this.html,
    required this.embedKey,
    this.onReady,
  });

  final String html;
  final String embedKey;
  final VoidCallback? onReady;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
