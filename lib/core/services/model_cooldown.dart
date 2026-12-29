/// Remembers which Gemini models stalled recently, so that the next replies
/// don't sit out the same timeout again.
class ModelCooldown {
  ModelCooldown({DateTime Function() now = DateTime.now}) : _now = now;

  static const duration = Duration(minutes: 5);

  final DateTime Function() _now;
  final _until = <String, DateTime>{};

  void stalled(String model) => _until[model] = _now().add(duration);

  /// [models] with the recently stalled ones moved to the end. None is dropped:
  /// one is still worth asking when all the others fail.
  List<String> order(List<String> models) {
    bool cooling(String model) => _until[model]?.isAfter(_now()) ?? false;
    return [
      ...models.where((model) => !cooling(model)),
      ...models.where(cooling),
    ];
  }

  void clear() => _until.clear();
}

/// Shared by every request the app makes.
final modelCooldown = ModelCooldown();
