import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/application/auth_controller.dart';
import '../../domain/post.dart';

const composerCategories = ['Umum', 'Diskusi', 'Pencapaian', 'Materi'];
const composerVisibilities = ['Publik', 'Pengikut'];

String composerCategoryCode(String label) {
  return switch (label) {
    'Diskusi' => 'discussion',
    'Pencapaian' => 'achievement',
    'Materi' => 'material',
    _ => 'general',
  };
}

String composerLabelFromCode(String? code) {
  return switch (code) {
    'discussion' || 'question' => 'Diskusi',
    'achievement' => 'Pencapaian',
    'material' || 'resource' => 'Materi',
    _ => 'Umum',
  };
}

String composerKindFor(String label, {required bool poll}) {
  if (poll) return 'poll';
  return switch (label) {
    'Diskusi' => 'discussion',
    'Pencapaian' => 'achievement',
    'Materi' => 'material',
    _ => 'general',
  };
}

Future<Post?> showPostComposer(
  BuildContext context, {
  String? groupId,
  String? groupName,
  String initialCategory = 'Umum',
  bool startWithPhoto = false,
}) {
  return showModalBottomSheet<Post>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => PostComposerSheet(
      groupId: groupId,
      groupName: groupName,
      initialCategory: initialCategory,
      startWithPhoto: startWithPhoto,
    ),
  );
}

class _PickedFile {
  const _PickedFile({required this.path, required this.name});

  final String path;
  final String name;
}

class PostComposerSheet extends ConsumerStatefulWidget {
  const PostComposerSheet({
    super.key,
    this.groupId,
    this.groupName,
    this.initialCategory = 'Umum',
    this.startWithPhoto = false,
  });

  final String? groupId;
  final String? groupName;
  final String initialCategory;
  final bool startWithPhoto;

  @override
  ConsumerState<PostComposerSheet> createState() => _PostComposerSheetState();
}

