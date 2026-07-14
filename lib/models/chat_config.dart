class ChatConfig {
  const ChatConfig({
    required this.chatwootBaseUrl,
    required this.websiteToken,
    required this.identifier,
    this.email,
    this.name,
    this.identifierHash,
    this.conversationId,
    this.widgetUrl,
    this.chatEmbedUrl,
    this.widgetValid = true,
    this.widgetError,
    this.sessionWarning,
  });

  final String chatwootBaseUrl;
  final String websiteToken;
  final String identifier;
  final String? email;
  final String? name;
  final String? identifierHash;
  final int? conversationId;
  final String? widgetUrl;
  final String? chatEmbedUrl;
  final bool widgetValid;
  final String? widgetError;
  final String? sessionWarning;

  factory ChatConfig.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    return ChatConfig(
      chatwootBaseUrl: json['chatwootBaseUrl'] as String? ?? '',
      websiteToken: json['websiteToken'] as String? ?? '',
      identifier: user['identifier'] as String? ?? '',
      email: user['email'] as String?,
      name: user['name'] as String?,
      identifierHash: user['identifierHash'] as String?,
      conversationId: json['conversationId'] as int?,
      widgetUrl: json['widgetUrl'] as String?,
      chatEmbedUrl: json['chatEmbedUrl'] as String?,
      widgetValid: json['widgetValid'] as bool? ?? true,
      widgetError: json['widgetError'] as String?,
      sessionWarning: json['sessionWarning'] as String?,
    );
  }

  bool get isValid => chatwootBaseUrl.isNotEmpty && websiteToken.isNotEmpty;
}
