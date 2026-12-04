import 'package:flutter/widgets.dart';
import 'society_state.dart';

/// InheritedNotifier wrapper exposing [SocietyState] across the widget tree.
class StateScope extends InheritedNotifier<SocietyState> {
  const StateScope({
    super.key,
    required SocietyState state,
    required super.child,
  }) : super(notifier: state);

  static SocietyState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StateScope>();
    assert(scope != null, 'StateScope not found in widget tree.');
    return scope!.notifier!;
  }

  static SocietyState read(BuildContext context) {
    final element = context.getElementForInheritedWidgetOfExactType<StateScope>();
    final widget = element?.widget as StateScope?;
    assert(widget != null, 'StateScope not found in widget tree.');
    return widget!.notifier!;
  }
}