class _PostComposerSheetState extends ConsumerState<PostComposerSheet> {
  final _text = TextEditingController();
  late final List<TextEditingController> _pollOptions;
  late String _category = widget.initialCategory;
  String _visibility = 'Publik';
  bool _pollEnabled = false;
  _PickedFile? _pending;
  PostAttachment? _attachment;
  bool _uploading = false;
  bool _publishing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pollOptions = [TextEditingController(), TextEditingController()];
    if (widget.startWithPhoto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pickImage();
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    for (final controller in _pollOptions) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null) return;
      await _upload(_PickedFile(path: picked.path, name: picked.name));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak dapat membuka galeri perangkat.');
      }
    }
  }

  Future<void> _pickDocument() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      final path = file?.path;
      if (file == null || path == null) return;
      await _upload(_PickedFile(path: path, name: file.name));
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak dapat membuka berkas perangkat.');
      }
    }
  }

  Future<void> _upload(_PickedFile file) async {
    setState(() {
      _pending = file;
      _attachment = null;
      _uploading = true;
      _error = null;
    });

    try {
      final attachment =
          await ref.read(feedRepositoryProvider).uploadAttachment(
                filePath: file.path,
                fileName: file.name,
              );
      if (!mounted) return;
      setState(() {
        _attachment = attachment;
        _uploading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = 'Lampiran gagal diunggah. Coba lagi.';
      });
    }
  }

  void _removeAttachment() {
    setState(() {
      _pending = null;
      _attachment = null;
      _uploading = false;
    });
  }

  Future<void> _publish() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Tulis sesuatu sebelum mempublikasikan.');
      return;
    }
    if (text.length > 500) {
      setState(() => _error = 'Teks maksimal 500 karakter.');
      return;
    }

    final options = _pollOptions
        .map((controller) => controller.text.trim())
        .where((value) => value.isNotEmpty)
        .toList();

    if (_pollEnabled && options.length < 2) {
      setState(() => _error = 'Isi minimal dua pilihan polling.');
      return;
    }

    setState(() {
      _publishing = true;
      _error = null;
    });

    try {
      var attachment = _attachment;
      final pending = _pending;

      if (attachment == null && pending != null) {
        setState(() => _uploading = true);
        attachment = await ref.read(feedRepositoryProvider).uploadAttachment(
              filePath: pending.path,
              fileName: pending.name,
            );
      }

      final post = await ref.read(feedRepositoryProvider).createPost(
            body: text,
            kind: composerKindFor(_category, poll: _pollEnabled),
            category: composerCategoryCode(_category),
            visibility: _visibility == 'Pengikut' ? 'followers' : 'public',
            groupId: widget.groupId,
            attachmentIds: attachment == null ? const [] : [attachment.id],
            pollQuestion: _pollEnabled ? text : null,
            pollOptions: _pollEnabled ? options : null,
          );

      if (!mounted) return;
      Navigator.of(context).pop(post);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _publishing = false;
        _uploading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _publishing = false;
        _uploading = false;
        _error = 'Postingan gagal dipublikasikan. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.name.trim().isNotEmpty == true ? user!.name : 'Pengguna';
    final busy = _publishing || _uploading;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetHeader(
              title: widget.groupName == null
                  ? 'Buat postingan'
                  : 'Tulis di ${widget.groupName}',
              onClose: busy ? null : () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          imageUrl: user?.avatarUrl,
                          name: name,
                          size: 40,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                _visibility == 'Pengikut'
                                    ? 'Terlihat oleh pengikut'
                                    : 'Terlihat oleh semua orang',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.mutedLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _text,
                      maxLines: 6,
                      minLines: 4,
                      maxLength: 500,
                      autofocus: widget.startWithPhoto == false,
                      enabled: !_publishing,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Bagikan sesuatu dengan komunitas...',
                        counterStyle: TextStyle(
                          fontSize: 10,
                          color: AppColors.mutedLight,
                        ),
                      ),
                    ),
                    if (_pending != null || _attachment != null) ...[
                      const SizedBox(height: 6),
                      _AttachmentDraft(
                        name: _attachment?.name ?? _pending?.name ?? 'Lampiran',
                        uploading: _uploading,
                        onRemove: busy ? null : _removeAttachment,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Tambah foto',
                          onPressed: busy ? null : _pickImage,
                          icon: const Icon(Icons.image_outlined),
                          color: const Color(0xFF518660),
                        ),
                        IconButton(
                          tooltip: 'Tambah dokumen',
                          onPressed: busy ? null : _pickDocument,
                          icon: const Icon(Icons.description_outlined),
                          color: const Color(0xFFBD7954),
                        ),
                        IconButton(
                          tooltip: 'Aktifkan polling',
                          onPressed: _publishing
                              ? null
                              : () => setState(() {
                                    _pollEnabled = !_pollEnabled;
                                    _error = null;
                                  }),
                          icon: Icon(
                            Icons.bar_chart_rounded,
                            color: _pollEnabled
                                ? AppColors.blue
                                : AppColors.muted,
                          ),
                        ),
                        const Spacer(),
                        _SheetChoice<String>(
                          label: _category,
                          options: composerCategories,
                          enabled: !_publishing,
                          onSelected: (value) =>
                              setState(() => _category = value),
                        ),
                        const SizedBox(width: 8),
                        _SheetChoice<String>(
                          label: _visibility,
                          options: composerVisibilities,
                          enabled: !_publishing,
                          onSelected: (value) =>
                              setState(() => _visibility = value),
                        ),
                      ],
                    ),
                    if (_pollEnabled) ...[
                      const SizedBox(height: 12),
                      _PollEditor(
                        options: _pollOptions,
                        enabled: !_publishing,
                        onAdd: _pollOptions.length >= 4
                            ? null
                            : () => setState(
                                  () => _pollOptions
                                      .add(TextEditingController()),
                                ),
                        onRemove: (index) {
                          if (_pollOptions.length <= 2) return;
                          setState(() {
                            _pollOptions.removeAt(index).dispose();
                          });
                        },
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: const Color(0xFFF1C8C8),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF9B3434),
                          ),
                        ),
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
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: AppColors.mutedLight,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _visibility == 'Pengikut'
                          ? 'Hanya pengikut yang dapat melihat'
                          : 'Dapat dilihat semua pengguna',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.mutedLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: busy ? null : _publish,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                    ),
                    child: _publishing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Publikasikan'),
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

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title, this.onClose});

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tutup',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            color: AppColors.muted,
          ),
        ],
      ),
    );
  }
}

