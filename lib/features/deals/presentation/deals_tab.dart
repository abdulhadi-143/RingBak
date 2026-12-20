import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/ringbak_theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// Fırsatlar: student deals, discounted menus, 30s rotating QR and
/// stamp cards. Venues load from Firebase RTDB `/venues`; Örnek Mod
/// adds the Çiftlikköy pilot venues. Stamps persist locally and sync
/// to `/stamps/$studentId` when online (local fallback).
class Venue {
  const Venue({
    required this.id,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
    required this.hours,
    required this.stampTarget,
    required this.stampReward,
    required this.badge,
    required this.dealTitle,
    required this.expiresAtMs,
    required this.menu,
  });

  factory Venue.fromJson(Map<String, Object?> json) {
    final deals = json['deals'];
    final firstDeal = deals is List && deals.isNotEmpty && deals.first is Map
        ? Map<String, Object?>.from(deals.first as Map)
        : const <String, Object?>{};
    final rawMenu = json['menu'];
    return Venue(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      category: '${json['category'] ?? 'kafe'}',
      lat: (json['lat'] as num?)?.toDouble() ?? 36.784,
      lng: (json['lng'] as num?)?.toDouble() ?? 34.534,
      hours: '${json['hours'] ?? ''}',
      stampTarget: (json['stampTarget'] as num?)?.toInt() ?? 5,
      stampReward: '${json['stampReward'] ?? ''}',
      badge: '${firstDeal['badge'] ?? ''}',
      dealTitle: '${firstDeal['title'] ?? ''}',
      expiresAtMs: (firstDeal['expiresAt'] as num?)?.toInt() ?? 0,
      menu: [
        if (rawMenu is List)
          for (final item in rawMenu)
            if (item is Map)
              MenuItem(
                name: '${item['name'] ?? ''}',
                price: (item['price'] as num?)?.toDouble() ?? 0,
                studentPrice: (item['studentPrice'] as num?)?.toDouble() ?? 0,
              ),
      ],
    );
  }

  final String id;
  final String name;
  final String category;
  final double lat;
  final double lng;
  final String hours;
  final int stampTarget;
  final String stampReward;
  final String badge;
  final String dealTitle;
  final int expiresAtMs;
  final List<MenuItem> menu;
}

class MenuItem {
  const MenuItem({
    required this.name,
    required this.price,
    required this.studentPrice,
  });

  final String name;
  final double price;
  final double studentPrice;
}

const List<Venue> _sampleVenues = [
  Venue(
    id: 'kose_kahve',
    name: 'Köşe Kahve',
    category: 'kafe',
    lat: 36.7868,
    lng: 34.5352,
    hours: '07:30 - 00:00',
    stampTarget: 5,
    stampReward: 'Bedava filtre kahve veya latte',
    badge: '%50',
    dealTitle: 'Latte yarı fiyat (Öğrenci)',
    expiresAtMs: 1798675200000,
    menu: [
      MenuItem(name: 'Latte', price: 120, studentPrice: 95),
      MenuItem(name: 'Americano', price: 95, studentPrice: 75),
    ],
  ),
  Venue(
    id: 'kampus_tost_evi',
    name: 'Çiftlikköy Tost & Sandviç',
    category: 'fast_food',
    lat: 36.781,
    lng: 34.5322,
    hours: '08:00 - 22:00',
    stampTarget: 4,
    stampReward: 'Bedava karışık tost + ayran',
    badge: '%20',
    dealTitle: 'Öğrenci Menüde %20 İndirim',
    expiresAtMs: 1798675200000,
    menu: [
      MenuItem(name: 'Karışık Tost + Ayran', price: 140, studentPrice: 112),
      MenuItem(name: 'Tavuklu Sandviç', price: 130, studentPrice: 105),
    ],
  ),
  Venue(
    id: 'limonluk_tatli',
    name: 'Limonluk Waffle & Tatlı',
    category: 'tatli',
    lat: 36.7861,
    lng: 34.5361,
    hours: '11:00 - 23:30',
    stampTarget: 5,
    stampReward: '2. Waffle %50 indirimli',
    badge: '%15',
    dealTitle: 'Tüm tatlılarda %15 öğrenci indirimi',
    expiresAtMs: 1798675200000,
    menu: [
      MenuItem(name: 'Klasik Waffle', price: 180, studentPrice: 153),
      MenuItem(name: 'Magnolia', price: 120, studentPrice: 102),
    ],
  ),
  Venue(
    id: 'sofra_ev_yemek',
    name: 'Kampüs Sofra Ev Yemekleri',
    category: 'restoran',
    lat: 36.7834,
    lng: 34.5335,
    hours: '10:30 - 21:30',
    stampTarget: 6,
    stampReward: '1 gün ücretsiz öğrenci tabağı',
    badge: '%25',
    dealTitle: 'Öğrenci tabağında %25 indirim',
    expiresAtMs: 1798675200000,
    menu: [
      MenuItem(name: 'Öğrenci Tabağı', price: 160, studentPrice: 120),
    ],
  ),
];

