import '../core/labels.dart';
import '../src/rust/dto/cards.dart';

const _comicFormats = {'MANGA', 'NOVEL', 'ONE_SHOT'};
const _shown = 2;

String unitLabelOf(MediaCardDto card) =>
    _comicFormats.contains(card.format?.toUpperCase()) ? 'chapter' : 'eps';

String mediaMeta(MediaCardDto card, {String? unitLabel}) {
  final year = card.year;
  final units = unitsMeta(card, unitLabel: unitLabel);
  final facts = [if (year != null) '$year', ?formatLabel(card.format), ?units];
  if (facts.isEmpty) return card.latestLabel ?? '';
  return facts.take(_shown).join(' · ');
}

String? unitsMeta(MediaCardDto card, {String? unitLabel}) {
  final units = card.unitCount;
  if (units == null) return null;
  return '$units ${unitLabel ?? unitLabelOf(card)}';
}
