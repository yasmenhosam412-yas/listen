import 'package:flutter/material.dart';

class SearchLangRow extends StatelessWidget {
  final bool isEnglish;
  final VoidCallback changeLang;
  final VoidCallback clearSearch;
  final TextEditingController searchController;
  final Function(String) onSearchChanged;
  const SearchLangRow({super.key, required this.isEnglish, required this.changeLang, required this.clearSearch, required this.searchController, required this.onSearchChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: changeLang,
          icon: Icon(Icons.language, size: 18),
          label: Text(isEnglish ? "EN" : "AR"),
          style: ElevatedButton.styleFrom(
            elevation: 0,
            backgroundColor: Colors.grey[200],
            foregroundColor: Colors.black87,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: searchController,
            builder: (_, value, __) {
              return TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Search podcasts...",
                  prefixIcon: Icon(Icons.search),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                    icon: Icon(Icons.clear),
                    onPressed: clearSearch,
                  )
                      : null,
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

