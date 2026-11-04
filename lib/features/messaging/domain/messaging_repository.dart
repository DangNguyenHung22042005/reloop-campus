import 'messaging_models.dart';

abstract interface class MessagingRepository {
  List<Conversation> getConversations();

  Map<String, List<ChatMessage>> getMessages();
}
