import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/app_strings.dart';
import '../models/user_profile.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/user_avatar.dart';

/// الملف الشخصي: الاسم (40 حرفًا كحد أقصى)، ثلاثة أشكال رمزية، وصورة دائرية
/// من المعرض، مع حفظ محلي وتحديث فوري في الشاشة الرئيسية.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nameController;
  AvatarPreset _preset = AvatarPreset.person;
  String? _newImageBase64;
  bool _removeImage = false;
  bool _initialized = false;
  bool _picking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final UserProfile profile = AppScope.of(context).profile;
      _nameController = TextEditingController(text: profile.name);
      _preset = profile.preset;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  UserProfile _previewProfile(AppState state) {
    final String? image = _removeImage
        ? null
        : (_newImageBase64 ?? state.profile.imageBase64);
    return UserProfile(
      name: _nameController.text.trim().isEmpty
          ? UserProfile.defaultName
          : _nameController.text.trim(),
      preset: _preset,
      imageBase64: image,
    );
  }

  Future<void> _pickImage(AppState state, AppStrings strings) async {
    if (_picking) {
      return;
    }
    setState(() {
      _picking = true;
    });
    try {
      final XFile? file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) {
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      if (bytes.isEmpty || !mounted) {
        return;
      }
      setState(() {
        _newImageBase64 = base64Encode(bytes);
        _removeImage = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.imagePickFailed)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _picking = false;
        });
      }
    }
  }

  Future<void> _save(AppState state, AppStrings strings) async {
    final String trimmed = _nameController.text.trim();
    await state.updateProfile(
      name: trimmed,
      preset: _preset,
      imageBase64: _removeImage ? null : _newImageBase64,
      clearImage: _removeImage,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _newImageBase64 = null;
      _removeImage = false;
      _nameController.text = state.profile.name;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.profileSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState state = AppScope.of(context);
    final AppStrings strings = AppStrings.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final UserProfile preview = _previewProfile(state);
    final bool showingImage = preview.hasImage;

    return Scaffold(
      appBar: AppBar(title: Text(strings.profile)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: <Widget>[
          Center(child: UserAvatar(profile: preview, size: 112)),
          const SizedBox(height: 18),
          Text(
            strings.presetAvatar,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (final AvatarPreset preset in AvatarPreset.values) ...<Widget>[
                if (preset != AvatarPreset.values.first)
                  const SizedBox(width: 16),
                _PresetButton(
                  preset: preset,
                  selected: !showingImage && _preset == preset,
                  onTap: () {
                    setState(() {
                      _preset = preset;
                      _removeImage = true;
                      _newImageBase64 = null;
                    });
                  },
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: OutlinedButton.icon(
              onPressed: _picking
                  ? null
                  : () => _pickImage(state, strings),
              icon: _picking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_library_rounded, size: 18),
              label: Text(strings.chooseFromGallery),
            ),
          ),
          const SizedBox(height: 26),
          TextField(
            controller: _nameController,
            maxLength: 40,
            maxLines: 1,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: strings.nameLabel,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              hintText: strings.userNamePlaceholder,
              hintStyle: TextStyle(
                color: colors.onSurfaceVariant,
                fontFamily: 'serif',
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
                height: 1.4,
              ),
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => _save(state, strings),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(strings.save),
          ),
        ],
      ),
    );
  }
}

class _PresetButton extends StatelessWidget {
  const _PresetButton({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final AvatarPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.emerald : colors.surfaceContainer,
            border: Border.all(
              color: selected ? AppColors.gold : colors.outlineVariant,
              width: selected ? 2.5 : 1.2,
            ),
          ),
          child: Icon(
            avatarIconFor(preset),
            color: selected ? AppColors.cream : colors.onSurfaceVariant,
            size: 28,
          ),
        ),
      ),
    );
  }
}
