import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide night vision, matching the web's `NightVisionProvider`.
///
/// One switch tints every screen red, persists on the device and is reachable
/// from each main destination. See DESIGN.md, "Red Means Night".
const nightVisionKey = 'astrogaze.nightVision.v1';

/// The saved preference, read once in `main` before the first frame so the app
/// never flashes white light on launch. Tests and demo builds start off.
final initialNightVisionProvider = Provider<bool>((_) => false);

final nightVisionProvider = NotifierProvider<NightVisionController, bool>(
  NightVisionController.new,
);

class NightVisionController extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialNightVisionProvider);

  void toggle() => set(!state);

  void set(bool enabled) {
    state = enabled;
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setBool(nightVisionKey, enabled))
        .catchError((Object _) => false);
  }
}

Future<bool> readNightVision() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(nightVisionKey) ?? false;
  } catch (_) {
    return false;
  }
}

/// Maps every pixel to the field-red ramp: white becomes #FF6A5A, greys become
/// darker reds, and photos, maps and illustrations turn red monochrome. Nothing
/// on screen can emit blue or green light while it is on.
const _fieldRed = ColorFilter.matrix([
  .30, .59, .11, 0, 0, //
  .125, .245, .045, 0, 0, //
  .108, .212, .040, 0, 0, //
  0, 0, 0, 1, 0, //
]);

class NightVisionFilter extends ConsumerWidget {
  const NightVisionFilter({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(nightVisionProvider);
    return ColorFiltered(
      // An identity matrix keeps the widget tree stable when toggling, so
      // text fields and scroll positions survive the switch.
      colorFilter: enabled ? _fieldRed : _identity,
      child: child,
    );
  }
}

const _identity = ColorFilter.matrix([
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0, //
  0, 0, 1, 0, 0, //
  0, 0, 0, 1, 0, //
]);

/// The moon button shown in app bars, like the web's "Night vision" toggle.
class NightVisionToggle extends ConsumerWidget {
  const NightVisionToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(nightVisionProvider);
    return Semantics(
      toggled: enabled,
      child: IconButton(
        tooltip: enabled ? 'Turn night vision off' : 'Turn night vision on',
        isSelected: enabled,
        icon: const Icon(Icons.dark_mode_outlined),
        selectedIcon: const Icon(Icons.dark_mode),
        onPressed: () => ref.read(nightVisionProvider.notifier).toggle(),
      ),
    );
  }
}
