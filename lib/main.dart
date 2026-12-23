import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const Color kBg = Color(0xFF0A0A0C);
const Color kSurface = Color(0xFF15161A);
const Color kCard = Color(0xFF1B1C22);
const Color kRed = Color(0xFFE53935);
const Color kRedDark = Color(0xFF8E0000);
const Color kText = Color(0xFFF5F5F7);
const Color kMuted = Color(0xFF9E9EA7);

class ProgressStore {
  static final ValueNotifier<Set<String>> completed = ValueNotifier(<String>{});
  static void markCompleted(String title) {
    final s = Set<String>.from(completed.value)..add(title);
    completed.value = s;
  }
}

class FavoritesStore {
  static final ValueNotifier<Set<String>> favorites = ValueNotifier(<String>{});
  static void toggle(String title) {
    final s = Set<String>.from(favorites.value);
    if (!s.add(title)) s.remove(title);
    favorites.value = s;
  }
}

void main() => runApp(const BookApp());

class BookApp extends StatelessWidget {
  const BookApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اورژانس پیش‌بیمارستانی ۱۱۵',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(
          primary: kRed,
          secondary: kRed,
          surface: kSurface,
        ),
        fontFamily: 'Vazirmatn',
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          foregroundColor: kText,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: kCard,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const SplashPage(),
    );
  }
}

// ================== صفحه خوش‌آمد ==================
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.2,
            colors: [Color(0xFF2A0A0A), kBg, Colors.black],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kCard,
                    border: Border.all(color: kRed, width: 3),
                    boxShadow: [
                      BoxShadow(color: kRed.withOpacity(0.55), blurRadius: 40, spreadRadius: 4),
                    ],
                  ),
                  child: const Icon(Icons.emergency, color: kRed, size: 84),
                ),
                const SizedBox(height: 28),
                const Text(
                  'اورژانس پیش‌بیمارستانی',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: kText),
                ),
                const SizedBox(height: 6),
                const Text(
                  '۱۱۵  |  HOSSEIN CITY',
                  style: TextStyle(fontSize: 14, letterSpacing: 2, color: kRed, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                const Text(
                  'همراه هوشمند دانشجوی فوریت‌های پزشکی',
                  style: TextStyle(fontSize: 14, color: kMuted),
                ),
                const Spacer(),
                const Text(
                  'مسیر موفقیت،\nبا حسین سیتی روشن‌تر...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: kMuted, height: 1.8),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                      shadowColor: kRed.withOpacity(0.6),
                    ),
                    onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainShell()),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('شروع کنید', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_back),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================== پوسته اصلی با منوی پایین ==================
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  List<dynamic> sessions = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/book_data.json');
    final data = jsonDecode(raw);
    setState(() {
      sessions = data['sessions'] ?? [];
      loading = false;
    });
  }

  void _openSession(Map<String, dynamic> s, int initialTab) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SessionPage(session: s, initialTab: initialTab)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: kRed)));
    }
    final pages = [
      HomePage(
        sessions: sessions,
        onOpenSession: _openSession,
        onGoTab: (i) => setState(() => _tab = i),
      ),
      StatsPage(sessions: sessions),
      FavoritesPage(sessions: sessions, onOpenSession: _openSession),
      const SettingsPage(),
    ];
    return Scaffold(
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        backgroundColor: kSurface,
        indicatorColor: kRed.withOpacity(0.18),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: kRed), label: 'خانه'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: kRed), label: 'آمار'),
          NavigationDestination(icon: Icon(Icons.star_border), selectedIcon: Icon(Icons.star, color: kRed), label: 'علاقه‌مندی‌ها'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings, color: kRed), label: 'تنظیمات'),
        ],
      ),
    );
  }
}

