import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:p2p_debt_manager/core/constants/app_constants.dart';
import 'package:p2p_debt_manager/core/utils/logger.dart';
import 'package:p2p_debt_manager/network/p2p_message.dart';

typedef MessageHandler = Future<void> Function(
    P2PMessage message, Socket client);

class SocketService {
  ServerSocket? _server;
  final Map<String, Socket> _connectedPeers = {};
  final _messageController = StreamController<P2PMessage>.broadcast();
  MessageHandler? _messageHandler;

  Stream<P2PMessage> get messages => _messageController.stream;
  bool get isRunning => _server != null;

  void setMessageHandler(MessageHandler handler) {
    _messageHandler = handler;
  }

  Future<void> startServer({int port = AppConstants.defaultPort}) async {
    try {
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, port);
      appLogger.i('Socket server started on port $port');

      _server!.listen(
        _handleIncomingConnection,
        onError: (error) {
          appLogger.e('Server error', error: error);
        },
      );
    } catch (e) {
      appLogger.e('Failed to start server on port $port', error: e);
      rethrow;
    }
  }

  void _handleIncomingConnection(Socket client) {
    final address = '${client.remoteAddress.address}:${client.remotePort}';
    appLogger.i('New connection from $address');

    final buffer = StringBuffer();

    client.listen(
      (data) {
        buffer.write(utf8.decode(data));
        _processBuffer(buffer, client);
      },
      onError: (error) {
        appLogger.e('Connection error from $address', error: error);
        _removeClient(client);
      },
      onDone: () {
        appLogger.i('Connection closed from $address');
        _removeClient(client);
      },
    );
  }

  void _processBuffer(StringBuffer buffer, Socket client) {
    final content = buffer.toString();
    // Messages are delimited by newlines
    final lines = content.split('\n');

    // Process all complete messages (all except possibly the last one)
    for (int i = 0; i < lines.length - 1; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      try {
        final message = P2PMessage.decode(line);
        _messageController.add(message);
        _messageHandler?.call(message, client);
      } catch (e) {
        appLogger.e('Failed to parse message', error: e);
      }
    }

    // Keep the incomplete last part in the buffer
    buffer.clear();
    if (lines.last.isNotEmpty) {
      buffer.write(lines.last);
    }
  }

  void _removeClient(Socket client) {
    _connectedPeers.removeWhere((key, value) => value == client);
    try {
      client.close();
    } catch (_) {}
  }

  Future<Socket?> connectToPeer(String host, int port) async {
    try {
      final peerKey = '$host:$port';
      if (_connectedPeers.containsKey(peerKey)) {
        return _connectedPeers[peerKey];
      }

      final socket = await Socket.connect(
        host,
        port,
        timeout: AppConstants.handshakeTimeout,
      );

      _connectedPeers[peerKey] = socket;

      final buffer = StringBuffer();
      socket.listen(
        (data) {
          buffer.write(utf8.decode(data));
          _processBuffer(buffer, socket);
        },
        onError: (error) {
          appLogger.e('Peer connection error', error: error);
          _connectedPeers.remove(peerKey);
        },
        onDone: () {
          _connectedPeers.remove(peerKey);
        },
      );

      appLogger.i('Connected to peer at $peerKey');
      return socket;
    } catch (e) {
      appLogger.e('Failed to connect to peer at $host:$port', error: e);
      return null;
    }
  }

  Future<void> sendMessage(Socket socket, P2PMessage message) async {
    try {
      socket.write('${message.encode()}\n');
      await socket.flush();
    } catch (e) {
      appLogger.e('Failed to send message', error: e);
    }
  }

  Future<void> broadcastMessage(P2PMessage message) async {
    for (final socket in _connectedPeers.values) {
      await sendMessage(socket, message);
    }
  }

  Future<void> stop() async {
    for (final socket in _connectedPeers.values) {
      try {
        socket.close();
      } catch (_) {}
    }
    _connectedPeers.clear();
    await _server?.close();
    _server = null;
    appLogger.i('Socket service stopped');
  }

  void dispose() {
    _messageController.close();
    stop();
  }
}
