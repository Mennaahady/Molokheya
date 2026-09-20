/// Joins short facts about a recipe — prep time, cook time, cost — into one
/// line that only ever breaks at a separator.
///
/// Each fact is held together with non-breaking spaces. At 375 width this
/// line runs a few pixels past a single row on most cards, and Flutter broke
/// it at the last ordinary space it found, stranding "EGP" alone on a second
/// line away from the number it belongs to. Breaking at the separators
/// instead gives "20 min prep · 50 min cook" above "64 EGP".
String metaLine(List<String> parts) =>
    parts.map((part) => part.replaceAll(' ', '\u00A0')).join(' · ');
