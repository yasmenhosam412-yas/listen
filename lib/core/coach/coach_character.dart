import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';

enum CoachCharacterId {
  noura,
  rami,
  lulu,
  ziad,
  mira,
  sara,
  omar,
  yara,
  kareem,
}

enum CoachAnimStyle { bob, bounce, sway, sparkle, pulse }

class CoachCharacter {
  const CoachCharacter({
    required this.id,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.skin,
    required this.hair,
    required this.animStyle,
    required this.focusCategories,
  });

  final CoachCharacterId id;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color skin;
  final Color hair;
  final CoachAnimStyle animStyle;
  final List<ListeningCategory> focusCategories;

  String get name {
    switch (id) {
      case CoachCharacterId.noura:
        return AppTexts.coachNouraName;
      case CoachCharacterId.rami:
        return AppTexts.coachRamiName;
      case CoachCharacterId.lulu:
        return AppTexts.coachLuluName;
      case CoachCharacterId.ziad:
        return AppTexts.coachZiadName;
      case CoachCharacterId.mira:
        return AppTexts.coachMiraName;
      case CoachCharacterId.sara:
        return AppTexts.coachSaraName;
      case CoachCharacterId.omar:
        return AppTexts.coachOmarName;
      case CoachCharacterId.yara:
        return AppTexts.coachYaraName;
      case CoachCharacterId.kareem:
        return AppTexts.coachKareemName;
    }
  }

  String get title {
    switch (id) {
      case CoachCharacterId.noura:
        return AppTexts.coachNouraTitle;
      case CoachCharacterId.rami:
        return AppTexts.coachRamiTitle;
      case CoachCharacterId.lulu:
        return AppTexts.coachLuluTitle;
      case CoachCharacterId.ziad:
        return AppTexts.coachZiadTitle;
      case CoachCharacterId.mira:
        return AppTexts.coachMiraTitle;
      case CoachCharacterId.sara:
        return AppTexts.coachSaraTitle;
      case CoachCharacterId.omar:
        return AppTexts.coachOmarTitle;
      case CoachCharacterId.yara:
        return AppTexts.coachYaraTitle;
      case CoachCharacterId.kareem:
        return AppTexts.coachKareemTitle;
    }
  }

  String get bio {
    switch (id) {
      case CoachCharacterId.noura:
        return AppTexts.coachNouraBio;
      case CoachCharacterId.rami:
        return AppTexts.coachRamiBio;
      case CoachCharacterId.lulu:
        return AppTexts.coachLuluBio;
      case CoachCharacterId.ziad:
        return AppTexts.coachZiadBio;
      case CoachCharacterId.mira:
        return AppTexts.coachMiraBio;
      case CoachCharacterId.sara:
        return AppTexts.coachSaraBio;
      case CoachCharacterId.omar:
        return AppTexts.coachOmarBio;
      case CoachCharacterId.yara:
        return AppTexts.coachYaraBio;
      case CoachCharacterId.kareem:
        return AppTexts.coachKareemBio;
    }
  }

  String get storageId => id.name;

  static CoachCharacter byId(String? raw) {
    final id = CoachCharacterId.values.firstWhere(
      (e) => e.name == (raw ?? '').trim(),
      orElse: () => CoachCharacterId.noura,
    );
    return catalog.firstWhere((c) => c.id == id);
  }

