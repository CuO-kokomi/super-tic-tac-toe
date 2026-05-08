import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class WsService {
  WebSocketChannel? _channel;
  String _serverUrl = '';
  Timer? _heartbeatTimer;
  bool _disposed = false;

  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _statusController = StreamController<WsStatus>.broadcast();

  Stream<Map<String, dynamic>> get messageStream => _messageController.stream;
  Stream<WsStatus> get statusStream => _statusController.stream;
  bool get isConnected => _channel != null && !_disposed;

  Future<void> connect(String host, {int port = 8000}) async {
    _serverUrl = 'ws://$host:$port/ws';
    await _doConnect();
  }

  Future<void> _doConnect() async {
    try {
      final uri = Uri.parse(_serverUrl);
      _channel = WebSocketChannel.connect(uri);

      // Wait for connection to actually be ready
      await _channel!.ready;

      _statusController.add(WsStatus.connected);

      _channel!.stream.listen(
        (data) {
          try {
            final parsed = jsonDecode(data as String) as Map<String, dynamic>;
            _messageController.add(parsed);
          } catch (_) {}
        },
        onError: (_) {
          _statusController.add(WsStatus.disconnected);
          _cleanup();
        },
        onDone: () {
          _statusController.add(WsStatus.disconnected);
          _cleanup();
        },
      );

      _startHeartbeat();
    } catch (_) {
      _statusController.add(WsStatus.error);
    }
  }

  void send(Map<String, dynamic> message) {
    if (_channel != null) {
      try {
        _channel!.sink.add(jsonEncode(message));
      } catch (_) {}
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      send({
        'type': 'heartbeat',
        'timestamp': DateTime.now().millisecondsSinceEpoch / 1000.0,
      });
    });
  }

  void _cleanup() {
    _heartbeatTimer?.cancel();
    _channel?.sink.close();
    _channel = null;
  }

  void disconnect() {
    _cleanup();
  }

  void dispose() {
    _disposed = true;
    disconnect();
    _messageController.close();
    _statusController.close();
  }
}

enum WsStatus { connected, disconnected, error }
