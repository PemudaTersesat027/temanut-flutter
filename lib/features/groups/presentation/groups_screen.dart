import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_snack.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/status_card.dart';
import '../../feed/domain/group_summary.dart';
import '../application/groups_controller.dart';

class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key, this.initialScope = 'discover'});

  final String initialScope;

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialScope == 'joined') {
      Future.microtask(() {
        if (mounted) {
          ref.read(groupsControllerProvider.notifier).setScope('joined');
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant GroupsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialScope != widget.initialScope) {
      Future.microtask(() {
        if (mounted) {
          ref
              .read(groupsControllerProvider.notifier)
              .setScope(widget.initialScope);
        }
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        ref.read(groupsControllerProvider.notifier).search(value.trim());
      }
    });
  }

  Future<void> _toggleMembership(GroupSummary group) async {
    if (_busy.contains(group.id)) return;
    setState(() => _busy.add(group.id));
    try {
      await ref
          .read(groupsControllerProvider.notifier)
          .toggleMembership(group);
      if (mounted) {
        showAppSnack(
          context,
          group.isMember ? 'Kamu keluar dari grup' : 'Berhasil bergabung dengan grup',
        );
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Gagal memperbarui keanggotaan grup.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy.remove(group.id));
    }
  }

  Future<void> _openCreate() async {
    final created = await showCreateGroupSheet(context);
    if (created == null || !mounted) return;
    ref.read(groupsControllerProvider.notifier).addGroup(created);
    showAppSnack(context, 'Grup “${created.name}” berhasil dibuat');
    if (context.mounted) context.push('/groups/${created.id}');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupsControllerProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = width <= 700;
    final horizontal = width > 950 ? 36.0 : (isPhone ? 14.0 : 25.0);

    return RefreshIndicator(
      color: AppColors.blue,
      backgroundColor: AppColors.surface,
      onRefresh: () => ref.read(groupsControllerProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(horizontal, isPhone ? 14 : 26, horizontal, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GroupsHeading(onCreate: _openCreate),
                const SizedBox(height: 18),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 620;
                      final tabs = _ScopeTabs(
                        joined: state.isJoined,
                        onSelected: (joined) => ref
                            .read(groupsControllerProvider.notifier)
                            .setScope(joined ? 'joined' : 'discover'),
                      );
                      final search = TextField(
                        controller: _search,
                        onChanged: _onSearchChanged,
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(fontSize: 12.5),
                        decoration: const InputDecoration(
                          hintText: 'Cari grup...',
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: AppColors.mutedLight,
                          ),
                          isDense: true,
                        ),
                      );

                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            tabs,
                            const SizedBox(height: 8),
                            search,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          tabs,
                          const SizedBox(width: 12),
                          Expanded(child: search),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category in groupCategories) ...[
                        _CategoryChip(
                          label: category,
                          active: state.category == category,
                          onTap: () => ref
                              .read(groupsControllerProvider.notifier)
                              .setCategory(category),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (state.status == GroupsStatus.loading)
                  const StatusCard(
                    message: 'Memuat grup...',
                    showSpinner: true,
                  )
                else if (state.status == GroupsStatus.error)
                  StatusCard(
                    variant: StatusCardVariant.error,
                    message: state.error ?? 'Gagal memuat grup.',
                    actionLabel: 'Coba lagi',
                    onAction: () =>
                        ref.read(groupsControllerProvider.notifier).retry(),
                  )
                else if (state.groups.isEmpty)
                  EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'Grup tidak ditemukan',
                    message: state.category == 'Semua'
                        ? 'Belum ada grup untuk ruang ini. Coba jelajahi grup lain.'
                        : 'Belum ada grup untuk kategori ini. Coba kategori lain.',
                    actionLabel: 'Buat grup',
                    onAction: _openCreate,
                  )
                else ...[
                  _GroupsGrid(
                    groups: state.groups,
                    busy: _busy,
                    onOpen: (group) => context.push('/groups/${group.id}'),
                    onJoin: _toggleMembership,
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    StatusCard(
                      variant: StatusCardVariant.error,
                      message: state.error!,
                    ),
                  ],
                  if (state.hasMore) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: OutlinedButton(
                        onPressed: state.loadingMore
                            ? null
                            : () async {
                                final message = await ref
                                    .read(groupsControllerProvider.notifier)
                                    .loadMore();
                                if (message != null && context.mounted) {
                                  showAppSnack(context, message, isError: true);
                                }
                              },
                        child: state.loadingMore
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Muat grup lainnya'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupsHeading extends StatelessWidget {
  const _GroupsHeading({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final phone = MediaQuery.sizeOf(context).width <= 700;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 560;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KOMUNITAS MAHASISWA',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Temukan ruangmu.',
              style: TextStyle(
                fontSize: phone ? 24 : 29,
                height: 1.15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Grup kecil, obrolan bermakna, dan teman seperjalanan.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        );

        final action = FilledButton.icon(
          onPressed: onCreate,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Buat grup'),
        );

        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              copy,
              const SizedBox(height: 14),
              action,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: copy),
            const SizedBox(width: 18),
            action,
          ],
        );
      },
    );
  }
}

class _ScopeTabs extends StatelessWidget {
  const _ScopeTabs({required this.joined, required this.onSelected});

  final bool joined;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.searchFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ScopeTab(
            label: 'Grup saya',
            active: joined,
            onTap: () => onSelected(true),
          ),
          _ScopeTab(
            label: 'Jelajahi grup',
            active: !joined,
            onTap: () => onSelected(false),
          ),
        ],
      ),
    );
  }
}

