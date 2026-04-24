import 'package:flutter/material.dart';
import 'package:liste/core/utils/enums.dart';

class CustomDropdown extends StatefulWidget {
  final List<ListeningCategory> items;
  final String hintText;
  final Function(ListeningCategory?) onChanged;
  final ListeningCategory? value;

  const CustomDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.hintText = 'Select an option',
    this.value,
  });

  @override
  State<CustomDropdown> createState() => _CustomDropdownState();
}

class _CustomDropdownState extends State<CustomDropdown> {
  ListeningCategory? selectedValue;

  @override
  void initState() {
    super.initState();
    selectedValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant CustomDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      selectedValue = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
        color: isDark ? theme.colorScheme.surface : Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ListeningCategory>(
          value: selectedValue,
          dropdownColor: isDark ? theme.colorScheme.surface : Colors.white,
          iconEnabledColor: isDark ? Colors.white70 : Colors.black54,
          isExpanded: true,
          hint: Text(
            widget.hintText,
            style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
          ),
          items: widget.items.map((ListeningCategory item) {
            return DropdownMenuItem<ListeningCategory>(
              value: item,
              child: Text(
                item.displayName,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              selectedValue = value;
            });
            widget.onChanged(value);
          },
        ),
      ),
    );
  }
}
