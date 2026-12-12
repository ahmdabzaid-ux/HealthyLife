import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import 'nutrition_ui.dart';

/// The barcode way into a meal.
///
/// Nothing reads barcodes yet: the product lookup is the AI service's
/// `POST /api/ai/v1/barcode/lookup`, which the app has no client for. Rather
/// than show a scanner that cannot read anything, the screen says so and keeps
/// the number the user typed with the entry they add by hand, so the code is
/// not lost.
class NutritionBarcodeScreen extends StatefulWidget {
  const NutritionBarcodeScreen({super.key, required this.date});

  final DateTime date;

  @override
  State<NutritionBarcodeScreen> createState() => _NutritionBarcodeScreenState();
}

class _NutritionBarcodeScreenState extends State<NutritionBarcodeScreen> {
  final TextEditingController _code = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _continueManually() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_code.text.trim());
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: nutritionTheme(),
    child: Scaffold(
      appBar: AppPageHeader(title: tr(context, 'barcode')),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        children: <Widget>[
          NutritionCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: nutritionPaleBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: NutritionBarcodeIcon(
                            color: nutritionBlue,
                            width: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr(context, 'scanOrTypeTheProductBarcode'),
                          style: TextStyle(
                            color: nutritionText,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _code,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(RegExp('[0-9]')),
                      LengthLimitingTextInputFormatter(14),
                    ],
                    decoration: InputDecoration(
                      labelText: tr(context, 'barcodeNumber'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? tr(context, 'barcodeNumber')
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tr(context, 'barcodeLookupUnavailable'),
                    style: TextStyle(color: nutritionMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          NutritionPrimaryButton(
            label: tr(context, 'addCaloriesManually'),
            icon: Icons.edit_note_rounded,
            onPressed: _continueManually,
          ),
        ],
      ),
    ),
  );
}
