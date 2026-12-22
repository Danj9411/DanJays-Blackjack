import 'dart:convert';
import 'dart:io';

import 'lan_invites.dart';
import 'lan_table_snapshot.dart';
import 'table_projection.dart';

/// The host binds each connection to an invited seat. No client player ID is trusted.
class LanHost {
  final ServerSocket _server;
  final LanInvites invites;
  final TableView Function(String playerId)? tableForPlayer;
  final int Function()? currentRevision;
  final Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitAction;
  final Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitSessionCommand;
  /// Handles settlement approvals, choices, and read-only recovery queries.
  final Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitSettlementApproval;
  final void Function()? afterAcceptedCommand;
  final bool Function(String playerId)? admitPlayer;
  final void Function(String playerId)? playerDisconnected;
  final Set<Socket> _clients = {};
  final Map<Socket, String> _seats = {};
  bool _closed = false;

  LanHost._(this._server, this.invites, this.tableForPlayer,
      this.currentRevision, this.submitAction, this.submitSessionCommand,
      this.submitSettlementApproval, this.afterAcceptedCommand,
      this.admitPlayer, this.playerDisconnected) {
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
    int Function()? currentRevision,
    Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitAction,
    Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitSessionCommand,
    Map<String, dynamic> Function(String playerId, Map<String, dynamic> request)? submitSettlementApproval,
    void Function()? afterAcceptedCommand,
    bool Function(String playerId)? admitPlayer,
    void Function(String playerId)? playerDisconnected,
  }) async {
    if (port < 0 || port > 65535) {
      throw ArgumentError.value(port, 'port');
    }
    final server = await ServerSocket.bind(address ?? InternetAddress.loopbackIPv4, port);
    return LanHost._(server, invites ?? LanInvites(), tableForPlayer,
        currentRevision, submitAction, submitSessionCommand,
        submitSettlementApproval, afterAcceptedCommand,
        admitPlayer, playerDisconnected);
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
              if (playerId == null || _seats.containsValue(playerId) ||
                  (admitPlayer != null && !admitPlayer!(playerId))) {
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
              try {
                reply = LanTableSnapshot.encode(tableForPlayer!(playerId));
                if (currentRevision != null) {
                  reply['revision'] = currentRevision!();
                }
              } on ArgumentError {
                reply = {'type': 'error', 'message': 'Table unavailable'};
              } on StateError {
                reply = {'type': 'error', 'message': 'Table unavailable'};
              }
            }
          } else if (request['type'] == 'get_recovery' && request.length == 1) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (submitSettlementApproval == null) {
              reply = {'type': 'error', 'message': 'Recovery unavailable'};
            } else {
              reply = submitSettlementApproval!(playerId, request);
            }
          } else if (request['type'] == 'action' && request.length == 4 &&
              request['commandId'] is String && request['expectedRevision'] is int &&
              request['move'] is String) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (submitAction == null) {
              reply = {'type': 'error', 'message': 'Actions unavailable'};
            } else {
              reply = submitAction!(playerId, request);
              if (reply['type'] == 'action_accepted') {
                afterAcceptedCommand?.call();
              }
            }
          } else if (request['type'] == 'session_command' &&
              (request.length == 4 || request.length == 5) &&
              request['commandId'] is String &&
              request['expectedRevision'] is int && request['kind'] is String &&
              (request.length == 4 ||
                  (request.containsKey('units') && request['units'] is int) ||
                  (request.containsKey('choice') && request['choice'] is String))) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (submitSessionCommand == null) {
              reply = {'type': 'error', 'message': 'Commands unavailable'};
            } else {
              reply = submitSessionCommand!(playerId, request);
              if (reply['type'] == 'command_accepted') {
                afterAcceptedCommand?.call();
              }
            }
          } else if (request['type'] == 'settlement_approval' &&
              request.length == 4 && request['commandId'] is String &&
              request['expectedRevision'] is int && request['units'] is int) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (submitSettlementApproval == null) {
              reply = {'type': 'error', 'message': 'Approvals unavailable'};
            } else {
              reply = submitSettlementApproval!(playerId, request);
            }
          } else if (request['type'] == 'settlement_decision' &&
              request['commandId'] is String &&
              request['expectedRevision'] is int &&
              ((request['decision'] == 'forfeitAndLeave' &&
                  request.length == 4) ||
               (request['decision'] == 'requestAddFunds' &&
                  request.length == 5 && request['units'] is int))) {
            final playerId = _seats[socket];
            if (playerId == null) {
              reply = {'type': 'error', 'message': 'Join required'};
            } else if (submitSettlementApproval == null) {
              reply = {'type': 'error', 'message': 'Decisions unavailable'};
            } else {
              reply = submitSettlementApproval!(playerId, request);
            }
          } else {
            reply = {'type': 'error', 'message': 'Unsupported request'};
          }
        } on FormatException {
          reply = {'type': 'error', 'message': 'Invalid JSON'};
        } on ArgumentError {
          reply = {'type': 'error', 'message': 'Invalid request'};
        } on StateError {
          reply = {'type': 'error', 'message': 'Action rejected'};
        } on Object {
          // A malformed request or unexpected handler failure must not escape
          // the socket listener or expose internal exception details to clients.
          reply = {'type': 'error', 'message': 'Request failed'};
        }
        try {
          socket.write('${jsonEncode(reply)}\n');
        } on SocketException {
          socket.destroy();
        } on StateError {
          socket.destroy();
        }
      },
      onError: (Object _) => socket.destroy(),
      onDone: () {
        _clients.remove(socket);
        final playerId = _seats.remove(socket);
        if (!_closed && playerId != null) {
          playerDisconnected?.call(playerId);
        }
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
