import 'package:flutter/material.dart';
import 'package:liste/core/utils/enums.dart';

class CustomDropdown extends StatefulWidget {
  final List<ListeningCategory> items;
  final String hintText;
  final Function(ListeningCategory?) onChanged;
  final ListeningCategory? value;

  const CustomDropdown({
    Key? key,
    required this.items,
    required this.onChanged,
    this.hintText = 'Select an option',
    this.value,
  }) : super(key: key);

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
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade400),
        color: Colors.white
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ListeningCategory>(
          value: selectedValue,
          dropdownColor:Colors.white,
          isExpanded: true,
          hint: Text(widget.hintText),
          items: widget.items.map((ListeningCategory item) {
            return DropdownMenuItem<ListeningCategory>(
              value: item,
              child: Text(
                item.displayName,
                style: const TextStyle(fontSize: 14),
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
