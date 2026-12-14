/// Pesan obrolan AI: objek bisnis murni, tanpa Flutter import.
class AiMessage {
  const AiMessage({
    required this.role,
    required this.text,
    required this.createdAt,
  });

  /// 'user' atau 'assistant'.
  final String role;
  final String text;
  final DateTime createdAt;

  AiMessage copyWith({String? role, String? text, DateTime? createdAt}) {
    return AiMessage(
      role: role ?? this.role,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
