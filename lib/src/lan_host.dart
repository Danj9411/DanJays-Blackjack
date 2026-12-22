import 'dart:convert';
import 'dart:io';

import 'lan_invites.dart';
import 'lan_table_snapshot.dart';
import 'table_projection.dart';

/// LAN transport for invitation admission and read-only player table views.
/// Player actions are not accepted yet.
class LanHost {
  final ServerSocket _server;
  final LanInvites invites;
  final TableView Function(String playerId)? tableForPlayer;
  final Set<Socket> _clients = {};
  final Map<Socket, String> _seats = {};
  bool _closed = false;

  LanHost._(this._server, this.invites, this.tableForPlayer) {
    _server.listen(_accept);
  }

  int get port => _server.port;
  InternetAddress get address => _server.address;
  int get connectionCount => _clients.length;
  int get joinedCount => _seats.length;

  static Future<LanHost> start({
    InternetAddress? address,
    int port = 0,
    LanInvites? invites,
    TableView Function(String playerId)? tableForPlayer,
  }) async {
    if (port < 0 || port > 65535) {
      throw ArgumentError.value(port, 'port');
    }
    final server = await ServerSocket.bind(
        address ?? InternetAddress.loopbackIPv4, port);
    return LanHost._(server, invites ?? LanInvites(), tableForPlayer);
  }

  void _accept(Socket socket) {
    if (_closed) {
      socket.destroy();
      return;
    }
    _clients.add(socket);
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
          if (request is! Map<String, dynamic>) {
            reply = {'type': 'error', 'message': 'Unsupported request'};
          } else if (request['type'] == 'ping' && request.length == 1) {
            reply = {'type': 'pong', 'protocol': 1};
          } else if (request['type'] == 'join' && request.length == 2 &&
              request['invite'] is String) {
            if (_seats.containsKey(socket)) {
              reply = {'type': 'error', 'message': 'Already joined'};
            } else {
              final playerId = invites.redeem(request['invite'] as String);
              if (playerId == null || _seats.containsValue(playerId)) {
                reply = {'type': 'error', 'message': 'Invalid invitation'};
              } else {
                _seats[socket] = playerId;
                reply = {'type': 'joined', 'playerId': playerId};
              }
            }
          } else if (request['type'] == 'get_table' && request.length == 1) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (tableForPlayer == null) {
              reply = {'type': 'error', 'message': 'Table unavailable'};
            } else {
              // The host supplies the identity, never the requesting client.
              reply = LanTableSnapshot.encode(tableForPlayer!(playerId));
            }
          } else {
            reply = {'type': 'error', 'message': 'Unsupported request'};
          }
        } on FormatException {
          reply = {'type': 'error', 'message': 'Invalid JSON'};
        } on ArgumentError {
          reply = {'type': 'error', 'message': 'Table unavailable'};
        } on StateError {
          reply = {'type': 'error', 'message': 'Table unavailable'};
        }
        socket.write('${jsonEncode(reply)}\n');
      },
      onError: (Object _) => socket.destroy(),
      onDone: () {
        _clients.remove(socket);
        _seats.remove(socket);
      },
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
    _seats.clear();
    await _server.close();
  }
}
