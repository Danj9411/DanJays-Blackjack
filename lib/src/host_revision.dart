/// In-memory authoritative revision shared by the host command router and
/// lifecycle coordinator. Both must receive the same instance.
class HostRevision {
  int _value = 0;
  int get value => _value;

  /// Call only after an authoritative state transition succeeds.
  int advance() => ++_value;
}
