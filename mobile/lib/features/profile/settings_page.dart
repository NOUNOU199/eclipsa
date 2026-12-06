import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../../core/image_credits.dart';
import '../../core/night_vision.dart';
import '../../shared/models.dart';
import '../../shared/providers.dart';
import '../explore/map_services.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool busy = false;

  Future<void> _apply(Future<void> Function() operation) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await ref.read(workspaceProvider.notifier).apply(operation());
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not save your settings. Try again.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _locationSettings() async {
    final access = ref.read(deviceLocationProvider);
    try {
      final permission = await access.permission();
      if (!mounted) return;
      final open = await confirmAction(
        context,
        title: 'Location access',
        description:
            'Device permission · ${namedEnum(permission)}. You can manage access in your device settings.',
        action: 'Open device settings',
      );
      if (!mounted || !open) return;
      if (!await access.openSettings() && mounted) {
        showMessage(context, 'Open device settings to manage location access.');
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Location settings are unavailable on this device.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(workspaceProvider).requireValue.settings;
    final repository = ref.read(profileRepositoryProvider);
    void save(ObserverSettings next) =>
        _apply(() => repository.saveSettings(next));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: PageBody(
        children: [
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Personal information'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/edit-profile'),
            ),
          ),
          const SectionHeading('Preferences'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Use imperial units'),
                  subtitle: Text(
                    settings.imperial
                        ? 'Miles and Fahrenheit'
                        : 'Kilometers and Celsius',
                  ),
                  value: settings.imperial,
                  onChanged: busy
                      ? null
                      : (value) => save(settings.copyWith(imperial: value)),
                ),
                SwitchListTile(
                  title: const Text('Mission notifications'),
                  subtitle: const Text('Saved preference for future alerts'),
                  value: settings.notifications,
                  onChanged: busy
                      ? null
                      : (value) =>
                            save(settings.copyWith(notifications: value)),
                ),
                SwitchListTile(
                  title: const Text('Night vision'),
                  subtitle: const Text(
                    'Tints every screen red to protect dark-adapted eyes',
                  ),
                  value: ref.watch(nightVisionProvider),
                  onChanged: (value) =>
                      ref.read(nightVisionProvider.notifier).set(value),
                ),
                ListTile(
                  title: const Text('Location permissions'),
                  leading: const Icon(Icons.my_location),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _locationSettings,
                ),
              ],
            ),
          ),
          const SectionHeading('Privacy'),
          Panel(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Allow exact coordinates when sharing'),
              subtitle: const Text(
                'Each publication still asks whether to display coordinates.',
              ),
              value: settings.shareCoordinates,
              onChanged: busy
                  ? null
                  : (value) => save(settings.copyWith(shareCoordinates: value)),
            ),
          ),
          if (ref.watch(hostedWorkspaceProvider) == null)
            const SectionHeading('Demo scenarios'),
          if (ref.watch(hostedWorkspaceProvider) == null)
            DropdownButtonFormField<DemoScenario>(
              initialValue: settings.scenario,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Service scenario'),
              items: [
                for (final scenario in DemoScenario.values)
                  DropdownMenuItem(
                    value: scenario,
                    child: Text(_scenarioLabel(scenario)),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value != null) {
                        save(settings.copyWith(scenario: value));
                      }
                    },
            ),
          const SectionHeading('Application information'),
          Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              title: const Text('AstroGaze 1.0'),
              subtitle: const Text('Licenses and credits'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'AstroGaze',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.blur_circular, size: 38),
                children: [
                  const Text(
                    'Map data © OpenStreetMap contributors. Inter by The Inter Project Authors.',
                  ),
                  const SizedBox(height: 8),
                  for (final image in astronomyImageCredits.keys)
                    ImageCredit(image),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final okay = await confirmAction(
                      context,
                      title: 'Sign out?',
                      description:
                          'Your workspace will be available when you sign in again.',
                      action: 'Sign out',
                    );
                    if (okay && mounted) {
                      await _apply(
                        () => ref.read(authRepositoryProvider).signOut(),
                      );
                    }
                  },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  String _scenarioLabel(DemoScenario scenario) => switch (scenario) {
    DemoScenario.successful => 'Successful evaluation and recommendation',
    DemoScenario.noLocations => 'No suitable locations',
    DemoScenario.failedRequest => 'Failed service request',
    _ => namedEnum(scenario),
  };
}
