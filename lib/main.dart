import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const BookApp());

class BookApp extends StatelessWidget {
  const BookApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اورژانس پیش‌بیمارستانی',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.light,
        ),
        fontFamily: 'Vazirmatn',
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const SessionsPage(),
    );
  }
}

class SessionsPage extends StatefulWidget {
  const SessionsPage({super.key});
  @override
  State<SessionsPage> createState() => _SessionsPageState();
}

class _SessionsPageState extends State<SessionsPage> {
  List<dynamic> sessions = [];
  bool loading = true;
  String query = '';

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

  @override
  Widget build(BuildContext context) {
    final filtered = sessions.where((s) {
      if (query.isEmpty) return true;
      final t = (s['title'] ?? '').toString();
      final sm = (s['summary'] ?? '').toString();
      return t.contains(query) || sm.contains(query);
    }).toList();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFFE3F2FD)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.25, 0.55],
          ),
        ),
        child: SafeArea(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.medical_services_outlined, color: Colors.white, size: 28),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'درمان‌های گام‌به‌گام\nاورژانس پیش‌بیمارستانی ۱۱۵',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            onChanged: (v) => setState(() => query = v.trim()),
                            decoration: InputDecoration(
                              hintText: 'جستجوی پروتکل یا مبحث...',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.94),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final s = filtered[i];
                          final qCount = (s['questions'] as List?)?.length ?? 0;
                          final blocksCount = (s['blocks'] as List?)?.length ?? 0;
                          return TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1),
                            duration: Duration(milliseconds: 300 + (i % 8) * 60),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) => Opacity(
                              opacity: value,
                              child: Transform.translate(
                                offset: Offset(0, 20 * (1 - value)),
                                child: child,
                              ),
                            ),
                            child: Card(
                              elevation: 4,
                              shadowColor: Colors.blue.withOpacity(0.25),
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SessionPage(session: s),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${i + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s['title'] ?? '',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            if ((s['summary'] ?? '').toString().isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                s['summary'].toString(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.grey.shade700,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 4),
                                            Text(
                                              '$blocksCount بخش • $qCount سؤال',
                                              style: TextStyle(
                                                color: Colors.blue.shade700,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.arrow_forward_ios, size: 16),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class SessionPage extends StatefulWidget {
  final Map<String, dynamic> session;
  const SessionPage({super.key, required this.session});
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  int _visibleNodes = 0;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    _animateFlow();
  }

  Future<void> _animateFlow() async {
    final nodes = (widget.session['flowchart']?['nodes'] as List?) ?? [];
    for (int i = 0; i < nodes.length; i++) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (mounted) setState(() => _visibleNodes = i + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgPath = (widget.session['bg_image'] ?? '').toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.session['title'] ?? '',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tab,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: const [
            Tab(icon: Icon(Icons.table_chart_outlined), text: 'متن و جدول'),
            Tab(icon: Icon(Icons.account_tree_outlined), text: 'نمودار درختی'),
            Tab(icon: Icon(Icons.quiz_outlined), text: 'سؤالات'),
          ],
        ),
      ),
      body: Stack(
        children: [
          // پس‌زمینه گرادیانی
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFF2F7FF), Color(0xFFE3F2FD), Color(0xFFFFFFFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // تصویر پس‌زمینه کم‌رنگ از کتاب (اگر بود)
          if (bgPath.isNotEmpty)
            Positioned.fill(
              child: Opacity(
                opacity: 0.07,
                child: Image.asset(
                  bgPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          TabBarView(
            controller: _tab,
            children: [
              _buildRichText(),
              _buildTreeFlowchart(),
              QuizView(questions: widget.session['questions'] ?? []),
            ],
          ),
        ],
      ),
    );
  }

  // ================= رندر بلوک‌های ساختاریافته =================
  Widget _buildRichText() {
    final blocks = widget.session['blocks'] as List?;
    if (blocks != null && blocks.isNotEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: blocks.length,
        itemBuilder: (_, i) => _buildBlock(blocks[i]),
      );
    }
    // پشتیبان: متن ساده
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(
            widget.session['text'] ?? '—',
            style: const TextStyle(fontSize: 15, height: 2.0),
          ),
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

  Widget _buildSectionCard({required Widget child, String? title, IconData? icon, Color? accent}) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null && title.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: (accent ?? Colors.blue).withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  Icon(icon ?? Icons.article_outlined, color: accent ?? Colors.blue.shade800, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: accent ?? Colors.blue.shade900,
                        fontSize: 15,
                      ),
                    ),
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
    return _buildSectionCard(
      title: title.isEmpty ? null : title,
      icon: Icons.notes,
      accent: Colors.blue.shade700,
      child: Text(
        (block['content'] ?? '').toString(),
        style: const TextStyle(fontSize: 15, height: 1.95),
      ),
    );
  }

  Widget _buildStepsBlock(Map block, String title) {
    final items = (block['items'] as List?) ?? [];
    return _buildSectionCard(
      title: title.isEmpty ? 'مراحل اجرایی' : title,
      icon: Icons.format_list_numbered,
      accent: Colors.teal.shade700,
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
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Colors.teal.shade600, Colors.teal.shade300],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (!isLast)
                    Container(width: 2, height: 34, color: Colors.teal.shade200),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 3, bottom: 14),
                  child: Text(
                    items[i].toString(),
                    style: const TextStyle(fontSize: 14.5, height: 1.7),
                  ),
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

    return _buildSectionCard(
      title: title.isEmpty ? 'جدول' : title,
      icon: Icons.table_chart,
      accent: Colors.indigo.shade700,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder.all(color: Colors.blue.shade100, width: 1, borderRadius: BorderRadius.circular(10)),
          children: [
            if (headers.isNotEmpty)
              TableRow(
                decoration: BoxDecoration(color: Colors.indigo.shade600),
                children: headers.map((h) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Text(
                      h.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  );
                }).toList(),
              ),
            ...List.generate(rows.length, (r) {
              final row = rows[r] as List? ?? [];
              return TableRow(
                decoration: BoxDecoration(
                  color: r % 2 == 0 ? Colors.white : Colors.blue.shade50.withOpacity(0.5),
                ),
                children: row.map((cell) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Text(
                      cell.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                    ),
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
    Color base = Colors.blue;
    IconData icon = Icons.info_outline;
    if (level == 'warning') {
      base = Colors.orange.shade800;
      icon = Icons.warning_amber_rounded;
    } else if (level == 'danger') {
      base = Colors.red.shade700;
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
                if (title.isNotEmpty)
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.bold, color: base, fontSize: 15),
                  ),
                const SizedBox(height: 4),
                Text(
                  (block['content'] ?? '').toString(),
                  style: const TextStyle(fontSize: 14.5, height: 1.8),
                ),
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
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Image.asset(
            path,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Padding(
              padding: EdgeInsets.all(20),
              child: Text('تصویر در دسترس نیست', style: TextStyle(color: Colors.grey)),
            ),
          ),
          if (caption.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              color: Colors.blue.shade50,
              child: Text(
                caption,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.blue.shade900),
              ),
            ),
        ],
      ),
    );
  }

  // ================= نمودار درختی انیمیشنی =================
  Widget _buildTreeFlowchart() {
    final nodes = (widget.session['flowchart']?['nodes'] as List?) ?? [];
    if (nodes.isEmpty) {
      return const Center(child: Text('نمودار درختی ثبت نشده است'));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(nodes.length, (i) {
          final n = nodes[i] as Map;
          final level = (n['level'] ?? 0) as int;
          final isRoot = level == 0 || i == 0;
          final visible = i < _visibleNodes;
          final detail = (n['detail'] ?? '').toString();

          return AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 450),
            child: AnimatedSlide(
              offset: visible ? Offset.zero : const Offset(0.12, 0),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutBack,
              child: Padding(
                padding: EdgeInsets.only(
                  top: isRoot ? 4 : 8,
                  right: isRoot ? 0 : (level * 22.0),
                ),
                child: Column(
                  children: [
                    if (!isRoot)
                      Row(
                        children: [
                          Container(
                            margin: const EdgeInsets.only(left: 10),
                            width: 2,
                            height: 20,
                            color: Colors.blue.shade300,
                          ),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.blue.shade400,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: Colors.blue.shade200,
                            ),
                          ),
                        ],
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: isRoot
                            ? const LinearGradient(colors: [Color(0xFF0D47A1), Color(0xFF1E88E5)])
                            : null,
                        color: isRoot ? null : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isRoot ? Colors.transparent : Colors.blue.shade200,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isRoot ? Colors.white.withOpacity(0.2) : Colors.blue.shade50,
                            ),
                            child: Icon(
                              isRoot ? Icons.flag_rounded : Icons.subdirectory_arrow_left,
                              color: isRoot ? Colors.white : Colors.blue.shade800,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (n['label'] ?? '').toString(),
                                  style: TextStyle(
                                    color: isRoot ? Colors.white : const Color(0xFF0D47A1),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                                if (detail.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    detail,
                                    style: TextStyle(
                                      color: isRoot ? Colors.white70 : Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ================= بخش سؤالات چهارگزینه‌ای =================
class QuizView extends StatefulWidget {
  final List<dynamic> questions;
  const QuizView({super.key, required this.questions});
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
          child: Text(
            'برای این مبحث سؤالی ساخته نشده است.\n(در اجرای بعدی پردازش کتاب ساخته می‌شود)',
            textAlign: TextAlign.center,
          ),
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
            backgroundColor: Colors.blue.shade100,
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
                c = Colors.blue.shade700;
              } else {
                c = Colors.grey.shade400;
              }
              return GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                  _selected = _results.containsKey(i) ? -1 : null;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    boxShadow: i == _index
                        ? [BoxShadow(color: c.withOpacity(0.45), blurRadius: 8, spreadRadius: 2)]
                        : [],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                (q['question'] ?? '').toString(),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.7),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(options.length, (i) {
            Color bg = Colors.white;
            Color border = Colors.blue.shade100;
            if (answered) {
              if (i == correct) {
                bg = Colors.green.shade50;
                border = Colors.green;
              } else if (i == _selected) {
                bg = Colors.red.shade50;
                border = Colors.red;
              }
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border, width: 1.5),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: answered
                        ? (i == correct ? Colors.green : (i == _selected ? Colors.red : Colors.grey))
                        : Colors.blue.shade100,
                    child: Text(
                      ['الف', 'ب', 'ج', 'د'][i % 4],
                      style: const TextStyle(fontSize: 13, color: Colors.white),
                    ),
                  ),
                  title: Text(options[i].toString()),
                  onTap: answered
                      ? null
                      : () => setState(() {
                            _selected = i;
                            _results[_index] = (i == correct);
                          }),
                ),
              ),
            );
          }),
          if (answered) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isCorrect ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isCorrect ? Colors.green : Colors.red, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(isCorrect ? Icons.check_circle : Icons.cancel,
                          color: isCorrect ? Colors.green : Colors.red),
                      const SizedBox(width: 8),
                      Text(
                        isCorrect ? 'پاسخ صحیح است' : 'پاسخ نادرست است',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isCorrect ? Colors.green.shade800 : Colors.red.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text((q['explanation'] ?? '').toString(), style: const TextStyle(height: 1.7)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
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