class DealsTab extends ConsumerStatefulWidget {
  const DealsTab({super.key, required this.onShowCode});

  /// Jump to Kodum sub-tab (used by venue sheet in parent flows).
  final VoidCallback onShowCode;

  @override
  ConsumerState<DealsTab> createState() => _DealsTabState();
}

class _DealsTabState extends ConsumerState<DealsTab> {
  static const String _rtdb =
      'https://ringbak-default-rtdb.europe-west1.firebasedatabase.app';
  static const List<(String, String)> _categories = [
    ('all', 'Tümü'),
    ('kafe', 'Kafe'),
    ('fast_food', 'Fast food'),
    ('tatli', 'Tatlı'),
    ('restoran', 'Restoran'),
  ];

  int _subTab = 0;
  String _category = 'all';
  bool _sampleMode = true;
  List<Venue> _remoteVenues = const [];
  String _studentId = '';
  Map<String, int> _stamps = {};
  Timer? _tick;
  int _nowMs = DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _loadLocal();
    unawaited(_loadVenues());
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _nowMs = DateTime.now().millisecondsSinceEpoch);
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _loadLocal() {
    final prefs = ref.read(sharedPreferencesProvider);
    var id = prefs?.getString('ringbak_student_id') ?? '';
    if (id.isEmpty) {
      final random = math.Random();
      id = 'RB-${100000 + random.nextInt(900000)}';
      unawaited(
          prefs?.setString('ringbak_student_id', id) ?? Future<void>.value());
    }
    final raw = prefs?.getString('ringbak_stamps');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _stamps = {
            for (final entry in decoded.entries)
              '${entry.key}': (entry.value as num?)?.toInt() ?? 0,
          };
        }
      } on FormatException {
        _stamps = {};
      }
    }
    _studentId = id;
  }

  Future<void> _loadVenues() async {
    try {
      final response = await http
          .get(Uri.parse('$_rtdb/venues.json'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return;
      final venues = <Venue>[
        for (final value in decoded.values)
          if (value is Map) Venue.fromJson(Map<String, Object?>.from(value)),
      ];
      if (mounted) setState(() => _remoteVenues = venues);
    } on Object {
      // Offline: sample mode / empty state covers it.
    }
  }

  List<Venue> get _venues {
    final byId = <String, Venue>{
      for (final venue in _remoteVenues) venue.id: venue,
      if (_sampleMode)
        for (final venue in _sampleVenues) venue.id: venue,
    };
    return byId.values
        .where((v) => _category == 'all' || v.category == _category)
        .toList();
  }

  Future<void> _addStamp(Venue venue) async {
    setState(() {
      _stamps = {
        ..._stamps,
        venue.id: ((_stamps[venue.id] ?? 0) + 1).clamp(0, venue.stampTarget),
      };
    });
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs?.setString('ringbak_stamps', jsonEncode(_stamps));
    try {
      await http
          .put(
            Uri.parse('$_rtdb/stamps/$_studentId.json'),
            body: jsonEncode(_stamps),
          )
          .timeout(const Duration(seconds: 6));
    } on Object {
      // Local fallback already saved.
    }
  }

  String _countdown(int expiresAtMs) {
    final left = expiresAtMs - _nowMs;
    if (left <= 0) return 'Süre doldu';
    final hours = left ~/ 3600000;
    final minutes = (left % 3600000) ~/ 60000;
    final seconds = (left % 60000) ~/ 1000;
    if (hours >= 24) return '${hours ~/ 24}g ${hours % 24}sa kaldı';
    return '${hours}sa ${minutes}dk ${seconds}sn kaldı';
  }

  @override
  Widget build(BuildContext context) {
    final venues = _venues;
    return ListView(
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        const RingBakEditorialHero(
          watermark: 'FIRSAT',
          title: 'Bugün nerede yiyoruz?',
          subtitle: 'Çiftlikköy · öğrenci fiyatları',
          badgeCount: '3',
          badgeLabel: 'sekme',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: Center(
                      child: Text(['Keşfet', 'Kodum', 'Kartlarım'][i]),
                    ),
                    selected: _subTab == i,
                    selectedColor: RingBakColors.orange,
                    onSelected: (_) => setState(() => _subTab = i),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_subTab == 0) ..._discover(context, venues),
        if (_subTab == 1) _code(context),
        if (_subTab == 2) _cards(context, venues),
      ],
    );
  }

  List<Widget> _discover(BuildContext context, List<Venue> venues) {
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children: [
            const Text('Örnek Mod'),
            Switch(
              value: _sampleMode,
              activeThumbColor: RingBakColors.orange,
              onChanged: (value) => setState(() => _sampleMode = value),
            ),
          ],
        ),
      ),
      SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          children: [
            for (final category in _categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category.$2),
                  selected: _category == category.$1,
                  selectedColor: RingBakColors.orange,
                  onSelected: (_) => setState(() => _category = category.$1),
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
        child: _VenueMap(
          venues: venues,
          onTap: (venue) => _openVenue(context, venue),
        ),
      ),
      for (final venue in venues)
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: GestureDetector(
            onTap: () => _openVenue(context, venue),
            child: RingBakGlassCard(
              borderRadius: 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          venue.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (venue.badge.isNotEmpty)
                        Chip(
                          label: Text(venue.badge),
                          backgroundColor: RingBakColors.orange,
                          labelStyle: const TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(venue.dealTitle),
                  const SizedBox(height: 4),
                  Text(
                    '${venue.hours} · ${_countdown(venue.expiresAtMs)}',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  _StampDots(
                    count: _stamps[venue.id] ?? 0,
                    target: venue.stampTarget,
                  ),
                ],
              ),
            ),
          ),
        ),
      if (venues.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Bu kategoride mekan yok. Örnek Modu açın.'),
        ),
    ];
  }

  Widget _code(BuildContext context) {
    final slot = _nowMs ~/ 30000;
    final secondsLeft = 30 - ((_nowMs ~/ 1000) % 30);
    final payload = 'ringbak:$_studentId:$slot';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: RingBakGlassCard(
        borderRadius: 28,
        child: Column(
          children: [
            Text(
              'Öğrenci Kodum',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            SelectableText(_studentId),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: QrImageView(
                data: payload,
                size: 210,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: secondsLeft / 30,
              color: RingBakColors.orange,
              backgroundColor: RingBakColors.lightSurfaceSoft,
            ),
            const SizedBox(height: 8),
            Text(
              'Her 30 saniyede değişir; ekran görüntüsü işe yaramaz '
              '($secondsLeft sn)',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cards(BuildContext context, List<Venue> venues) {
    final totalStamps =
        _stamps.values.fold<int>(0, (sum, value) => sum + value);
    final ready =
        venues.where((v) => (_stamps[v.id] ?? 0) >= v.stampTarget).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        children: [
          Row(
            children: [
              _KpiTile(label: 'Ziyaret', value: '$totalStamps'),
              const SizedBox(width: 10),
              _KpiTile(label: 'Mekan', value: '${_stamps.length}'),
              const SizedBox(width: 10),
              _KpiTile(label: 'Hazır Ödül', value: '$ready'),
            ],
          ),
          const SizedBox(height: 14),
          for (final venue in venues)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RingBakGlassCard(
                borderRadius: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      venue.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    _StampDots(
                      count: _stamps[venue.id] ?? 0,
                      target: venue.stampTarget,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_stamps[venue.id] ?? 0}/${venue.stampTarget} · '
                      '${venue.stampReward}',
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _openVenue(BuildContext context, Venue venue) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
          child: RingBakGlassCard(
            borderRadius: 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        venue.name,
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
                Text('${venue.hours} · ${venue.dealTitle}'),
                const SizedBox(height: 12),
                for (final item in venue.menu)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(item.name)),
                        Text(
                          '${item.price.round()} ₺',
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.studentPrice.round()} ₺',
                          style: const TextStyle(
                            color: RingBakColors.orange,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                _StampDots(
                  count: _stamps[venue.id] ?? 0,
                  target: venue.stampTarget,
                ),
                const SizedBox(height: 6),
                Text(venue.stampReward),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => unawaited(
                          launchUrl(
                            Uri.parse(
                              'https://maps.apple.com/?daddr='
                              '${venue.lat},${venue.lng}&dirflg=w',
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        child: const Text('Apple Maps'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => unawaited(
                          launchUrl(
                            Uri.parse(
                              'https://www.google.com/maps/dir/?api=1'
                              '&destination=${venue.lat},${venue.lng}'
                              '&travelmode=walking',
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                        ),
                        child: const Text('Google Maps'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: RingBakColors.orange,
                  ),
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    setState(() => _subTab = 1);
                    widget.onShowCode();
                  },
                  child: const Text('Kodumu Göster'),
                ),
                TextButton(
                  onPressed: () {
                    unawaited(_addStamp(venue));
                    Navigator.pop(sheetContext);
                  },
                  child: const Text('Damga ekle (demo)'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VenueMap extends StatelessWidget {
  const _VenueMap({required this.venues, required this.onTap});

  final List<Venue> venues;
  final ValueChanged<Venue> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: RingBakColors.navy,
        borderRadius: BorderRadius.circular(30),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (venues.isEmpty) {
            return const Center(
              child: Text(
                'Mekan yok',
                style: TextStyle(color: Colors.white),
              ),
            );
          }
          final lats = venues.map((v) => v.lat).toList();
          final lngs = venues.map((v) => v.lng).toList();
          final minLat = lats.reduce(math.min);
          final maxLat = lats.reduce(math.max);
          final minLng = lngs.reduce(math.min);
          final maxLng = lngs.reduce(math.max);
          double norm(double value, double min, double max) {
            return max == min ? 0.5 : (value - min) / (max - min);
          }

          return Stack(
            children: [
              const Positioned(
                left: 16,
                top: 14,
                child: Text(
                  'ÇİFTLİKKÖY',
                  style: TextStyle(
                    color: Color(0x99FFFFFF),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    fontSize: 11,
                  ),
                ),
              ),
              for (final venue in venues)
                Positioned(
                  left: 24 +
                      norm(venue.lng, minLng, maxLng) *
                          (constraints.maxWidth - 90),
                  top: 34 +
                      (1 - norm(venue.lat, minLat, maxLat)) *
                          (constraints.maxHeight - 90),
                  child: GestureDetector(
                    onTap: () => onTap(venue),
                    child: Chip(
                      avatar: const Icon(
                        Icons.local_offer_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                      label: Text(
                        venue.badge.isEmpty ? venue.name : venue.badge,
                      ),
                      backgroundColor: RingBakColors.orange,
                      labelStyle: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StampDots extends StatelessWidget {
  const _StampDots({required this.count, required this.target});

  final int count;
  final int target;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < target; i++)
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < count ? RingBakColors.orange : Colors.transparent,
              border: Border.all(color: RingBakColors.orange),
            ),
            child: i < count
                ? const Icon(Icons.check, size: 13, color: Colors.white)
                : null,
          ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: RingBakGlassCard(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
