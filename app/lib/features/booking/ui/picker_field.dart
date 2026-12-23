import 'package:material_ui/material_ui.dart';

/// Looks and validates like a text field, but opens a picker when tapped.
class PickerField<T> extends FormField<T> {
  PickerField({
    required String label,
    required Widget icon,
    required String Function(T value) format,
    required Future<T?> Function() onPick,
    required ValueChanged<T> onChanged,
    super.validator,
    super.key,
  }) : super(
         builder: (field) {
           final value = field.value;
           return InkWell(
             borderRadius: BorderRadius.circular(12),
             onTap: () async {
               // Otherwise the keyboard comes back when the picker closes.
               FocusManager.instance.primaryFocus?.unfocus();
               final picked = await onPick();
               if (picked == null || !field.mounted) return;
               onChanged(picked);
               field.didChange(picked);
               if (field.hasError) field.validate();
             },
             child: InputDecorator(
               isEmpty: value == null,
               decoration: InputDecoration(
                 labelText: label,
                 prefixIcon: icon,
                 suffixIcon: const Icon(Icons.chevron_right),
                 errorText: field.errorText,
               ),
               child: value == null
                   ? null
                   : Text(
                       format(value),
                       maxLines: 2,
                       overflow: TextOverflow.ellipsis,
                     ),
             ),
           );
         },
       );
}
