import 'package:material_ui/material_ui.dart';

/// For anything that is not built yet, so no button is dead.
void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('Coming soon')));
}
