import 'package:flutter/material.dart';
import '../../domain/entities/event.dart';
import '../../l10n/app_localizations.dart';

extension EventUIExtension on Event {
  String displayTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return title.trim().isEmpty
        ? l10n.noTitle
        : title;
  }
}