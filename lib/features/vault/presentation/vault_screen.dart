import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mobile_assistant/core/theme/app_theme.dart';
import 'package:mobile_assistant/features/documents/domain/models/document_item.dart';
import 'package:mobile_assistant/features/documents/presentation/providers/document_providers.dart';
import 'package:mobile_assistant/features/memory/domain/models/memory_fact.dart';
import 'package:mobile_assistant/features/memory/presentation/providers/memory_providers.dart';
import 'package:mobile_assistant/features/vault/presentation/add_document.dart';
import 'package:mobile_assistant/shared/widgets/empty_state.dart';
import 'package:mobile_assistant/shared/widgets/specimen.dart';

/// Documents and memories the assistant has kept, both stored on the phone.
class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  int _selectedIndex = 0; // 0 = Documents, 1 = Memories

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const Text('Vault'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.description_outlined),
                    label: Text('Documents'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.bookmark_border_rounded),
                    label: Text('Memories'),
                  ),
                ],
                selected: {_selectedIndex},
                onSelectionChanged: (s) =>
                    setState(() => _selectedIndex = s.first),
              ),
            ),
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        child: _selectedIndex == 0
            ? const _DocumentsView(key: ValueKey('docs'))
            : const _InsightsView(key: ValueKey('insights')),
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => addDocument(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add document'),
            )
          : null,
    );
  }
}

/// A list of rows inside one label-white card, with a privacy line after it.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.children, required this.footer});
  final List<Widget> children;
  final String footer;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, c) in children.indexed) ...[
                if (i > 0) const Divider(indent: 56),
                c,
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 0),
          child: Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  footer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Documents ──────────────────────────────────────────────────────────────

class _DocumentsView extends ConsumerWidget {
  const _DocumentsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(documentNotifierProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Documents could not be loaded',
        subtitle: '$e',
      ),
      data: (docs) => docs.isEmpty
          ? const EmptyState(
              icon: Icons.description_outlined,
              title: 'No documents yet',
              subtitle:
                  'Scan a page or pick a PDF and it stays here, encrypted. '
                  'The assistant can then answer questions about it.',
            )
          : _RowCard(
              footer:
                  'Documents are encrypted and stored on this phone. Opening '
                  'one asks for your fingerprint or screen lock. In Hybrid or '
                  'Cloud mode, asking about a document sends its text to '
                  'Gemini.',
              children: [for (final d in docs) _DocumentTile(doc: d)],
            ),
    );
  }
}

class _DocumentTile extends ConsumerWidget {
  const _DocumentTile({required this.doc});
  final DocumentItem doc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: const KindSwatch(kind: ItemKind.document, size: 28),
      title: Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${doc.folder} · ${DateFormat('d MMM yyyy').format(doc.createdAt)}',
        style: Theme.of(context).textTheme.bodySmall!.copyWith(
          fontFeatures: AppTheme.tabular,
        ),
      ),
      trailing: PopupMenuButton<String>(
        tooltip: 'Document options',
        icon: const Icon(Icons.more_vert_rounded),
        onSelected: (v) async {
          if (v == 'view') {
            await _viewDocument(context, doc);
          } else if (v == 'delete') {
            ref.read(documentNotifierProvider.notifier).deleteDocument(doc.id);
          }
        },
        itemBuilder: (ctx) => [
          const PopupMenuItem(
            value: 'view',
            child: ListTile(
              leading: Icon(Icons.open_in_new_rounded),
              title: Text('Open'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              leading: Icon(
                Icons.delete_outline_rounded,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Delete',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
      onTap: () => _viewDocument(context, doc),
    );
  }

  Future<void> _viewDocument(BuildContext context, DocumentItem doc) async {
    final auth = LocalAuthentication();
    final canCheck =
        await auth.canCheckBiometrics || await auth.isDeviceSupported();

    bool authenticated = false;
    if (canCheck) {
      try {
        authenticated = await auth.authenticate(
          localizedReason: 'Authenticate to view "${doc.title}"',
        );
      } on PlatformException catch (_) {
        authenticated = false;
      } catch (_) {
        authenticated = false;
      }
    } else {
      // Device has no biometrics / lock — allow access directly
      authenticated = true;
    }

    if (!authenticated || !context.mounted) return;

    // Read the content
    String content;
    try {
      content = await ProviderScope.containerOf(
        context,
      ).read(documentRepositoryProvider).readDocumentContent(doc.filePath);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open document: $e')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    _showContent(context, doc.title, content);
  }

  void _showContent(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: Theme.of(ctx).textTheme.bodyMedium!.copyWith(
                color: Theme.of(ctx).colorScheme.onSurface,
                height: 1.6,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

// ── Memories ───────────────────────────────────────────────────────────────

class _InsightsView extends ConsumerWidget {
  const _InsightsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(memoryNotifierProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Memories could not be loaded',
        subtitle: '$e',
      ),
      data: (memories) => memories.isEmpty
          ? const EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'Nothing remembered yet',
              subtitle:
                  'Tell the assistant "remember that…" and it keeps the fact '
                  'here for later answers.',
            )
          : _RowCard(
              footer:
                  'Memories stay on this phone. Swipe one away to forget it.',
              children: [for (final m in memories) _MemoryCard(fact: m)],
            ),
    );
  }
}

class _MemoryCard extends ConsumerWidget {
  const _MemoryCard({required this.fact});
  final MemoryFact fact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey('memory-${fact.id}'),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: cs.errorContainer,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 24),
            child: Text(
              'Forget',
              style: TextStyle(
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
      onDismissed: (_) =>
          ref.read(memoryNotifierProvider.notifier).deleteMemory(fact.id),
      child: ListTile(
        leading: const KindSwatch(kind: ItemKind.memory, size: 28),
        title: Text(fact.fact),
        subtitle: Text(
          DateFormat('d MMM yyyy').format(fact.createdAt),
          style: Theme.of(context).textTheme.bodySmall!.copyWith(
            fontFeatures: AppTheme.tabular,
          ),
        ),
      ),
    );
  }
}
