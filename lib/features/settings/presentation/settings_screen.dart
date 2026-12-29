import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_assistant/core/services/calendar_status_service.dart';
import 'package:mobile_assistant/core/services/event_calendar.dart';
import 'package:mobile_assistant/core/services/feedback_links.dart';
import 'package:mobile_assistant/core/services/inference_service.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/settings/presentation/calendar_picker.dart';
import 'package:mobile_assistant/features/settings/presentation/settings_provider.dart';
import 'package:mobile_assistant/l10n/app_localizations.dart';
import 'package:mobile_assistant/main.dart';
import 'package:mobile_assistant/shared/models/user_profile.dart';
import 'package:share_plus/share_plus.dart';

/// Loads calendar integration status. Refetch on demand via [ref.refresh].
final calendarStatusProvider = FutureProvider<CalendarStatusResult>((
  ref,
) async {
  return CalendarStatusService.instance.checkStatus();
});

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(settingsProvider);
    final state = stateAsync.value ?? const SettingsState();
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final sp = Specimen.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    final modelLoaded = InferenceService.instance.isLocalModelLoaded;

    return Scaffold(
      appBar: AppBar(toolbarHeight: 64, title: Text(l10n.settings)),
      body: state.isBusy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                if (state.userProfile != null)
                  _ProfileCard(profile: state.userProfile!),

                const _Section('Appearance'),
                _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.contrast_rounded),
                      title: const Text('Theme'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                            ),
                          ],
                          selected: {state.themeMode},
                          onSelectionChanged: (s) {
                            notifier.setThemeMode(s.first);
                            MyApp.of(context).changeTheme(s.first);
                          },
                        ),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.record_voice_over_outlined),
                      title: const Text('Read replies aloud'),
                      value: state.isTtsEnabled,
                      onChanged: notifier.toggleTts,
                    ),
                  ],
                ),

                const _Section('Assistant'),
                _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.memory_rounded),
                      title: const Text('Where it thinks'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 'local', label: Text('Phone')),
                            ButtonSegment(
                              value: 'hybrid',
                              label: Text('Hybrid'),
                            ),
                            ButtonSegment(value: 'cloud', label: Text('Cloud')),
                          ],
                          selected: {state.inferenceStrategy},
                          onSelectionChanged: (s) =>
                              notifier.setInferenceStrategy(s.first),
                        ),
                      ),
                    ),
                    if (state.inferenceStrategy == 'local' && !modelLoaded)
                      ListTile(
                        leading: Icon(
                          Icons.warning_amber_rounded,
                          color: sp.warning,
                        ),
                        title: const Text('No on-phone model yet'),
                        subtitle: const Text(
                          'Download the model below, or switch to Hybrid or '
                          'Cloud.',
                        ),
                      ),
                    if (state.modelDownloadComplete)
                      const ListTile(
                        leading: Icon(Icons.restart_alt_rounded),
                        title: Text('Download complete'),
                        subtitle: Text('Restart the app to load the model.'),
                      )
                    else if (state.isDownloadingModel)
                      ListTile(
                        leading: const Icon(Icons.downloading_rounded),
                        title: const Text('Downloading Gemma (1.35 GB)'),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: LinearProgressIndicator(
                            value: state.downloadProgress / 100,
                          ),
                        ),
                        trailing: Text(
                          '${state.downloadProgress}%',
                          style: Theme.of(context).textTheme.labelLarge!
                              .copyWith(fontFeatures: AppTheme.tabular),
                        ),
                      )
                    else if (modelLoaded)
                      ListTile(
                        leading: const Icon(Icons.offline_bolt_outlined),
                        title: const Text('On-phone model ready'),
                        subtitle: const Text('Gemma works without internet.'),
                        trailing: IconButton(
                          tooltip: 'Delete model',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: cs.error,
                          ),
                          onPressed: () => _confirm(
                            context,
                            title: 'Delete the on-phone model?',
                            body:
                                'This frees 1.35 GB. You can download it again '
                                'later.',
                            action: 'Delete',
                            onConfirm: notifier.deleteGemmaModel,
                          ),
                        ),
                      )
                    else
                      ListTile(
                        leading: const Icon(Icons.download_rounded),
                        title: const Text('Download on-phone model'),
                        subtitle: const Text(
                          'Gemma, 1.35 GB. Use Wi-Fi. Lets the assistant work '
                          'offline.',
                        ),
                        onTap: notifier.downloadGemmaModel,
                      ),
                  ],
                ),

                const _Section('Calendar'),
                const _Group(children: [_CalendarIntegrationCard()]),

                _Section(l10n.privacySecurity),
                _Group(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.fingerprint_rounded),
                      title: Text(l10n.appLock),
                      subtitle: const Text(
                        'Ask for fingerprint or PIN on open',
                      ),
                      value: state.isAppLockEnabled,
                      onChanged: notifier.toggleAppLock,
                    ),
                    ListTile(
                      leading: const Icon(Icons.ios_share_rounded),
                      title: const Text('Export a backup'),
                      subtitle: const Text('Your tasks, notes and documents'),
                      onTap: () async {
                        try {
                          final path = await notifier.exportData();
                          // ignore: deprecated_member_use
                          await Share.shareXFiles([
                            XFile(path),
                          ], text: 'Mobile Assistant backup');
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Export failed: $e')),
                          );
                        }
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: cs.error,
                      ),
                      title: Text(
                        'Delete all data',
                        style: TextStyle(color: cs.error),
                      ),
                      subtitle: const Text(
                        'Tasks, chats, memories and documents',
                      ),
                      onTap: () => _confirm(
                        context,
                        title: 'Delete everything?',
                        body:
                            'All tasks, chat history, memories and documents '
                            'are removed from this phone. This cannot be '
                            'undone.',
                        action: 'Delete everything',
                        onConfirm: () async {
                          try {
                            await notifier.deleteAllData();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('All data deleted')),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Delete failed: $e')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),

                const _Section('Help and feedback'),
                _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.bug_report_outlined),
                      title: const Text('Report a problem'),
                      subtitle: const Text('Opens a short form on GitHub'),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openIssueForm(
                        context,
                        ref,
                        template: 'bug_report.yml',
                        inferenceStrategy: state.inferenceStrategy,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.lightbulb_outline_rounded),
                      title: const Text('Suggest an idea'),
                      subtitle: const Text('Opens a short form on GitHub'),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                      onTap: () => _openIssueForm(
                        context,
                        ref,
                        template: 'suggestion.yml',
                      ),
                    ),
                  ],
                ),

                const _Section('About'),
                _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('Version'),
                      trailing: Text(
                        ref.watch(appVersionProvider).value ?? '',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.article_outlined),
                      title: const Text('Open-source licences'),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'Mobile Assistant',
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  static Future<void> _openIssueForm(
    BuildContext context,
    WidgetRef ref, {
    required String template,
    String? inferenceStrategy,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final version = await ref.read(appVersionProvider.future);
    final opened = await openInBrowser(
      issueFormUri(
        template: template,
        version: version,
        inferenceStrategy: inferenceStrategy,
      ),
    );
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'No browser found. Open github.com/usama-codes/mobile-assistant/issues instead.',
          ),
        ),
      );
    }
  }

  static void _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
      child: Text(title.toUpperCase(), style: AppTheme.typedKey(context)),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const Divider(indent: 56),
            c,
          ],
        ],
      ),
    );
  }
}

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final initial = profile.name.isNotEmpty
        ? profile.name[0].toUpperCase()
        : '?';
    final key = profile.apiKey;
    final masked = key.isEmpty
        ? 'Not set, on-phone only'
        : key.length > 8
        ? '${key.substring(0, 4)}…${key.substring(key.length - 4)}'
        : '••••';

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: cs.primaryContainer,
                    foregroundColor: cs.onPrimaryContainer,
                    child: Text(
                      initial,
                      style: t.titleLarge!.copyWith(
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name, style: t.titleMedium),
                        if (profile.email.isNotEmpty)
                          Text(profile.email, style: t.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 88,
                    child: Text(
                      'GEMINI KEY',
                      style: AppTheme.typedKey(context),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      masked,
                      style: t.bodyMedium!.copyWith(
                        color: cs.onSurface,
                        fontFeatures: AppTheme.tabular,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showEditProfileSheet(context, ref),
                    child: const Text('Edit'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditProfileSheet(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController(text: profile.name);
    final emailCtrl = TextEditingController(text: profile.email);
    final apiKeyCtrl = TextEditingController(text: profile.apiKey);
    final formKey = GlobalKey<FormState>();
    var obscureApiKey = true;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24,
            0,
            24,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit profile',
                  style: Theme.of(ctx).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email (optional)',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: apiKeyCtrl,
                  obscureText: obscureApiKey,
                  decoration: InputDecoration(
                    labelText: 'Gemini API key (optional)',
                    helperText: 'Leave empty to keep everything on the phone.',
                    suffixIcon: IconButton(
                      tooltip: obscureApiKey ? 'Show key' : 'Hide key',
                      icon: Icon(
                        obscureApiKey
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => obscureApiKey = !obscureApiKey),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    ref
                        .read(settingsProvider.notifier)
                        .updateProfile(
                          profile.copyWith(
                            name: nameCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            apiKey: apiKeyCtrl.text.trim(),
                          ),
                        );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Calendar Integration Card ──────────────────────────────────────────────

class _CalendarIntegrationCard extends ConsumerWidget {
  const _CalendarIntegrationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(calendarStatusProvider);
    final cs = Theme.of(context).colorScheme;

    return statusAsync.when(
      loading: () => const ListTile(
        leading: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        title: Text('Checking calendar…'),
      ),
      error: (_, _) => ListTile(
        leading: Icon(Icons.error_outline_rounded, color: cs.error),
        title: const Text('Could not check the calendar'),
      ),
      data: (status) {
        final icon = status.isReady
            ? Icons.event_available_outlined
            : status.issue == CalendarIssue.noPermission
            ? Icons.lock_outline_rounded
            : Icons.calendar_month_outlined;
        return ListTile(
          leading: Icon(icon),
          title: Text(status.isReady ? 'New events go to' : 'Phone calendar'),
          subtitle: Text(status.description),
          onTap: status.isReady
              ? () async {
                  final id = await showCalendarPicker(
                    context,
                    calendars: status.calendars,
                    selectedId: status.targetId,
                  );
                  if (id == null) return;
                  await chooseCalendar(id);
                  ref.invalidate(calendarStatusProvider);
                }
              : null,
          trailing: status.needsAction
              ? FilledButton.tonal(
                  onPressed: () async {
                    if (status.actionMode == CalendarAction.requestPermission) {
                      await CalendarStatusService.instance.requestPermission();
                      ref.invalidate(calendarStatusProvider);
                    } else if (status.actionMode ==
                        CalendarAction.openAccountSettings) {
                      await CalendarStatusService.instance
                          .openAccountSettings();
                    }
                  },
                  child: Text(status.actionLabel ?? 'Fix'),
                )
              : status.isReady
              ? const Icon(Icons.chevron_right_rounded)
              : null,
        );
      },
    );
  }
}
