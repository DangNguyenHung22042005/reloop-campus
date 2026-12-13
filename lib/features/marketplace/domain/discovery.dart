import 'dart:math';

import 'listing_search.dart';
import 'marketplace_models.dart';

enum Signal {
  view(1),
  search(2),
  save(3),
  offer(5),
  complete(8);

  const Signal(this.weight);
  final int weight;
}

class Activity {
  const Activity(this.kind, this.id, this.category, this.term, this.at);
  final Signal kind;
  final String id, category, term;
  final DateTime at;
  Map<String, dynamic> toMap() => {
    'kind': kind.name,
    'id': id,
    'category': category,
    'term': term,
    'time': at.millisecondsSinceEpoch,
  };
  factory Activity.fromMap(Map<String, dynamic> m) => Activity(
    Signal.values.byName(m['kind']),
    m['id'],
    m['category'],
    m['term'],
    DateTime.fromMillisecondsSinceEpoch(m['time']),
  );
  double weight(DateTime now) =>
      kind.weight *
      pow(.5, max(0, now.difference(at).inHours) / 336).toDouble();
}

class Discovery {
  const Discovery({this.enabled = true, this.events = const []});
  final bool enabled;
  final List<Activity> events;

  // A new visit moves the item to the front, but only adds a point after 24h.
  Discovery record(Activity event) {
    if (!enabled) return this;
    bool same(Activity e) => e.kind == event.kind && e.id == event.id;
    final previous = events.where(same).toList();
    final repeat =
        previous.isNotEmpty &&
        event.at.difference(previous.first.at) < const Duration(days: 1);
    if (repeat && event.kind != Signal.view ||
        previous.isNotEmpty &&
            (event.kind == Signal.offer || event.kind == Signal.complete)) {
      return this;
    }
    final remove = repeat
        ? previous.first
        : previous.length >= 3
        ? previous.last
        : null;
    return Discovery(
      events: [
        event,
        ...events.where(
          (e) => e != remove && event.at.difference(e.at).inDays < 90,
        ),
      ].take(80).toList(),
    );
  }

  List<Listing> recent(List<Listing> items) {
    if (!enabled) return [];
    final byId = {for (final item in items) item.id: item};
    return events
        .where((e) => e.kind == Signal.view)
        .map((e) => e.id)
        .toSet()
        .map((id) => byId[id])
        .whereType<Listing>()
        .take(10)
        .toList();
  }

  static int newest(Listing a, Listing b) => b.createdAt.compareTo(a.createdAt);
  List<Listing> rank(List<Listing> items, DateTime now) {
    final scores = <String, double>{};
    final signals = [
      if (enabled)
        for (final e in events)
          if (now.difference(e.at).inDays < 90)
            (
              event: e,
              terms: e.term.split(' ').where((s) => s.length > 1).toList(),
              weight: e.weight(now),
            ),
    ];
    for (final item in items) {
      final title = normalizeSearch(item.title);
      final text = '$title ${normalizeSearch(item.category)}';
      double score = 0;
      for (final signal in signals) {
        final event = signal.event;
        final terms = signal.terms;
        final same = event.category == item.category;
        final matches =
            terms.isNotEmpty &&
            (event.kind == Signal.search
                ? terms.every(text.contains)
                : terms
                      .where((word) => word.length >= 3)
                      .any(title.split(' ').contains));
        if (same || matches || event.id == item.id) {
          score += signal.weight;
        }
      }
      scores[item.id] = score;
    }
    return [...items]..sort((a, b) {
      final byScore = scores[b.id]!.compareTo(scores[a.id]!);
      return byScore != 0 ? byScore : newest(a, b);
    });
  }

  static List<Listing> similar(Listing source, List<Listing> items) {
    final words = normalizeSearch(source.title)
        .split(' ')
        .where((s) => s.length > 2)
        .toSet();
    int score(Listing item) {
      final overlap = words
          .intersection(normalizeSearch(item.title).split(' ').toSet())
          .length;
      return (source.category == item.category ? 4 : 0) + overlap;
    }

    return items.where((i) => i.id != source.id && score(i) > 0).toList()
      ..sort((a, b) {
        final diff = score(b) - score(a);
        return diff != 0 ? diff : newest(a, b);
      });
  }
}