  static const List<CoachCharacter> catalog = [
    CoachCharacter(
      id: CoachCharacterId.noura,
      primary: Color(0xFFFF7A59),
      secondary: Color(0xFFFFC8B8),
      accent: Color(0xFFFFE08A),
      skin: Color(0xFFFFE0C2),
      hair: Color(0xFF5B3A29),
      animStyle: CoachAnimStyle.bob,
      focusCategories: [
        ListeningCategory.education,
        ListeningCategory.languageLearning,
        ListeningCategory.selfImprovement,
        ListeningCategory.history,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.rami,
      primary: Color(0xFF2BB673),
      secondary: Color(0xFFB6F0D2),
      accent: Color(0xFFFFD166),
      skin: Color(0xFFF2C9A0),
      hair: Color(0xFF2A1F16),
      animStyle: CoachAnimStyle.bounce,
      focusCategories: [
        ListeningCategory.sports,
        ListeningCategory.health,
        ListeningCategory.business,
        ListeningCategory.selfImprovement,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.lulu,
      primary: Color(0xFF9B6BFF),
      secondary: Color(0xFFE4D4FF),
      accent: Color(0xFFFF8FB8),
      skin: Color(0xFFFFE4D6),
      hair: Color(0xFF6B3FA0),
      animStyle: CoachAnimStyle.sparkle,
      focusCategories: [
        ListeningCategory.fiction,
        ListeningCategory.arts,
        ListeningCategory.comedy,
        ListeningCategory.tvAndFilm,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.ziad,
      primary: Color(0xFF3E9BE8),
      secondary: Color(0xFFC9E6FF),
      accent: Color(0xFF7CF5C8),
      skin: Color(0xFFE8C4A8),
      hair: Color(0xFF1F2A37),
      animStyle: CoachAnimStyle.sway,
      focusCategories: [
        ListeningCategory.science,
        ListeningCategory.technology,
        ListeningCategory.news,
        ListeningCategory.history,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.mira,
      primary: Color(0xFF4DB6A0),
      secondary: Color(0xFFD2F4EB),
      accent: Color(0xFFFFB4A2),
      skin: Color(0xFFFFD9C2),
      hair: Color(0xFF3D2B1F),
      animStyle: CoachAnimStyle.pulse,
      focusCategories: [
        ListeningCategory.spirituality,
        ListeningCategory.societyAndCulture,
        ListeningCategory.music,
        ListeningCategory.health,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.sara,
      primary: Color(0xFFE85D75),
      secondary: Color(0xFFFFD0D8),
      accent: Color(0xFFFFC857),
      skin: Color(0xFFF3C7A8),
      hair: Color(0xFF1A1410),
      animStyle: CoachAnimStyle.sway,
      focusCategories: [
        ListeningCategory.trueCrime,
        ListeningCategory.news,
        ListeningCategory.societyAndCulture,
        ListeningCategory.government,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.omar,
      primary: Color(0xFF5C6BC0),
      secondary: Color(0xFFD5DAF7),
      accent: Color(0xFFFFB74D),
      skin: Color(0xFFE2B48E),
      hair: Color(0xFF2C2118),
      animStyle: CoachAnimStyle.bob,
      focusCategories: [
        ListeningCategory.business,
        ListeningCategory.technology,
        ListeningCategory.government,
        ListeningCategory.news,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.yara,
      primary: Color(0xFFFF6B9D),
      secondary: Color(0xFFFFD6E5),
      accent: Color(0xFF7CFFCB),
      skin: Color(0xFFFFE2CF),
      hair: Color(0xFF8B3A2F),
      animStyle: CoachAnimStyle.sparkle,
      focusCategories: [
        ListeningCategory.music,
        ListeningCategory.comedy,
        ListeningCategory.tvAndFilm,
        ListeningCategory.podcasts,
      ],
    ),
    CoachCharacter(
      id: CoachCharacterId.kareem,
      primary: Color(0xFF8D6E63),
      secondary: Color(0xFFE8D5C4),
      accent: Color(0xFF81D4FA),
      skin: Color(0xFFD7A57A),
      hair: Color(0xFF3E2723),
      animStyle: CoachAnimStyle.pulse,
      focusCategories: [
        ListeningCategory.history,
        ListeningCategory.fiction,
        ListeningCategory.arts,
        ListeningCategory.societyAndCulture,
      ],
    ),
  ];

  /// Picks a category to recommend: prefers overlap with user interests.
  ListeningCategory recommendCategory(List<String> userInterestNames) {
    final ordered = recommendCategories(userInterestNames);
    return ordered.isNotEmpty ? ordered.first : focusCategories.first;
  }

  /// Ordered categories for a multi-stop playlist across the user's interests.
  List<ListeningCategory> recommendCategories(List<String> userInterestNames) {
    final resolved = <ListeningCategory>[];
    for (final name in userInterestNames) {
      final token = name.trim();
      if (token.isEmpty) continue;
      ListeningCategory? match;
      for (final cat in ListeningCategory.values) {
        if (cat.name == token ||
            cat.name.toLowerCase() == token.toLowerCase() ||
            cat.displayName == token ||
            cat.arabicName == token) {
          match = cat;
          break;
        }
      }
      if (match != null && !resolved.contains(match)) {
        resolved.add(match);
      }
    }

    final preferred = focusCategories.where(resolved.contains).toList();
    final rest = resolved.where((c) => !preferred.contains(c)).toList();
    final ordered = [...preferred, ...rest];
    if (ordered.isNotEmpty) return ordered;
    return List<ListeningCategory>.from(focusCategories);
  }
}
