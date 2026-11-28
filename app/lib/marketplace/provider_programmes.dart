import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../l10n/provider_profile_strings.dart';
import 'provider_price.dart';

class ProgrammeEditor extends StatefulWidget {
  const ProgrammeEditor({super.key, this.offer, required this.currency});
  final Map<String, dynamic>? offer;
  final String currency;
  @override
  State<ProgrammeEditor> createState() => _ProgrammeEditorState();
}

class _ProgrammeEditorState extends State<ProgrammeEditor> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      course = TextEditingController(),
      rate = TextEditingController(),
      currency = TextEditingController();
  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    name.text = offer?['title'] as String? ?? '';
    course.text = offer?['lesson_details'] as String? ?? '';
    currency.text = offer?['currency'] as String? ?? widget.currency;
    if (offer != null) {
      rate.text = priceForEditing(offer['rate_minor'] as int, currency.text);
    }
  }

  @override
  void dispose() {
    for (final c in [name, course, rate, currency]) {
      c.dispose();
    }
    super.dispose();
  }

  String get code => currency.text.trim().toUpperCase();

  void _save() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(context, <String, dynamic>{
      'id': widget.offer?['id'] ?? const Uuid().v4(),
      'title': name.text.trim(),
      'lesson_details': course.text.trim(),
      'currency': code,
      'rate_minor': parseProviderPrice(rate.text, code),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = ProviderProfileStrings.of(context);
    return AlertDialog(
      title: Text(widget.offer == null ? l.addProgramme : l.editProgramme),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                maxLength: 100,
                autofocus: true,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? l.programmeName : null,
                decoration: InputDecoration(labelText: l.programmeName),
              ),
              TextFormField(
                controller: course,
                maxLength: 1600,
                maxLines: 3,
                decoration: InputDecoration(labelText: l.lessonDetails),
              ),
              TextFormField(
                controller: rate,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (_) => parseProviderPrice(rate.text, code) == null
                    ? l.priceInvalid
                    : null,
                decoration: InputDecoration(labelText: l.price),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: currency,
                maxLength: 3,
                textCapitalization: TextCapitalization.characters,
                validator: (_) =>
                    validCurrencyCode(code) ? null : l.codeInvalid,
                decoration: InputDecoration(labelText: l.currency),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _save, child: Text(l.applyProgramme)),
      ],
    );
  }
}
