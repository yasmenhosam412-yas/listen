import 'package:flutter/material.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
        border: Border.all(color: HomePageTheme.hairline),
        color: HomePageTheme.surface,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ListeningCategory>(
          value: selectedValue,
          dropdownColor: HomePageTheme.surface,
          iconEnabledColor: HomePageTheme.inkMuted,
          isExpanded: true,
          hint: Text(
            widget.hintText,
            style: TextStyle(color: HomePageTheme.inkMuted),
          ),
          items: widget.items.map((ListeningCategory item) {
            return DropdownMenuItem<ListeningCategory>(
              value: item,
              child: Text(
                item.displayName,
                style: TextStyle(
                  fontSize: 14,
                  color: HomePageTheme.inkPrimary,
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
