import 'package:flutter_bloc/flutter_bloc.dart';

/// The bottom bar tabs, in display order.
enum AppTab { overview, customers, quotes, payments }

/// The selected tab. Switch with
/// `context.read<ShellCubit>().go(AppTab.customers)`.
class ShellCubit extends Cubit<AppTab> {
  ShellCubit() : super(AppTab.overview);

  void go(AppTab tab) => emit(tab);
}
