import 'dart:convert';
import 'dart:io';

/// First LAN milestone: a small, newline-delimited JSON connection server.
/// Only health checks are allowed. NO gameplay commands, player identity,
/// bankroll data or private table state are accepted over this socket yet.
class LanHost {
  final ServerSocket _server;
  final Set<Socket> _clients = {};
  bool _closed = false;

  LanHost._(this._server) {
    _server.listen(_accept);
  }

  int get port => _server.port;
  InternetAddress get address => _server.address;
  int get connectionCount => _clients.length;

  /// Bind to a specific local interface. Loopback is the safest test default;
  /// pass InternetAddress.anyIPv4 only when intentionally hosting on a LAN.
  static Future<LanHost> start({
    InternetAddress? address,
    int port = 0,
  }) async {
    if (port < 0 || port > 65535) {
      throw ArgumentError.value(port, 'port');
    }
    final server = await ServerSocket.bind(
        address ?? InternetAddress.loopbackIPv4, port);
    return LanHost._(server);
  }

  void _accept(Socket socket) {
    if (_closed) {
      socket.destroy();
      return;
    }
    _clients.add(socket);
    // Socket streams Uint8List; Utf8Decoder expects Stream<List<int>>.
    socket.cast<List<int>>().transform(utf8.decoder)
        .transform(const LineSplitter()).listen(
      (line) {
        if (line.length > 4096) {
          socket.destroy();
          return;
        }
        Map<String, dynamic> reply;
        try {
          final request = jsonDecode(line);
          if (request is! Map<String, dynamic> ||
              request['type'] != 'ping' || request.length != 1) {
            reply = {'type': 'error', 'message': 'Unsupported request'};
          } else {
            reply = {'type': 'pong', 'protocol': 1};
          }
        } on FormatException {
          reply = {'type': 'error', 'message': 'Invalid JSON'};
        }
        socket.write('${jsonEncode(reply)}\n');
      },
      onError: (Object _) => socket.destroy(),
      onDone: () => _clients.remove(socket),
      cancelOnError: true,
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final socket in _clients.toList()) {
      socket.destroy();
    }
    _clients.clear();
    await _server.close();
  }
}