class _AttachmentDraft extends StatelessWidget {
  const _AttachmentDraft({
    required this.name,
    required this.uploading,
    this.onRemove,
  });

  final String name;
  final bool uploading;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          if (uploading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            const Icon(
              Icons.attach_file_rounded,
              size: 17,
              color: AppColors.blue,
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              uploading ? 'Mengunggah $name...' : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ),
          IconButton(
            tooltip: 'Hapus lampiran',
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 16),
            color: AppColors.mutedLight,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _SheetChoice<T> extends StatelessWidget {
  const _SheetChoice({
    required this.label,
    required this.options,
    required this.onSelected,
    this.enabled = true,
  });

  final String label;
  final List<T> options;
  final ValueChanged<T> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      enabled: enabled,
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<T>(value: option, child: Text('$option')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.blueSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppColors.blue,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.expand_more_rounded,
              size: 14,
              color: AppColors.blue,
            ),
          ],
        ),
      ),
    );
  }
}

class _PollEditor extends StatelessWidget {
  const _PollEditor({
    required this.options,
    required this.enabled,
    required this.onRemove,
    this.onAdd,
  });

  final List<TextEditingController> options;
  final bool enabled;
  final ValueChanged<int> onRemove;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'POLLING',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: AppColors.mutedLight,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pertanyaan polling memakai teks postingan di atas.',
            style: TextStyle(fontSize: 10.5, color: AppColors.mutedLight),
          ),
          const SizedBox(height: 10),
          for (var index = 0; index < options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: options[index],
                      enabled: enabled,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        hintText: 'Pilihan ${index + 1}',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  if (options.length > 2)
                    IconButton(
                      tooltip: 'Hapus pilihan',
                      onPressed: enabled ? () => onRemove(index) : null,
                      icon: const Icon(Icons.close_rounded, size: 16),
                      color: AppColors.mutedLight,
                    ),
                ],
              ),
            ),
          if (onAdd != null)
            TextButton.icon(
              onPressed: enabled ? onAdd : null,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Tambah pilihan'),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
              ),
            ),
        ],
      ),
    );
  }
}

Future<Post?> showPostEditSheet(BuildContext context, Post post) {
  return showModalBottomSheet<Post>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => PostEditSheet(post: post),
  );
}

class PostEditSheet extends ConsumerStatefulWidget {
  const PostEditSheet({super.key, required this.post});

  final Post post;

  @override
  ConsumerState<PostEditSheet> createState() => _PostEditSheetState();
}

class _PostEditSheetState extends ConsumerState<PostEditSheet> {
  late final TextEditingController _text =
      TextEditingController(text: widget.post.body);
  late String _category = composerLabelFromCode(widget.post.categoryCode);
  late String _visibility =
      widget.post.visibility == 'followers' ? 'Pengikut' : 'Publik';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Teks postingan tidak boleh kosong.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final updated = await ref.read(feedRepositoryProvider).updatePost(
            widget.post.id,
            body: text,
            category: composerCategoryCode(_category),
            visibility: _visibility == 'Pengikut' ? 'followers' : 'public',
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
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
        _error = 'Postingan gagal diperbarui. Coba lagi.';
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
            _SheetHeader(
              title: 'Edit postingan',
              onClose: _saving ? null : () => Navigator.of(context).pop(),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _text,
                      maxLines: 7,
                      minLines: 4,
                      maxLength: 500,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.ink,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Tulis sesuatu...',
                        counterStyle: TextStyle(
                          fontSize: 10,
                          color: AppColors.mutedLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _SheetChoice<String>(
                          label: _category,
                          options: composerCategories,
                          enabled: !_saving,
                          onSelected: (value) =>
                              setState(() => _category = value),
                        ),
                        const SizedBox(width: 8),
                        _SheetChoice<String>(
                          label: _visibility,
                          options: composerVisibilities,
                          enabled: !_saving,
                          onSelected: (value) =>
                              setState(() => _visibility = value),
                        ),
                      ],
                    ),
                    if (widget.post.groupId != null) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Visibilitas postingan grup mengikuti pengaturan grup.',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.mutedLight,
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.danger,
                        ),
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
                        : const Text('Simpan'),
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
