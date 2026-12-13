import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/labeled_field.dart';
import '../../../core/widgets/status_card.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _program = TextEditingController();
  final _cohort = TextEditingController();
  final _location = TextEditingController();

  XFile? _avatar;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    if (user != null) {
      _name.text = user.name;
      _username.text = user.handleWithoutAt;
      _bio.text = user.bio;
      _program.text = user.program;
      _cohort.text = user.cohort;
      _location.text = user.location;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _program.dispose();
    _cohort.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _avatar = picked;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Tidak dapat membuka galeri perangkat.');
      }
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final username = _username.text.trim().replaceFirst(RegExp(r'^@+'), '');

    if (name.isEmpty) {
      setState(() => _error = 'Nama lengkap wajib diisi.');
      return;
    }
    if (username.isEmpty) {
      setState(() => _error = 'Username wajib diisi.');
      return;
    }
    if (_bio.text.trim().length > 160) {
      setState(() => _error = 'Bio maksimal 160 karakter.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final repository = ref.read(profileRepositoryProvider);
      String? avatarId;

      if (_avatar != null) {
        avatarId = await repository.uploadImage(
          _avatar!.path,
          _avatar!.name,
        );
      }

      final updated = await repository.updateMe(
        fullName: name,
        username: username,
        bio: _bio.text.trim(),
        studyProgram: _program.text.trim(),
        cohort: _cohort.text.trim(),
        location: _location.text.trim(),
        avatarAttachmentId: avatarId,
      );

      await ref.read(authControllerProvider.notifier).updateUser(updated);
      if (!mounted) return;
      context.pop<AppUser>(updated);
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
        _error = 'Profil gagal diperbarui. Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width > 950 ? 36.0 : (width <= 700 ? 14.0 : 25.0);
    final user = ref.watch(authControllerProvider).user;
    final displayName =
        _name.text.trim().isEmpty ? 'Pengguna' : _name.text.trim();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    onPressed:
                        _saving ? null : () => context.pop<AppUser>(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Edit profil',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        UserAvatar(
                          imageUrl: user?.avatarUrl,
                          name: displayName,
                          size: 62,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _avatar == null
                                    ? 'Foto profil'
                                    : 'Foto baru dipilih',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'JPG, PNG, atau WebP maksimal 10 MB.',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.mutedLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _saving ? null : _pickAvatar,
                          child: const Text('Ganti foto'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    LabeledField(
                      label: 'Nama lengkap',
                      controller: _name,
                      hint: 'Nama yang tampil di profil',
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    LabeledField(
                      label: 'Username',
                      controller: _username,
                      hint: 'username',
                      prefixIcon: Icons.alternate_email_rounded,
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Bio',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _bio,
                      enabled: !_saving,
                      maxLines: 3,
                      maxLength: 160,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: const InputDecoration(
                        hintText: 'Ceritakan singkat tentang dirimu',
                      ),
                    ),
                    const SizedBox(height: 6),
                    LabeledField(
                      label: 'Program studi',
                      controller: _program,
                      hint: 'Contoh: Sistem Informasi',
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 420;
                        final cohort = LabeledField(
                          label: 'Angkatan',
                          controller: _cohort,
                          hint: 'Contoh: 2024',
                          enabled: !_saving,
                        );
                        final location = LabeledField(
                          label: 'Lokasi',
                          controller: _location,
                          hint: 'Kota domisili',
                          enabled: !_saving,
                        );

                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              cohort,
                              const SizedBox(height: 14),
                              location,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: cohort),
                            const SizedBox(width: 14),
                            Expanded(child: location),
                          ],
                        );
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      StatusCard(
                        variant: StatusCardVariant.error,
                        message: _error!,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan perubahan'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
