import 'package:material_ui/material_ui.dart';
import 'package:solar_iconkit/solar_iconkit.dart';

/// Every icon the app uses. Add new ones here, never use another icon set.
abstract final class AppIcons {
  static const home = SolarIcons.home;
  static const users = SolarIcons.usersGroupRounded;
  static const document = SolarIcons.documentText;
  static const card = SolarIcons.card;
  static const bell = SolarIcons.bell;
  static const phone = SolarIcons.phone;
  static const search = SolarIcons.magnifier;

  /// Three shrinking lines, as drawn on the sort button.
  static const filter = SolarIcons.sort;
  static const add = SolarIcons.add;
  static const close = SolarIcons.close;
  static const calendar = SolarIcons.calendarMinimalistic;
  static const download = SolarIcons.downloadMinimalistic;
  static const arrowRight = SolarIcons.arrowRight;
  static const back = SolarIcons.arrowLeft;
  static const chevronRight = SolarIcons.altArrowRight;
  static const chevronDown = SolarIcons.altArrowDown;
  static const check = SolarIcons.check;
  static const checkCircle = SolarIcons.checkCircle;
  static const clock = SolarIcons.clockCircle;
  static const trend = SolarIcons.courseUp;
  static const more = SolarIcons.menuDots;
  static const settings = SolarIcons.settings;
  static const logout = SolarIcons.logout;
  static const sun = SolarIcons.sun;
  static const moon = SolarIcons.moon;
  static const smartphone = SolarIcons.smartphone;
}

/// A linear Solar icon. Without a [color] it follows the surrounding [IconTheme].
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = 20, this.color});

  /// One of the [AppIcons] constants.
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      SolarIcon(name, style: SolarIconStyle.linear, size: size, color: color);
}
