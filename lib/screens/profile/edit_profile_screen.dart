import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_theme.dart';
import '../../services/account_scope.dart';
import '../../services/auth_service.dart';
import '../../services/profile_data_store.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.initialProfile});

  final ProfileData initialProfile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  /// The email the account signs in with; the field on this screen cannot
  /// change it.
  String get _accountEmail => AuthService.instance.currentAccount?.email ?? '';

  static String get _profileImagePathKey =>
      AccountScope.key('healthylife_profile_image_path');
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _dobController;
  File? _profileImage;
  bool _isLoading = false;
  bool _isPickingImage = false;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';
  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialProfile.fullName,
    );
    _phoneController = TextEditingController(
      text: widget.initialProfile.phoneNumber,
    );
    _emailController = TextEditingController(
      text: widget.initialProfile.emailAddress,
    );
    _dobController = TextEditingController(
      text: widget.initialProfile.dateOfBirth,
    );
    _loadSavedProfileImage();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedProfileImage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString(_profileImagePathKey);
      if (path == null) return;
      final file = File(path);
      if (await file.exists() && mounted) setState(() => _profileImage = file);
    } catch (error) {
      AppLog.warn('lib/screens/profile/edit_profile_screen.dart', error);
      // Keep the default avatar if local photo cannot be loaded.
    }
  }

  Future<void> _changePhoto() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null || !mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      final extension = _safeExtension(picked.path);
      // One file per account, so two accounts on the same device cannot
      // overwrite each other's photo.
      final file = File(
        '${dir.path}${Platform.pathSeparator}healthylife_profile_${_accountSlug()}.$extension',
      );
      final prefs = await SharedPreferences.getInstance();
      final previousPath = prefs.getString(_profileImagePathKey);
      if (await file.exists()) await file.delete();
      final saved = await File(picked.path).copy(file.path);
      if (previousPath != null && previousPath != saved.path) {
        final previous = File(previousPath);
        if (await previous.exists()) await previous.delete();
      }
      await prefs.setString(_profileImagePathKey, saved.path);
      if (mounted) setState(() => _profileImage = saved);
    } catch (error) {
      AppLog.warn('lib/screens/profile/edit_profile_screen.dart', error);
      if (mounted) {
        _showMessage(
          _text(
            'Could not select the image. Please try again.',
            'تعذر اختيار الصورة. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  }

  String _accountSlug() =>
      AccountScope.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  String _safeExtension(String path) {
    final i = path.lastIndexOf('.');
    if (i < 0 || i == path.length - 1) return 'jpg';
    final extension = path.substring(i + 1).toLowerCase();
    return const {
          'jpg',
          'jpeg',
          'png',
          'webp',
          'heic',
          'heif',
        }.contains(extension)
        ? extension
        : 'jpg';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    DateTime initial = DateTime(now.year - 18, now.month, now.day);
    final current = _parseDate(_dobController.text);
    if (current != null) initial = current;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: _text('Select date of birth', 'اختر تاريخ الميلاد'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;
    _dobController.text =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  DateTime? _parseDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (day < 1 || day > 31 || month < 1 || month > 12 || year < 1900) {
      return null;
    }
    final parsed = DateTime(year, month, day);
    // DateTime rolls 31/02 over into March, so compare the parts back.
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final updated = ProfileData(
      fullName: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      emailAddress: _emailController.text.trim(),
      dateOfBirth: _dobController.text.trim(),
    );
    try {
      await ProfileDataStore.save(updated);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (error) {
      AppLog.warn('lib/screens/profile/edit_profile_screen.dart', error);
      if (mounted) {
        _showMessage(
          _text(
            'Could not save profile changes.',
            'تعذر حفظ تعديلات الملف الشخصي.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  InputDecoration _fieldDecoration({String? hint, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: appPalette.tintBlue,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primary, width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: appPalette.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: appPalette.red),
      ),
    );
  }

  Widget _formField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onTap,
    Widget? suffixIcon,
    TextDirection? textDirection,
    TextAlign? textAlign,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            validator: validator,
            onTap: onTap,
            readOnly: onTap != null,
            textDirection: textDirection,
            textAlign: textAlign ?? TextAlign.start,
            decoration: _fieldDecoration(hint: hint, suffixIcon: suffixIcon),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final direction = _isArabic ? TextDirection.rtl : TextDirection.ltr;
    return Directionality(
      textDirection: direction,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppPageHeader(
          title: _text('Edit Profile', 'تعديل الملف الشخصي'),
        ),
        body: SafeArea(
          top: false,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 28),
              children: [
                const SizedBox(height: 4),
                Center(
                  child: GestureDetector(
                    onTap: _changePhoto,
                    child: SizedBox(
                      width: 94,
                      height: 94,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 47,
                            backgroundColor: appPalette.tintBlue,
                            backgroundImage: _profileImage == null
                                ? null
                                : FileImage(_profileImage!),
                            child: _profileImage == null
                                ? Icon(
                                    Icons.person_rounded,
                                    color: AppColors.primary,
                                    size: 58,
                                  )
                                : null,
                          ),
                          PositionedDirectional(
                            end: -1,
                            bottom: -1,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: appPalette.surface,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: _isPickingImage
                                    ? Padding(
                                        padding: EdgeInsets.all(8),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: appPalette.surface,
                                        ),
                                      )
                                    : Icon(
                                        Icons.camera_alt_outlined,
                                        size: 18,
                                        color: appPalette.onPrimary,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                _formField(
                  label: _text('Full Name', 'الاسم بالكامل'),
                  controller: _nameController,
                  hint: _text('Enter your full name', 'اكتب اسمك بالكامل'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? _text('Please enter your name.', 'من فضلك اكتب اسمك.')
                      : null,
                ),
                _formField(
                  label: _text('Phone Number', 'رقم الهاتف'),
                  controller: _phoneController,
                  hint: _text('Enter phone number', 'اكتب رقم الهاتف'),
                  keyboardType: TextInputType.phone,
                  // A phone number keeps its left-to-right order, so the plus
                  // stays in front of the digits in Arabic.
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                ),
                _formField(
                  label: _text('Contact email', 'بريد للتواصل'),
                  controller: _emailController,
                  hint: _text('you@example.com', 'you@example.com'),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return null;
                    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(email)) {
                      return _text(
                        'Enter a valid email address.',
                        'اكتب بريدًا إلكترونيًا صحيحًا.',
                      );
                    }
                    return null;
                  },
                ),
                // The sign-in email lives in the account record, which this
                // screen cannot change yet, so say so instead of letting the
                // user expect the login to follow.
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 18, top: 6),
                  child: Text(
                    _accountEmail.isEmpty
                        ? _text(
                            'This address is only for contact. It does not change the email you sign in with.',
                            'هذا البريد للتواصل فقط، ولا يغيّر البريد الذي تسجّل الدخول به.',
                          )
                        : _text(
                            'You sign in with $_accountEmail. That email cannot be changed from here; the field above is only for contact.',
                            'تسجّل الدخول بالبريد $_accountEmail. هذا البريد لا يتغيّر من هنا، والحقل أعلاه للتواصل فقط.',
                          ),
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
                _formField(
                  label: _text('Date Of Birth', 'تاريخ الميلاد'),
                  controller: _dobController,
                  hint: _text('DD / MM / YYYY', 'يوم / شهر / سنة'),
                  onTap: _pickDate,
                  suffixIcon: const Icon(
                    Icons.calendar_month_outlined,
                    size: 19,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor: AppColors.primary.withValues(
                        alpha: 0.55,
                      ),
                      foregroundColor: appPalette.onPrimary,
                      shape: const StadiumBorder(),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: appPalette.surface,
                            ),
                          )
                        : Text(
                            _text('Update Profile', 'تحديث الملف الشخصي'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
