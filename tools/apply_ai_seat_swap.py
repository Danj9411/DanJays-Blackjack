from pathlib import Path
import sys

root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd()
screen_path = root / 'flutter_app/lib/screens/local_game_screen.dart'
session_path = root / 'flutter_app/lib/local/local_game_session.dart'
test_path = root / 'flutter_app/test/host_ai_seat_management_test.dart'

changes = {}

def replace_once(text, before, after, path):
    if text.count(before) != 1:
        raise RuntimeError(f'Expected one matching block in {path}, found {text.count(before)}')
    return text.replace(before, after, 1)

session = session_path.read_text(encoding='utf-8')
marker = '  String addAiAtSeat(int position, {required int localSeatPosition}) {'
method = '''  /// Move a seated AI into the local player's old seat without touching
  /// participants, bankrolls, wagers, or personality settings.
  void swapAiWithLocalSeat(String id, {
    required int localSeatPosition,
    required int targetSeatPosition,
  }) {
    if (!canManageSeats) {
      throw StateError('Finish the current hand and clear bets before changing seats');
    }
    if (localSeatPosition < 1 || localSeatPosition > 7 ||
        targetSeatPosition < 1 || targetSeatPosition > 7 ||
        localSeatPosition == targetSeatPosition ||
        aiSeatPositions[id] != targetSeatPosition ||
        aiSeatPositions.containsValue(localSeatPosition)) {
      throw ArgumentError.value(targetSeatPosition, 'targetSeatPosition',
          'Invalid AI seat swap');
    }
    aiSeatPositions[id] = localSeatPosition;
  }

'''
session = replace_once(session, marker, method + marker, session_path)
changes[session_path] = session

screen = screen_path.read_text(encoding='utf-8')
screen = replace_once(screen,
    "subtitle: const Text('Remove AI and move here'),",
    "subtitle: const Text('Swap seats with this AI'),", screen_path)
screen = replace_once(screen,
'''    } else if (choice == 'remove' || choice == 'take') {
      _run(() {
        game.removeAi(aiId);
        if (choice == 'take') _localSeatPosition = position;
      });
    }
''',
'''    } else if (choice == 'remove') {
      _run(() => game.removeAi(aiId));
    } else if (choice == 'take') {
      _run(() {
        game.swapAiWithLocalSeat(aiId,
          localSeatPosition: _localSeatPosition,
          targetSeatPosition: position);
        _localSeatPosition = position;
      });
    }
''', screen_path)
changes[screen_path] = screen

tests = test_path.read_text(encoding='utf-8')
tests = replace_once(tests, "void main() {\n", '''void main() {
  test('taking AI seat swaps positions without changing identities or money', () {
    final game = LocalGameSession.create();
    final id = LocalGameSession.aiId;
    final name = game.aiNames[id];
    final personality = game.aiPersonalities[id];
    final membersBefore = {for (final m in game.session.pool.members) m.id: m.balanceUnits};
    final potBefore = game.session.pool.potUnits;
    final participantsBefore = List<String>.of(game.participants);
    game.swapAiWithLocalSeat(id, localSeatPosition: 4, targetSeatPosition: 3);
    expect(game.aiSeatPositions[id], 4);
    expect(game.aiNames[id], name);
    expect(game.aiPersonalities[id], personality);
    expect(game.participants, participantsBefore);
    expect(game.session.pool.potUnits, potBefore);
    expect({for (final m in game.session.pool.members) m.id: m.balanceUnits}, membersBefore);
  });

  test('AI swap rejects invalid seats and active betting without mutation', () {
    final game = LocalGameSession.create();
    final id = LocalGameSession.aiId;
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 3, targetSeatPosition: 3), throwsArgumentError);
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 4, targetSeatPosition: 5), throwsArgumentError);
    expect(game.aiSeatPositions[id], 3);
    game.session.submitBet(LocalGameSession.playerId, game.minimumBetUnits);
    expect(() => game.swapAiWithLocalSeat(id,
      localSeatPosition: 4, targetSeatPosition: 3), throwsStateError);
    expect(game.aiSeatPositions[id], 3);
  });

''', test_path)
changes[test_path] = tests

# Validate every replacement before writing; retain originals for rollback.
originals = {p: p.read_bytes() for p in changes}
try:
    for path, text in changes.items():
        path.write_bytes(text.encode('utf-8'))
    for path, text in changes.items():
        if path.read_bytes() != text.encode('utf-8'):
            raise RuntimeError(f'Verification failed: {path}')
except BaseException:
    for path, data in originals.items():
        path.write_bytes(data)
    raise
print('Updated 3 files; run Flutter analysis/tests and review git diff before commit.')