class _ScopeTab extends StatelessWidget {
  const _ScopeTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 34,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: active ? AppColors.softShadow : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.blue : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.blue : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? AppColors.blue : AppColors.line,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? Colors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _GroupsGrid extends StatelessWidget {
  const _GroupsGrid({
    required this.groups,
    required this.busy,
    required this.onOpen,
    required this.onJoin,
  });

  final List<GroupSummary> groups;
  final Set<String> busy;
  final ValueChanged<GroupSummary> onOpen;
  final ValueChanged<GroupSummary> onJoin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1040
            ? 3
            : constraints.maxWidth >= 680
                ? 2
                : 1;
        const gap = 14.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final group in groups)
              SizedBox(
                width: cardWidth,
                child: _GroupCard(
                  group: group,
                  busy: busy.contains(group.id),
                  onOpen: () => onOpen(group),
                  onJoin: () => onJoin(group),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.busy,
    required this.onOpen,
    required this.onJoin,
  });

  final GroupSummary group;
  final bool busy;
  final VoidCallback onOpen;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final private = group.privacy.toLowerCase() == 'private' ||
        group.privacy.toLowerCase() == 'privat';

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Container(
              height: 92,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.blue, AppColors.blueDeep],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -14,
                    top: -20,
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 12,
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.yellow,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        group.initial,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.blueDeep,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            private
                                ? Icons.lock_outline_rounded
                                : Icons.public_rounded,
                            size: 11,
                            color: AppColors.blue,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            group.privacy.isEmpty
                                ? 'Publik'
                                : private
                                    ? 'Privat'
                                    : 'Publik',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppColors.blue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.categoryLabel.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.mutedLight,
                  ),
                ),
                const SizedBox(height: 5),
                InkWell(
                  onTap: onOpen,
                  child: Text(
                    group.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  group.description.isEmpty
                      ? 'Ruang komunitas untuk saling berbagi dan belajar.'
                      : group.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.55,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.people_outline_rounded,
                      size: 15,
                      color: AppColors.mutedLight,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${group.membersLabel} anggota',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    if (group.isMember)
                      OutlinedButton.icon(
                        onPressed: busy ? null : onJoin,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          textStyle: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 14),
                        label: const Text('Bergabung'),
                      )
                    else
                      FilledButton(
                        onPressed: busy ? null : onJoin,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Gabung'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<GroupSummary?> showCreateGroupSheet(BuildContext context) {
  return showModalBottomSheet<GroupSummary>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const CreateGroupSheet(),
  );
}

class CreateGroupSheet extends ConsumerStatefulWidget {
  const CreateGroupSheet({super.key});

  @override
  ConsumerState<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<CreateGroupSheet> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  String _category = 'Program studi';
  String _visibility = 'Publik';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 4) {
      setState(() => _error = 'Nama grup minimal 4 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final created = await ref.read(feedRepositoryProvider).createGroup(
            name: name,
            description: _description.text.trim(),
            category: groupCategoryCode(_category) ?? 'general',
            privacy: _visibility == 'Privat' ? 'private' : 'public',
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Grup gagal dibuat. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Buat grup baru',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Bangun ruang yang nyaman untuk berbagi.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LabeledField(
                      label: 'Nama grup',
                      controller: _name,
                      hint: 'Contoh: Teman Belajar Akuntansi',
                      enabled: !_saving,
                      helperText: 'Minimal 4 karakter.',
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Deskripsi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _description,
                      enabled: !_saving,
                      maxLines: 3,
                      maxLength: 280,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: const InputDecoration(
                        hintText: 'Ceritakan tentang grup ini...',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _SheetSelect(
                            label: 'Kategori',
                            value: _category,
                            options: const [
                              'Program studi',
                              'Mata kuliah',
                              'Angkatan',
                              'Minat',
                              'Umum',
                            ],
                            enabled: !_saving,
                            onChanged: (value) =>
                                setState(() => _category = value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SheetSelect(
                            label: 'Visibilitas',
                            value: _visibility,
                            options: const ['Publik', 'Privat'],
                            enabled: !_saving,
                            onChanged: (value) =>
                                setState(() => _visibility = value),
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      StatusCard(
                        variant: StatusCardVariant.error,
                        message: _error!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Buat grup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetSelect extends StatelessWidget {
  const _SheetSelect({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          style: const TextStyle(fontSize: 13, color: AppColors.ink),
          decoration: const InputDecoration(contentPadding: EdgeInsets.all(12)),
          items: [
            for (final option in options)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: enabled
              ? (next) {
                  if (next != null) onChanged(next);
                }
              : null,
        ),
      ],
    );
  }
}
