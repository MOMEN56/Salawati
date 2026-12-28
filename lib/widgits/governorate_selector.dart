import 'package:flutter/material.dart';
import 'package:salawati/core/app_strings.dart';
import 'package:salawati/core/app_style.dart';

class GovernorateSelector extends StatelessWidget {
  const GovernorateSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(12));
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          AppStrings.governorate,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: AppStyle.spacing(context) / 2),
        LayoutBuilder(
          builder: (context, bounds) => Theme(
            data: theme.copyWith(highlightColor: AppStyle.gold.withAlpha(55)),
            child: PopupMenuButton<String>(
              tooltip: AppStrings.governorate,
              initialValue: value,
              onSelected: onChanged,
              color: theme.scaffoldBackgroundColor,
              borderRadius: radius,
              shape: const RoundedRectangleBorder(borderRadius: radius),
              constraints: BoxConstraints(
                minWidth: bounds.maxWidth,
                maxWidth: bounds.maxWidth,
                maxHeight: kMinInteractiveDimension * 6,
              ),
              itemBuilder: (context) => [
                for (final city in AppStrings.governorates.keys)
                  _menuItem(city),
              ],
              child: Container(
                constraints:
                    const BoxConstraints(minHeight: kMinInteractiveDimension),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppStyle.gold),
                ),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(AppStrings.governorates[value]!,
                            style: const TextStyle(fontSize: 18))),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(String name) {
    final selected = name == value;
    return PopupMenuItem(
      value: name,
      child: Semantics(
        selected: selected,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Row(
            children: [
              Expanded(
                  child: Text(AppStrings.governorates[name]!,
                      style: const TextStyle(fontSize: 18))),
              if (selected) const Icon(Icons.check, color: AppStyle.gold),
            ],
          ),
        ),
      ),
    );
  }
}
