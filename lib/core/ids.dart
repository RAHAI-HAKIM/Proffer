int _counter = 0;

/// A unique id for a newly created record.
String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_counter++}';