// ================== صفحه اصلی ==================
class HomePage extends StatefulWidget {
  final List<dynamic> sessions;
  final void Function(Map<String, dynamic>, int) onOpenSession;
  final void Function(int) onGoTab;
  const HomePage({super.key, required this.sessions, required this.onOpenSession, required this.onGoTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PageController _pageCtrl = PageController();
  int _bannerIndex = 0;

  @override
  Widget build(BuildContext context) {
    final banners = [
      {
        'title': 'آماده باش برای آینده‌ی بهتر...',
        'sub': '۲۹ پروتکل اورژانس پیش‌بیمارستانی',
        'icon': Icons.medical_services_outlined,
        'colors': [const Color(0xFF3A0B0B), kRedDark],
      },
      {
        'title': 'تمرین تصمیم‌گیری بالینی',
        'sub': 'سناریوهای واقعی با دو گزینه',
        'icon': Icons.alt_route,
        'colors': [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
      },
      {
        'title': 'آزمون و سنجش دانش',
        'sub': 'سؤالات چهارگزینه‌ای هر مبحث',
        'icon': Icons.quiz_outlined,
        'colors': [const Color(0xFF0B2A2A), const Color(0xFF123D3D)],
      },
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(
            children: [
              const Icon(Icons.menu, color: kText, size: 28),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('سلام 👋', style: TextStyle(color: kMuted, fontSize: 13)),
                    Text('حسین سیتی', style: TextStyle(color: kText, fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              Stack(
                children: [
                  const Icon(Icons.notifications_none, color: kText, size: 28),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: PageView.builder(
              controller: _pageCtrl,
              itemCount: banners.length,
              onPageChanged: (i) => setState(() => _bannerIndex = i),
              itemBuilder: (_, i) {
                final b = banners[i];
                return Container(
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: (b['colors'] as List<Color>),
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    border: Border.all(color: kRed.withOpacity(0.35)),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        left: -10,
                        bottom: -10,
                        child: Icon((b['icon'] as IconData), size: 140, color: Colors.white.withOpacity(0.08)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon((b['icon'] as IconData), color: kRed, size: 34),
                            const SizedBox(height: 12),
                            Text(
                              b['title'].toString(),
                              style: const TextStyle(color: kText, fontSize: 18, fontWeight: FontWeight.bold, height: 1.5),
                            ),
                            const SizedBox(height: 6),
                            Text(b['sub'].toString(), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              banners.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _bannerIndex == i ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _bannerIndex == i ? kRed : Colors.white24,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.15,
            children: [
              _menuCard(
                icon: Icons.menu_book_outlined,
                title: 'درس‌ها و منابع',
                sub: 'پروتکل‌های کتاب',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SessionsListPage(sessions: widget.sessions, onOpenSession: widget.onOpenSession)),
                ),
              ),
              _menuCard(
                icon: Icons.play_circle_outline,
                title: 'آزمون‌ها و تست‌ها',
                sub: 'سؤالات چهارگزینه‌ای',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => QuizCenterPage(sessions: widget.sessions, onOpenSession: widget.onOpenSession)),
                ),
              ),
              _menuCard(
                icon: Icons.alt_route,
                title: 'تمرین تصمیم‌گیری',
                sub: 'سناریوهای بالینی',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PracticeCenterPage(sessions: widget.sessions, onOpenSession: widget.onOpenSession)),
                ),
              ),
              _menuCard(
                icon: Icons.calculate_outlined,
                title: 'جداول و منابع',
                sub: 'دوز، آنتی‌دوت‌ها',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SessionsListPage(
                      sessions: widget.sessions.where((s) => (s['title'] ?? '').toString().contains('جدول')).toList(),
                      onOpenSession: widget.onOpenSession,
                      title: 'جداول و منابع',
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ValueListenableBuilder<Set<String>>(
            valueListenable: ProgressStore.completed,
            builder: (context, done, _) {
              final total = widget.sessions.length;
              final pct = total == 0 ? 0 : ((done.length / total) * 100).round();
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kRed.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events, color: Colors.amber, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('پیشرفت شما', style: TextStyle(color: kText, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: pct / 100,
                              minHeight: 8,
                              backgroundColor: Colors.white12,
                              color: kRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('$pct٪', style: const TextStyle(color: kText, fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _menuCard({required IconData icon, required String title, required String sub, required VoidCallback onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kRed.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: kRed, size: 26),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(color: kMuted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ================== لیست درس‌ها ==================
class SessionsListPage extends StatefulWidget {
  final List<dynamic> sessions;
  final void Function(Map<String, dynamic>, int) onOpenSession;
  final String title;
  const SessionsListPage({super.key, required this.sessions, required this.onOpenSession, this.title = 'درس‌ها و منابع'});

  @override
  State<SessionsListPage> createState() => _SessionsListPageState();
}

class _SessionsListPageState extends State<SessionsListPage> {
  String query = '';
  String filter = 'همه';

  String _categoryOf(Map s) {
    final t = (s['title'] ?? '').toString();
    if (t.contains('پروتکل')) return 'پروتکل‌ها';
    if (t.contains('جدول')) return 'جداول';
    if (t.contains('مقدمه') || t.contains('سیستم')) return 'مقدمه';
    return 'سایر';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.sessions.where((s) {
      final m = s as Map;
      final t = (m['title'] ?? '').toString();
      final sm = (m['summary'] ?? '').toString();
      final okQuery = query.isEmpty || t.contains(query) || sm.contains(query);
      final okFilter = filter == 'همه' || _categoryOf(m) == filter;
      return okQuery && okFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => query = v.trim()),
              style: const TextStyle(color: kText),
              decoration: InputDecoration(
                hintText: 'جستجوی مبحث...',
                hintStyle: const TextStyle(color: kMuted),
                prefixIcon: const Icon(Icons.search, color: kMuted),
                filled: true,
                fillColor: kSurface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ['همه', 'پروتکل‌ها', 'مقدمه', 'جداول', 'سایر'].map((c) {
                final selected = filter == c;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: selected,
                    onSelected: (_) => setState(() => filter = c),
                    selectedColor: kRed,
                    backgroundColor: kCard,
                    labelStyle: TextStyle(color: selected ? Colors.white : kMuted, fontWeight: FontWeight.bold),
                    side: BorderSide(color: selected ? kRed : Colors.white12),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final s = filtered[i] as Map;
                final q = (s['questions'] as List?)?.length ?? 0;
                final d = (s['decision_practice'] as List?)?.length ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => widget.onOpenSession(Map<String, dynamic>.from(s), 0),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              width: 74,
                              height: 74,
                              child: _thumb(s),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text((s['title'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 14, height: 1.5)),
                                const SizedBox(height: 4),
                                Text('$d تمرین • $q سؤال', style: const TextStyle(color: kMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, color: kMuted, size: 15),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(Map s) {
    final bg = (s['bg_image'] ?? '').toString();
    if (bg.isNotEmpty) {
      return Image.asset(bg, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallbackThumb());
    }
    return _fallbackThumb();
  }

  Widget _fallbackThumb() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kRedDark, kBg], begin: Alignment.topRight, end: Alignment.bottomLeft),
      ),
      child: const Icon(Icons.medical_services_outlined, color: kRed, size: 34),
    );
  }
}

// ================== مرکز آزمون‌ها ==================
class QuizCenterPage extends StatelessWidget {
  final List<dynamic> sessions;
  final void Function(Map<String, dynamic>, int) onOpenSession;
  const QuizCenterPage({super.key, required this.sessions, required this.onOpenSession});

  @override
  Widget build(BuildContext context) {
    final withQuiz = sessions.where((s) => ((s['questions'] as List?)?.isNotEmpty ?? false)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('آزمون‌ها و تست‌ها')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [Color(0xFF2A0A0A), kRedDark]),
              border: Border.all(color: kRed.withOpacity(0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.fact_check_outlined, color: kRed, size: 42),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('آزمون‌های جامع', style: TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('سنجش دانش بر اساس پروتکل‌های کتاب', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (withQuiz.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('هنوز آزمونی ساخته نشده است', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
            )
          else
            ...withQuiz.map((s) {
              final m = s as Map;
              final qCount = (m['questions'] as List?)?.length ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: kRed.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.quiz_outlined, color: kRed),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((m['title'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 13.5)),
                            const SizedBox(height: 4),
                            Text('$qCount سؤال چهارگزینه‌ای', style: const TextStyle(color: kMuted, fontSize: 11)),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kRed,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(12),
                        ),
                        onPressed: () => onOpenSession(Map<String, dynamic>.from(m), 3),
                        child: const Icon(Icons.play_arrow),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ================== مرکز تمرین تصمیم‌گیری ==================
class PracticeCenterPage extends StatelessWidget {
  final List<dynamic> sessions;
  final void Function(Map<String, dynamic>, int) onOpenSession;
  const PracticeCenterPage({super.key, required this.sessions, required this.onOpenSession});

  @override
  Widget build(BuildContext context) {
    final withPractice = sessions.where((s) => ((s['decision_practice'] as List?)?.isNotEmpty ?? false)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('تمرین تصمیم‌گیری')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [Color(0xFF10162A), Color(0xFF1B2440)]),
              border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
            ),
            child: const Row(
              children: [
                Icon(Icons.alt_route, color: Colors.lightBlueAccent, size: 42),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('سناریوهای بالینی', style: TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('تصمیم‌گیری گام‌به‌گام با دو گزینه', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (withPractice.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('هنوز تمرینی ساخته نشده است', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
            )
          else
            ...withPractice.map((s) {
              final m = s as Map;
              final dCount = (m['decision_practice'] as List?)?.length ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.alt_route, color: Colors.lightBlueAccent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((m['title'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 13.5)),
                            const SizedBox(height: 4),
                            Text('$dCount مرحله تصمیم‌گیری', style: const TextStyle(color: kMuted, fontSize: 11)),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kRed,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(12),
                        ),
                        onPressed: () => onOpenSession(Map<String, dynamic>.from(m), 2),
                        child: const Icon(Icons.play_arrow),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ================== آمار ==================
class StatsPage extends StatelessWidget {
  final List<dynamic> sessions;
  const StatsPage({super.key, required this.sessions});

  @override
  Widget build(BuildContext context) {
    int qTotal = 0, dTotal = 0;
    for (final s in sessions) {
      qTotal += ((s['questions'] as List?)?.length ?? 0);
      dTotal += ((s['decision_practice'] as List?)?.length ?? 0);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('آمار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _statCard(Icons.menu_book, 'تعداد مباحث', '${sessions.length}'),
          _statCard(Icons.quiz_outlined, 'تعداد سؤالات', '$qTotal'),
          _statCard(Icons.alt_route, 'مراحل تمرین تصمیم', '$dTotal'),
          ValueListenableBuilder<Set<String>>(
            valueListenable: ProgressStore.completed,
            builder: (_, done, __) => _statCard(Icons.emoji_events, 'مباحث تکمیل‌شده', '${done.length}'),
          ),
        ],
      ),
    );
  }

  Widget _statCard(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: kRed.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: kRed),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(color: kText, fontWeight: FontWeight.bold))),
          Text(value, style: const TextStyle(color: kRed, fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }
}

// ================== علاقه‌مندی‌ها ==================
class FavoritesPage extends StatelessWidget {
  final List<dynamic> sessions;
  final void Function(Map<String, dynamic>, int) onOpenSession;
  const FavoritesPage({super.key, required this.sessions, required this.onOpenSession});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('علاقه‌مندی‌ها')),
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: FavoritesStore.favorites,
        builder: (_, favs, __) {
          final items = sessions.where((s) => favs.contains((s['title'] ?? '').toString())).toList();
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('هنوز مبحثی را نشان‌دار نکرده‌اید.\nاز داخل هر جلسه روی ستاره بزنید.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (_, i) {
              final s = items[i] as Map;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  tileColor: kCard,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  leading: const Icon(Icons.star, color: kRed),
                  title: Text((s['title'] ?? '').toString(), style: const TextStyle(color: kText, fontSize: 14)),
                  trailing: const Icon(Icons.arrow_forward_ios, color: kMuted, size: 15),
                  onTap: () => onOpenSession(Map<String, dynamic>.from(s), 0),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ================== تنظیمات ==================
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('درباره اپلیکیشن', style: TextStyle(color: kText, fontWeight: FontWeight.bold, fontSize: 16)),
                SizedBox(height: 8),
                Text(
                  'این اپلیکیشن بر اساس کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی (ویرایش دوم)» ساخته شده و شامل پروتکل‌ها، فلوچارت کلی، تمرین تصمیم‌گیری و سؤالات چهارگزینه‌ای است.',
                  style: TextStyle(color: kMuted, height: 1.8),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kRed.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kRed.withOpacity(0.4)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: kRed),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'این اپلیکیشن صرفاً جنبه آموزشی دارد و جایگزین تصمیم‌گیری بالینی، پروتکل رسمی یا مشاوره پزشک نیست.',
                    style: TextStyle(color: kText, height: 1.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================== صفحه جلسه با ۴ تب ==================
class SessionPage extends StatefulWidget {
  final Map<String, dynamic> session;
  final int initialTab;
  const SessionPage({super.key, required this.session, this.initialTab = 0});
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this, initialIndex: widget.initialTab.clamp(0, 3));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.session['title'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        actions: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: FavoritesStore.favorites,
            builder: (_, favs, __) {
              final isFav = favs.contains(title);
              return IconButton(
                icon: Icon(isFav ? Icons.star : Icons.star_border, color: isFav ? Colors.amber : kText),
                onPressed: () => FavoritesStore.toggle(title),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          indicatorColor: kRed,
          labelColor: kRed,
          unselectedLabelColor: kMuted,
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_outlined), text: 'متن'),
            Tab(icon: Icon(Icons.account_tree_outlined), text: 'فلوچارت'),
            Tab(icon: Icon(Icons.alt_route), text: 'تمرین'),
            Tab(icon: Icon(Icons.quiz_outlined), text: 'سؤالات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildRichText(),
          _buildFlowchart(),
          DecisionPractice(
            steps: (widget.session['decision_practice'] as List?) ?? [],
            onCompleted: () => ProgressStore.markCompleted(title),
          ),
          QuizView(
            questions: (widget.session['questions'] as List?) ?? [],
            onCompleted: () => ProgressStore.markCompleted(title),
          ),
        ],
      ),
    );
  }

  Widget _buildRichText() {
    final blocks = widget.session['blocks'] as List?;
    if (blocks != null && blocks.isNotEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: blocks.length,
        itemBuilder: (_, i) => _buildBlock(blocks[i]),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
        child: Text(
          (widget.session['text'] ?? '—').toString(),
          style: const TextStyle(color: kText, fontSize: 15, height: 2.0),
        ),
      ),
    );
  }

  Widget _buildBlock(dynamic rawBlock) {
    if (rawBlock is! Map) return const SizedBox.shrink();
    final type = (rawBlock['type'] ?? 'text').toString();
    final title = (rawBlock['title'] ?? '').toString();
    switch (type) {
      case 'table':
        return _buildTableBlock(rawBlock, title);
      case 'steps':
        return _buildStepsBlock(rawBlock, title);
      case 'alert':
        return _buildAlertBlock(rawBlock, title);
      case 'image':
        return _buildImageBlock(rawBlock);
      default:
        return _buildTextBlock(rawBlock, title);
    }
  }

  Widget _sectionCard({required Widget child, String? title, IconData? icon, Color? accent}) {
    final ac = accent ?? kRed;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null && title.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: ac.withOpacity(0.15),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Icon(icon ?? Icons.article_outlined, color: ac, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: kText, fontSize: 15)),
                  ),
                ],
              ),
            ),
          Padding(padding: const EdgeInsets.all(14), child: child),
        ],
      ),
    );
  }

  Widget _buildTextBlock(Map block, String title) {
    return _sectionCard(
      title: title.isEmpty ? null : title,
      icon: Icons.notes,
      child: Text(
        (block['content'] ?? '').toString(),
        style: const TextStyle(color: kText, fontSize: 15, height: 1.95),
      ),
    );
  }

  Widget _buildStepsBlock(Map block, String title) {
    final items = (block['items'] as List?) ?? [];
    return _sectionCard(
      title: title.isEmpty ? 'گام‌ها' : title,
      icon: Icons.format_list_numbered,
      accent: Colors.orangeAccent,
      child: Column(
        children: List.generate(items.length, (i) {
          final isLast = i == items.length - 1;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [kRed, kRedDark]),
                    ),
                    alignment: Alignment.center,
                    child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  if (!isLast) Container(width: 2, height: 34, color: kRed.withOpacity(0.3)),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3, bottom: 14),
                  child: Text(items[i].toString(), style: const TextStyle(color: kText, fontSize: 14.5, height: 1.7)),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildTableBlock(Map block, String title) {
    final headers = (block['headers'] as List?) ?? [];
    final rows = (block['rows'] as List?) ?? [];
    if (headers.isEmpty && rows.isEmpty) return const SizedBox.shrink();
    return _sectionCard(
      title: title.isEmpty ? 'جدول' : title,
      icon: Icons.table_chart,
      accent: Colors.lightBlueAccent,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder.all(color: Colors.white12, width: 1, borderRadius: BorderRadius.circular(10)),
          children: [
            if (headers.isNotEmpty)
              TableRow(
                decoration: const BoxDecoration(color: kRedDark),
                children: headers.map((h) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Text(h.toString(), textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  );
                }).toList(),
              ),
            ...List.generate(rows.length, (r) {
              final row = (rows[r] as List?) ?? [];
              return TableRow(
                decoration: BoxDecoration(color: r % 2 == 0 ? kSurface : kCard),
                children: row.map((cell) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Text(cell.toString(), textAlign: TextAlign.center,
                        style: const TextStyle(color: kText, fontSize: 13.5, height: 1.5)),
                  );
                }).toList(),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertBlock(Map block, String title) {
    final level = (block['level'] ?? 'info').toString();
    Color base = Colors.lightBlueAccent;
    IconData icon = Icons.info_outline;
    if (level == 'warning') {
      base = Colors.orangeAccent;
      icon = Icons.warning_amber_rounded;
    } else if (level == 'danger') {
      base = kRed;
      icon = Icons.dangerous_outlined;
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: base.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: base.withOpacity(0.5), width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: base, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title.isNotEmpty) Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: base, fontSize: 15)),
                const SizedBox(height: 4),
                Text((block['content'] ?? '').toString(), style: const TextStyle(color: kText, fontSize: 14.5, height: 1.8)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageBlock(Map block) {
    final path = (block['path'] ?? '').toString();
    final caption = (block['caption'] ?? '').toString();
    if (path.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Image.asset(
            path,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(20),
              child: Text('تصویر در دسترس نیست', style: TextStyle(color: kMuted)),
            ),
          ),
          if (caption.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: kSurface,
              child: Text(caption, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: kMuted)),
            ),
        ],
      ),
    );
  }

  Widget _buildFlowchart() {
    final nodes = (widget.session['flowchart']?['nodes'] as List?) ?? [];
    if (nodes.isEmpty) {
      return const Center(child: Text('فلوچارتی ثبت نشده است', style: TextStyle(color: kMuted)));
    }
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        for (int i = 0; i < nodes.length; i++) _flowNode(nodes[i], i),
      ],
    );
  }

  Widget _flowNode(dynamic raw, int index) {
    if (raw is! Map) return const SizedBox.shrink();
    final level = (raw['level'] is int) ? raw['level'] as int : (index == 0 ? 0 : 1);
    final isRoot = index == 0 || level == 0;
    final detail = (raw['detail'] ?? '').toString();
    return Padding(
      padding: EdgeInsets.only(top: isRoot ? 4 : 8, right: isRoot ? 0 : (level * 20.0)),
      child: Column(
        children: [
          if (!isRoot)
            Row(
              children: [
                Container(margin: const EdgeInsets.only(left: 10), width: 2, height: 18, color: kRed.withOpacity(0.4)),
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle)),
                Expanded(child: Container(height: 2, color: kRed.withOpacity(0.25))),
              ],
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: isRoot ? const LinearGradient(colors: [kRed, kRedDark]) : null,
              color: isRoot ? null : kCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isRoot ? Colors.transparent : Colors.white12, width: 1.5),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRoot ? Colors.white.withOpacity(0.2) : kRed.withOpacity(0.15),
                  ),
                  child: Icon(
                    isRoot ? Icons.flag_rounded : Icons.subdirectory_arrow_left,
                    color: isRoot ? Colors.white : kRed,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (raw['label'] ?? '').toString(),
                        style: TextStyle(
                          color: isRoot ? Colors.white : kText,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                      if (detail.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(detail, style: TextStyle(color: isRoot ? Colors.white70 : kMuted, fontSize: 12)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================== تمرین تصمیم‌گیری ==================
class DecisionPractice extends StatefulWidget {
  final List<dynamic> steps;
  final VoidCallback? onCompleted;
  const DecisionPractice({super.key, required this.steps, this.onCompleted});
  @override
  State<DecisionPractice> createState() => _DecisionPracticeState();
}

class _DecisionPracticeState extends State<DecisionPractice> {
  int _index = 0;
  int? _picked;
  final Map<int, bool> _results = {};

  List<Map<String, dynamic>> _normOptions(dynamic raw) {
    final list = (raw as List?) ?? [];
    return list.map((e) {
      if (e is Map) {
        return {
          'text': (e['text'] ?? e['label'] ?? e['option'] ?? '').toString(),
          'correct': e['correct'] == true,
          'feedback': (e['feedback'] ?? '').toString(),
        };
      }
      return {'text': e.toString(), 'correct': false, 'feedback': ''};
    }).toList();
  }

  void _restart() {
    setState(() {
      _index = 0;
      _picked = null;
      _results.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('برای این مبحث تمرینی ساخته نشده است', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
        ),
      );
    }
    final step = widget.steps[_index] as Map;
    final options = _normOptions(step['options']);
    final answered = _picked != null;
    final finished = answered && _index == widget.steps.length - 1;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: _results.length / widget.steps.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.white12,
            color: kRed,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(widget.steps.length, (i) {
              Color c;
              if (_results.containsKey(i)) {
                c = _results[i]! ? Colors.green : Colors.red;
              } else if (i == _index) {
                c = kRed;
              } else {
                c = Colors.white24;
              }
              return GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                  _picked = _results.containsKey(i) ? -1 : null;
                }),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: c,
                  child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.alt_route, color: kRed),
                const SizedBox(width: 10),
                Expanded(
                  child: Text((step['prompt'] ?? '').toString(),
                      style: const TextStyle(color: kText, fontSize: 16.5, fontWeight: FontWeight.bold, height: 1.7)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(options.length, (i) {
            final opt = options[i];
            Color bg = kCard;
            Color border = Colors.white12;
            if (answered) {
              if (opt['correct'] == true) {
                bg = Colors.green.withOpacity(0.15);
                border = Colors.green;
              } else if (i == _picked) {
                bg = Colors.red.withOpacity(0.15);
                border = kRed;
              }
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: answered
                    ? null
                    : () {
                        setState(() {
                          _picked = i;
                          _results[_index] = opt['correct'] == true;
                        });
                        if (_results.length == widget.steps.length) {
                          widget.onCompleted?.call();
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: answered
                            ? (opt['correct'] == true ? Colors.green : (i == _picked ? kRed : Colors.white24))
                            : kRed.withOpacity(0.2),
                        child: Text(['الف', 'ب', 'ج', 'د'][i % 4],
                            style: const TextStyle(fontSize: 11, color: Colors.white)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(opt['text'].toString(), style: const TextStyle(color: kText, fontSize: 14.5, height: 1.6))),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (answered) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: (_results[_index] ?? false) ? Colors.green.withOpacity(0.1) : kRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: (_results[_index] ?? false) ? Colors.green : kRed, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon((_results[_index] ?? false) ? Icons.check_circle : Icons.cancel,
                          color: (_results[_index] ?? false) ? Colors.green : kRed),
                      const SizedBox(width: 8),
                      Text(
                        (_results[_index] ?? false) ? 'انتخاب صحیح است' : 'انتخاب نادرست است',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: (_results[_index] ?? false) ? Colors.green : kRed,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (options[_picked ?? 0]['feedback'] as String?)?.isNotEmpty == true
                        ? options[_picked!]['feedback'].toString()
                        : ((_results[_index] ?? false) ? 'پاسخ درست است.' : 'گزینه درست مشخص شده است.'),
                    style: const TextStyle(color: kText, height: 1.7),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                if (_index < widget.steps.length - 1) {
                  setState(() {
                    _index++;
                    _picked = _results.containsKey(_index) ? -1 : null;
                  });
                } else {
                  _restart();
                }
              },
              icon: Icon(finished ? Icons.refresh : Icons.arrow_back),
              label: Text(finished ? 'شروع دوباره' : 'مرحله بعد'),
            ),
          ],
        ],
      ),
    );
  }
}

// ================== سؤالات چهارگزینه‌ای ==================
class QuizView extends StatefulWidget {
  final List<dynamic> questions;
  final VoidCallback? onCompleted;
  const QuizView({super.key, required this.questions, this.onCompleted});
  @override
  State<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<QuizView> {
  int _index = 0;
  int? _selected;
  final Map<int, bool> _results = {};

  void _restart() {
    setState(() {
      _index = 0;
      _selected = null;
      _results.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('برای این مبحث سؤالی ساخته نشده است', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
        ),
      );
    }
    final q = widget.questions[_index] as Map;
    final correct = q['correct'] as int? ?? 0;
    final options = (q['options'] as List?) ?? [];
    final answered = _selected != null && _selected! >= 0;
    final isCorrect = _results[_index] ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(
            value: _results.length / widget.questions.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.white12,
            color: kRed,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(widget.questions.length, (i) {
              Color c;
              if (_results.containsKey(i)) {
                c = _results[i]! ? Colors.green : Colors.red;
              } else if (i == _index) {
                c = kRed;
              } else {
                c = Colors.white24;
              }
              return GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                  _selected = _results.containsKey(i) ? -1 : null;
                }),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: c,
                  child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 13)),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(18)),
            child: Text((q['question'] ?? '').toString(),
                style: const TextStyle(color: kText, fontSize: 16.5, fontWeight: FontWeight.bold, height: 1.7)),
          ),
          const SizedBox(height: 10),
          ...List.generate(options.length, (i) {
            Color bg = kCard;
            Color border = Colors.white12;
            if (answered) {
              if (i == correct) {
                bg = Colors.green.withOpacity(0.15);
                border = Colors.green;
              } else if (i == _selected) {
                bg = Colors.red.withOpacity(0.15);
                border = kRed;
              }
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: answered
                    ? null
                    : () {
                        setState(() {
                          _selected = i;
                          _results[_index] = (i == correct);
                        });
                        if (_results.length == widget.questions.length) {
                          widget.onCompleted?.call();
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: answered
                            ? (i == correct ? Colors.green : (i == _selected ? kRed : Colors.white24))
                            : kRed.withOpacity(0.2),
                        child: Text(['الف', 'ب', 'ج', 'د'][i % 4],
                            style: const TextStyle(fontSize: 11, color: Colors.white)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(options[i].toString(), style: const TextStyle(color: kText, fontSize: 14.5, height: 1.6))),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (answered) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isCorrect ? Colors.green.withOpacity(0.1) : kRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isCorrect ? Colors.green : kRed, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(isCorrect ? Icons.check_circle : Icons.cancel, color: isCorrect ? Colors.green : kRed),
                      const SizedBox(width: 8),
                      Text(
                        isCorrect ? 'پاسخ صحیح است' : 'پاسخ نادرست است',
                        style: TextStyle(fontWeight: FontWeight.bold, color: isCorrect ? Colors.green : kRed),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text((q['explanation'] ?? '').toString(), style: const TextStyle(color: kText, height: 1.7)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: kRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                if (_index < widget.questions.length - 1) {
                  setState(() {
                    _index++;
                    _selected = _results.containsKey(_index) ? -1 : null;
                  });
                } else {
                  _restart();
                }
              },
              icon: Icon(_index < widget.questions.length - 1 ? Icons.arrow_back : Icons.refresh),
              label: Text(_index < widget.questions.length - 1 ? 'سؤال بعدی' : 'شروع دوباره'),
            ),
          ],
        ],
      ),
    );
  }
}
