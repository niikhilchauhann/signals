/// Runs [task] for every item with at most [limit] tasks in flight at once.
///
/// Results come back in the same order as [items]. A task that throws does not
/// stop the others: its slot holds `null`, and the error goes to [onError].
Future<List<R?>> mapWithConcurrency<T, R>(
  List<T> items,
  int limit,
  Future<R> Function(T item) task, {
  void Function(T item, Object error, StackTrace stack)? onError,
}) async {
  if (limit < 1) throw ArgumentError.value(limit, 'limit', 'must be >= 1');

  final results = List<R?>.filled(items.length, null);
  var next = 0;

  Future<void> worker() async {
    while (next < items.length) {
      final index = next++;
      try {
        results[index] = await task(items[index]);
      } catch (e, st) {
        onError?.call(items[index], e, st);
      }
    }
  }

  final workers = List.generate(
    limit < items.length ? limit : items.length,
    (_) => worker(),
  );
  await Future.wait(workers);
  return results;
}
