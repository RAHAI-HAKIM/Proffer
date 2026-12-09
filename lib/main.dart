import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.production();
  runApp(ProfferApp(services: services));
}
