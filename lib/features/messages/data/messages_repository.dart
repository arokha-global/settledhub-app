import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/json.dart';
import 'messages_models.dart';

/// `/v1/messages` (backend qa branch: src/messages).
class MessagesRepository {
  MessagesRepository([ApiClient? api]) : _api = api;

  final ApiClient? _api;

  ApiClient get _client => _api ?? ApiClient.instance;

  Future<MessagesPage<MessageThread>> threads({int page = 1}) async {
    final body = J.map(
      await _client.get(
        ApiEndpoints.messageThreads,
        query: {'page': page, 'perPage': kThreadPageSize},
      ),
    );
    final meta = J.map(body['meta']);
    return MessagesPage(
      J.maps(body['data']).map(MessageThread.fromJson).toList(),
      hasMore: page < J.integer(meta['totalPages'], 1),
    );
  }

  Future<MessageThread> thread(String id) async => MessageThread.fromJson(
    J.map(J.unwrap(await _client.get(ApiEndpoints.messageThread(id)))),
  );

  /// Newest first, as the API returns them.
  Future<MessagesPage<ChatMessage>> messages(
    String threadId, {
    String? before,
  }) async {
    final body = J.map(
      await _client.get(
        ApiEndpoints.threadMessages(threadId),
        query: {'limit': kMessagePageSize, 'before': before},
      ),
    );
    return MessagesPage(
      J.maps(body['data']).map(ChatMessage.fromJson).toList(),
      hasMore: J.boolean(J.map(body['meta'])['hasMore']),
    );
  }

  Future<ChatMessage> send(String threadId, String text) async =>
      ChatMessage.fromJson(
        J.map(
          J.unwrap(
            await _client.post(
              ApiEndpoints.threadMessages(threadId),
              data: {'body': text},
            ),
          ),
        ),
      );

  /// Starts (or continues) the conversation about a listing; returns the thread id.
  Future<String> start({
    required MessageModule module,
    required String listingId,
    required String text,
  }) async {
    final data = J.map(
      J.unwrap(
        await _client.post(
          ApiEndpoints.messageThreads,
          data: {'module': module.key, 'listingId': listingId, 'body': text},
        ),
      ),
    );
    return J.id(data['_id']);
  }

  Future<void> markRead(String threadId) =>
      _client.patch(ApiEndpoints.threadRead(threadId));

  /// Blocks or unblocks the other person in this conversation.
  Future<void> setBlocked(String threadId, bool blocked) => blocked
      ? _client.post(ApiEndpoints.threadBlock(threadId))
      : _client.delete(ApiEndpoints.threadBlock(threadId));

  Future<void> report(
    String threadId,
    String messageId,
    MessageReportReason reason, {
    String details = '',
  }) => _client.post(
    ApiEndpoints.messageReport(threadId, messageId),
    data: {
      'reason': reason.name,
      if (details.trim().isNotEmpty) 'details': details.trim(),
    },
  );

  Future<int> unreadCount() async => J.integer(
    J.map(J.unwrap(await _client.get(ApiEndpoints.messagesUnread)))['count'],
  );
}
