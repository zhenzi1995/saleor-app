import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class ChatwootWebEmbed extends StatefulWidget {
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
  State<ChatwootWebEmbed> createState() => _ChatwootWebEmbedState();
}

class _ChatwootWebEmbedState extends State<ChatwootWebEmbed> {
  static final _registered = <String>{};
  web.EventListener? _messageListener;

  @override
  void initState() {
    super.initState();
    _registerView();
    _messageListener = _onMessage.toJS;
    web.window.addEventListener('message', _messageListener!);
  }

  @override
  void dispose() {
    if (_messageListener != null) {
      web.window.removeEventListener('message', _messageListener!);
    }
    super.dispose();
  }

  void _onMessage(web.Event event) {
    if (event is! web.MessageEvent) return;
    final data = event.data;
    if (data == 'ready' || data == 'chatwoot:ready') {
      widget.onReady?.call();
    }
  }

  void _registerView() {
    if (_registered.contains(widget.embedKey)) return;
    _registered.add(widget.embedKey);

    ui_web.platformViewRegistry.registerViewFactory(widget.embedKey, (_) {
      final iframe = web.HTMLIFrameElement()
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'microphone; camera; clipboard-write';

      final blobParts = [widget.html.toJS].toJS;
      final blob = web.Blob(
        blobParts,
        web.BlobPropertyBag(type: 'text/html'),
      );
      iframe.src = web.URL.createObjectURL(blob);
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: widget.embedKey);
  }
}
