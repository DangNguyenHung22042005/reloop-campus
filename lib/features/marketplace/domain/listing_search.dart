import 'marketplace_models.dart';

const campusCategories = [
  'Tất cả',
  'Sách',
  'Điện tử',
  'Nội thất',
  'Thời trang',
  'Di chuyển',
];

const _groups = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};
final _fold = {
  for (final entry in _groups.entries)
    for (final c in entry.value.split('')) c: entry.key,
};

String normalizeSearch(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
    .split('')
    .map((c) => _fold[c] ?? c)
    .join()
    .replaceAll(RegExp('[^a-z0-9]+'), ' ')
    .trim();

bool matchesTerms(Listing item, List<String> terms) {
  if (terms.isEmpty) return true;
  final text = normalizeSearch(
    '${item.title} ${item.category} ${item.description}',
  );
  return terms.every(text.contains);
}
