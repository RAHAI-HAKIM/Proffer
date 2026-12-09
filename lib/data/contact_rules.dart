abstract interface class ContactDeleteRules {
  Future<void> deleteContact(String id);
}

class ContactInUseException implements Exception {
  const ContactInUseException();

  String get message => 'This contact has quotes or projects';

  @override
  String toString() => message;
}
