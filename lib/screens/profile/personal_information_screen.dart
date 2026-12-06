import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../services/profile_store.dart';
import '../../services/settings/unit_preferences.dart';
import '../../widgets/app_widgets.dart';
import '../home/home_screen.dart';

class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({super.key});

  @override
  State<PersonalInformationScreen> createState() => _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _heightController = TextEditingController();
  final _currentWeightController = TextEditingController();
  final _targetWeightController = TextEditingController();

  String? _gender;
  String? _activityLevel;
  String? _goal;
  bool _genderError = false;
  bool _isSaving = false;
  UnitPreferences _units = UnitPreferences.defaults;

  @override
  void initState() {
    super.initState();
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    final units = await UnitPreferences.load();
    if (!mounted) return;
    setState(() => _units = units);
  }

  @override
  void dispose() {
    _heightController.dispose();
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  String? _validatePositiveNumber(String? value) {
    final number = double.tryParse((value ?? '').trim());
    if (number == null || number <= 0 || !number.isFinite) {
      return tr(context, 'invalidNumber');
    }
    return null;
  }

  Future<void> _saveAndContinue() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    setState(() => _genderError = _gender == null);
    if (!formValid || _gender == null) return;

    setState(() => _isSaving = true);
    try {
      // TEMP: remember only completion locally so onboarding navigation can be tested.
      // The actual profile values must be sent to the backend when its API is ready.
      await ProfileStore.setComplete(true);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPageLayout(
      showBackButton: false,
      showBrand: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF3FF),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  tr(context, 'yourHealthJourney'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              tr(context, 'personalInfoTitle'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 23),
            ),
            const SizedBox(height: 8),
            Text(
              tr(context, 'personalInfoDescription'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12.5, height: 1.45),
            ),
            const SizedBox(height: 25),
            FormInput(
              label: tr(context, 'height'),
              hint: tr(context, 'heightHint'),
              controller: _heightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              suffixText: _units.heightUnit,
              validator: _validatePositiveNumber,
            ),
            const SizedBox(height: 16),
            FormInput(
              label: tr(context, 'currentWeight'),
              hint: tr(context, 'currentWeightHint'),
              controller: _currentWeightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              suffixText: _units.weightUnit,
              validator: _validatePositiveNumber,
            ),
            const SizedBox(height: 16),
            FormInput(
              label: tr(context, 'targetWeight'),
              hint: tr(context, 'targetWeightHint'),
              controller: _targetWeightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              suffixText: _units.weightUnit,
              validator: _validatePositiveNumber,
            ),
            const SizedBox(height: 18),
            Text(tr(context, 'gender'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _GenderButton(label: tr(context, 'male'), icon: Icons.male, selected: _gender == 'male', onTap: () => setState(() { _gender = 'male'; _genderError = false; }))),
                const SizedBox(width: 10),
                Expanded(child: _GenderButton(label: tr(context, 'female'), icon: Icons.female, selected: _gender == 'female', onTap: () => setState(() { _gender = 'female'; _genderError = false; }))),
              ],
            ),
            if (_genderError) ...[
              const SizedBox(height: 6),
              Text(tr(context, 'selectGender'), style: const TextStyle(color: AppColors.error, fontSize: 12)),
            ],
            const SizedBox(height: 17),
            _buildDropdown(
              label: tr(context, 'activityLevel'),
              hint: tr(context, 'selectActivity'),
              value: _activityLevel,
              items: [
                DropdownMenuItem(value: 'low', child: Text(tr(context, 'lowActivity'))),
                DropdownMenuItem(value: 'moderate', child: Text(tr(context, 'moderateActivity'))),
                DropdownMenuItem(value: 'high', child: Text(tr(context, 'highActivity'))),
              ],
              errorMessage: tr(context, 'selectActivityError'),
              onChanged: (value) => setState(() => _activityLevel = value),
            ),
            const SizedBox(height: 17),
            _buildDropdown(
              label: tr(context, 'primaryGoal'),
              hint: tr(context, 'selectGoal'),
              value: _goal,
              items: [
                DropdownMenuItem(value: 'lose', child: Text(tr(context, 'loseWeight'))),
                DropdownMenuItem(value: 'maintain', child: Text(tr(context, 'maintainWeight'))),
                DropdownMenuItem(value: 'gain', child: Text(tr(context, 'gainWeight'))),
              ],
              errorMessage: tr(context, 'selectGoalError'),
              onChanged: (value) => setState(() => _goal = value),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: tr(context, 'saveContinue'),
              icon: Icons.arrow_forward,
              isLoading: _isSaving,
              onPressed: _saveAndContinue,
            ),
            const SizedBox(height: 13),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 13, color: AppColors.mutedText),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    tr(context, 'privateInfo'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 10.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required String errorMessage,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 7),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(),
          hint: Text(hint, overflow: TextOverflow.ellipsis),
          items: items,
          onChanged: onChanged,
          validator: (selected) => selected == null ? errorMessage : null,
        ),
      ],
    );
  }
}

class _GenderButton extends StatelessWidget {
  const _GenderButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: selected ? const Color(0xFFEFF3FF) : Colors.white,
        foregroundColor: selected ? AppColors.primary : AppColors.text,
        side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 19),
          const SizedBox(width: 6),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
