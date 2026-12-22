import 'dart:convert';
import 'dart:io';

/// Reads newline-delimited UTF-8 without buffering an unbounded partial line.
/// A peer exceeding [maxBytes] is rejected even if it never sends a newline.
Stream<String> lanBoundedLines(Socket socket, {int maxBytes = 4096}) async* {
  final pending = <int>[];
  await for (final chunk in socket) {
    for (final byte in chunk) {
      if (byte == 10) {
        // Match LineSplitter behavior for CRLF messages.
        if (pending.isNotEmpty && pending.last == 13) {
          pending.removeLast();
        }
        yield utf8.decode(pending);
        pending.clear();
      } else {
        if (pending.length >= maxBytes) {
          throw const FormatException('LAN message too large');
        }
        pending.add(byte);
      }
    }
  }
  // Incomplete messages are deliberately discarded when the peer disconnects.
}
