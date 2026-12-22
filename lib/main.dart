import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const BookApp());

class BookApp extends StatelessWidget {
  const BookApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'آموزش کتاب',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/book_data.json');
    final data = jsonDecode(raw);
    setState(() {
      sessions = data['sessions'];
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('فهرست جلسات')),
      body: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: sessions.length,
        itemBuilder: (_, i) {
          final s = sessions[i];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text('${i + 1}',
                    style: const TextStyle(color: Colors.white)),
              ),
              title: Text(s['title'],
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${(s['questions'] as List).length} سؤال'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SessionPage(session: s)),
              ),
            ),
          );
        },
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
    final nodes = widget.session['flowchart']['nodes'] as List;
    for (int i = 0; i < nodes.length; i++) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (mounted) setState(() => _visibleNodes = i + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session['title'],
            style: const TextStyle(fontSize: 16)),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'متن'),
            Tab(text: 'فلوچارت'),
            Tab(text: 'سؤالات'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildText(),
          _buildFlowchart(),
          QuizView(questions: widget.session['questions']),
        ],
      ),
    );
  }

  Widget _buildText() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Text(
        widget.session['text'] ?? '—',
        style: const TextStyle(fontSize: 15, height: 1.9),
      ),
    );
  }

  Widget _buildFlowchart() {
    final nodes = widget.session['flowchart']['nodes'] as List;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(nodes.length, (i) {
          final n = nodes[i];
          final isRoot = i == 0;
          final visible = i < _visibleNodes;
          return AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 450),
            child: Padding(
              padding: EdgeInsets.only(
                  top: isRoot ? 8 : 12, right: isRoot ? 0 : 24),
              child: Row(
                children: [
                  if (!isRoot)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      width: 2,
                      height: 28,
                      color: Colors.indigo.shade200,
                    ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isRoot
                            ? Colors.indigo
                            : Colors.indigo.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.indigo.shade200, width: 1),
                      ),
                      child: Text(
                        n['label'],
                        style: TextStyle(
                          color: isRoot
                              ? Colors.white
                              : Colors.indigo.shade900,
                          fontWeight:
                              isRoot ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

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
      return const Center(child: Text('سؤالی برای این جلسه ساخته نشده'));
    }
    final q = widget.questions[_index];
    final correct = q['correct'] as int;
    final options = q['options'] as List;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(widget.questions.length, (i) {
              Color c;
              if (_results.containsKey(i)) {
                c = _results[i]! ? Colors.green : Colors.red;
              } else if (i == _index) {
                c = Colors.indigo;
              } else {
                c = Colors.grey.shade400;
              }
              return GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                  _selected = _results.containsKey(i) ? -1 : null;
                }),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: c,
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 13)),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          Text(q['question'],
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.bold, height: 1.7)),
          const SizedBox(height: 16),
          ...List.generate(options.length, (i) {
            Color? bg;
            if (_selected != null && _selected! >= 0) {
              if (i == correct) bg = Colors.green.shade100;
              else if (i == _selected) bg = Colors.red.shade100;
            }
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: bg ?? Colors.grey.shade100,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: (_selected != null && _selected! >= 0)
                    ? null
                    : () => setState(() {
                          _selected = i;
                          _results[_index] = (i == correct);
                        }),
                child: Text(options[i],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15)),
              ),
            );
          }),
          if (_selected != null && _selected! >= 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _results[_index]!
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: _results[_index]!
                        ? Colors.green
                        : Colors.red),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _results[_index]!
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: _results[_index]!
                            ? Colors.green
                            : Colors.red,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _results[_index]!
                            ? 'پاسخ صحیح است'
                            : 'پاسخ نادرست است',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _results[_index]!
                                ? Colors.green.shade800
                                : Colors.red.shade800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(q['explanation'] ?? '',
                      style: const TextStyle(height: 1.7)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_index < widget.questions.length - 1)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() {
                        _index++;
                        _selected = _results.containsKey(_index)
                            ? -1
                            : null;
                      }),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('سؤال بعدی'),
                    ),
                  )
                else
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.refresh),
                      label: const Text('شروع دوباره'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
