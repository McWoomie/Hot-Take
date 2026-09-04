import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'opinion.dart';
import 'opinion_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var usingLocalData = false;
  OpinionRepository repository;
  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options.projectId.isEmpty || options.apiKey.isEmpty) {
      throw StateError('Firebase has not been configured.');
    }
    await Firebase.initializeApp(options: options);
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) await auth.signInAnonymously();
    repository = FirestoreOpinionRepository(FirebaseFirestore.instance, auth);
    await repository.seedIfEmpty();
  } catch (_) {
    repository = MemoryOpinionRepository();
    usingLocalData = true;
  }
  runApp(HotTakeApp(repository: repository, usingLocalData: usingLocalData));
}

class HotTakeApp extends StatefulWidget {
  const HotTakeApp({
    super.key,
    required this.repository,
    required this.usingLocalData,
  });
  final OpinionRepository repository;
  final bool usingLocalData;

  @override
  State<HotTakeApp> createState() => _HotTakeAppState();
}

class _HotTakeAppState extends State<HotTakeApp> {
  var _darkMode = false;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF181719);
    const coral = Color(0xFFFF5A3D);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hot Take',
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F6F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: coral,
          surface: Colors.white,
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: ink,
          displayColor: ink,
          fontFamily: 'Arial',
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF4F2ED),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: coral, width: 2),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF181719),
        colorScheme: ColorScheme.fromSeed(
          seedColor: coral,
          brightness: Brightness.dark,
          surface: const Color(0xFF242326),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF181719),
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        textTheme: ThemeData.dark().textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
          fontFamily: 'Arial',
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF302E32),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: HotTakeHome(
        repository: widget.repository,
        usingLocalData: widget.usingLocalData,
        darkMode: _darkMode,
        onToggleDarkMode: () => setState(() => _darkMode = !_darkMode),
      ),
    );
  }
}

class HotTakeHome extends StatefulWidget {
  const HotTakeHome({
    super.key,
    required this.repository,
    required this.usingLocalData,
    required this.darkMode,
    required this.onToggleDarkMode,
  });
  final OpinionRepository repository;
  final bool usingLocalData;
  final bool darkMode;
  final VoidCallback onToggleDarkMode;
  @override
  State<HotTakeHome> createState() => _HotTakeHomeState();
}

class _HotTakeHomeState extends State<HotTakeHome> {
  late final StreamSubscription<List<Opinion>> _opinionsSubscription;
  List<Opinion> _opinions = const [];
  final Map<String, Vote> _myVotes = {};
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _opinionsSubscription = widget.repository.watchOpinions().listen(
      (opinions) {
        if (mounted) setState(() => _opinions = opinions);
      },
      onError: (Object error) {
        if (mounted) setState(() => _loadError = 'Could not load debates: $error');
      },
    );
  }

  @override
  void dispose() {
    _opinionsSubscription.cancel();
    super.dispose();
  }

  Future<void> _vote(Opinion opinion, Vote vote) async {
    try {
      await widget.repository.vote(opinion, vote);
      if (mounted) {
        setState(() => _myVotes[opinion.id] = vote);
        _showReactionBurst();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not record your vote: $error')),
        );
      }
    }
  }

  void _showReactionBurst() {
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => ReactionBurst(onFinished: entry.remove),
    );
    Overlay.of(context).insert(entry);
  }

  Future<void> _openCreateDialog() async {
    final created = await showDialog<({String prompt, String left, String right})>(
      context: context,
      builder: (context) => const CreateOpinionDialog(),
    );
    if (created != null) {
      try {
        await widget.repository.create(
          prompt: created.prompt,
          leftSide: created.left,
          rightSide: created.right,
        );
        if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Your hot take is live!')));
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not publish your take: $error')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.darkMode
            ? const Color(0xFF181719)
            : const Color(0xFFF8F6F1),
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        titleSpacing: 24,
        title: const _Logo(),
        actions: [
          IconButton(
            onPressed: widget.onToggleDarkMode,
            tooltip: widget.darkMode ? 'Use light mode' : 'Use dark mode',
            icon: Icon(
              widget.darkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: FilledButton.icon(
              onPressed: _openCreateDialog,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Post a take'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF181719),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
              ),
            ),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _Hero(onCreate: _openCreateDialog)),
          if (widget.usingLocalData)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Text(
                  'Preview mode: posts and votes will reset when this page is refreshed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF77716C)),
                ),
              ),
            ),
          if (_loadError != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(_loadError!, style: const TextStyle(color: Colors.red)),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 60),
            sliver: SliverList.separated(
              itemCount: _opinions.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 18),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const Center(
                    child: SizedBox(
                      width: 760,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Today\'s debates',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Pick a side',
                              style: TextStyle(
                                color: Color(0xFF77716C),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                final opinion = _opinions[index - 1].copyWith(
                  myVote: _myVotes[_opinions[index - 1].id],
                );
                return Center(
                  child: SizedBox(
                    width: 760,
                    child: OpinionCard(
                      opinion: opinion,
                      onVote: (vote) => _vote(opinion, vote),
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
}

class ReactionBurst extends StatefulWidget {
  const ReactionBurst({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<ReactionBurst> createState() => _ReactionBurstState();
}

class _ReactionBurstState extends State<ReactionBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _reactions = [
    ('📣', -0.38, -0.28, -0.16, -0.72, -0.28),
    ('🔥', -0.12, -0.18, -0.05, -0.88, 0.18),
    ('😂', 0.16, -0.24, 0.15, -0.74, -0.15),
    ('📣', 0.39, -0.12, 0.30, -0.60, 0.24),
    ('🔥', -0.29, 0.04, -0.40, -0.42, 0.14),
    ('😂', 0.02, 0.08, 0.04, -0.52, -0.22),
    ('🔥', 0.31, 0.07, 0.42, -0.38, -0.12),
  ];

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 850),
          )
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) widget.onFinished();
          })
          ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        color: Colors.transparent,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = Curves.easeOutCubic.transform(_controller.value);
            final opacity =
                1 -
                Curves.easeIn.transform(
                  ((_controller.value - 0.45) / 0.55).clamp(0.0, 1.0),
                );
            return Stack(
              children: [
                for (var i = 0; i < _reactions.length; i++)
                  Align(
                    alignment: Alignment(
                      _reactions[i].$2 +
                          (_reactions[i].$4 - _reactions[i].$2) * progress,
                      _reactions[i].$3 +
                          (_reactions[i].$5 - _reactions[i].$3) * progress,
                    ),
                    child: Opacity(
                      opacity: opacity,
                      child: Transform.rotate(
                        angle: (i.isEven ? -0.35 : 0.35) * progress,
                        child: Transform.scale(
                          scale:
                              0.35 +
                              Curves.elasticOut.transform(
                                    (_controller.value * 1.8).clamp(0.0, 1.0),
                                  ) *
                                  0.9,
                          child: Text(
                            _reactions[i].$1,
                            style: const TextStyle(
                              fontSize: 54,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFFFF5A3D),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: EdgeInsets.all(8),
          child: Icon(
            Icons.local_fire_department_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
      SizedBox(width: 10),
      Text(
        'HOT TAKE',
        style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
      ),
    ],
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onCreate});
  final VoidCallback onCreate;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 18, 20, 40),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 54),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE9A8),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white70,
              borderRadius: BorderRadius.circular(99),
            ),
            child: const Text(
              'NO FENCE-SITTING',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Say it. Pick a side.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 42,
              height: 1.05,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Drop an opinion, give people two choices, and let the crowd decide.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              height: 1.5,
              color: Color(0xFF635B4B),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: onCreate,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFF5A3D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            ),
            child: const Text(
              'Start a debate',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class OpinionCard extends StatelessWidget {
  const OpinionCard({super.key, required this.opinion, required this.onVote});
  final Opinion opinion;
  final ValueChanged<Vote> onVote;
  @override
  Widget build(BuildContext context) {
    final total = opinion.totalVotes;
    final leftPercent = total == 0
        ? 50
        : (opinion.leftVotes / total * 100).round();
    final rightPercent = 100 - leftPercent;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF454248)
              : const Color(0xFFE8E4DC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF181719),
                  child: Text(
                    opinion.author[0],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${opinion.author}  •  ${opinion.timeAgo}',
                    style: const TextStyle(
                      color: Color(0xFF77716C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F2ED),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    opinion.category,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              opinion.prompt,
              style: const TextStyle(
                fontSize: 25,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 22),
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 520;
                final left = _VoteButton(
                  label: opinion.leftSide,
                  percentage: leftPercent,
                  selected: opinion.myVote == Vote.left,
                  color: const Color(0xFFFF5A3D),
                  onPressed: () => onVote(Vote.left),
                );
                final right = _VoteButton(
                  label: opinion.rightSide,
                  percentage: rightPercent,
                  selected: opinion.myVote == Vote.right,
                  color: const Color(0xFF6157D9),
                  onPressed: () => onVote(Vote.right),
                );
                return narrow
                    ? Column(
                        children: [left, const SizedBox(height: 10), right],
                      )
                    : Row(
                        children: [
                          Expanded(child: left),
                          const SizedBox(width: 12),
                          Expanded(child: right),
                        ],
                      );
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.people_alt_outlined,
                  size: 17,
                  color: Color(0xFF77716C),
                ),
                const SizedBox(width: 6),
                Text(
                  '$total votes',
                  style: const TextStyle(
                    color: Color(0xFF77716C),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (opinion.myVote != null)
                  const Text(
                    'Vote recorded',
                    style: TextStyle(
                      color: Color(0xFF2E8B57),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.label,
    required this.percentage,
    required this.selected,
    required this.color,
    required this.onPressed,
  });
  final String label;
  final int percentage;
  final bool selected;
  final Color color;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: selected ? Colors.white : color,
      backgroundColor: selected ? color : color.withValues(alpha: 0.08),
      side: BorderSide(
        color: selected ? color : color.withValues(alpha: 0.28),
        width: 1.5,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        Text(
          '$percentage%',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
        ),
      ],
    ),
  );
}

class CreateOpinionDialog extends StatefulWidget {
  const CreateOpinionDialog({super.key});
  @override
  State<CreateOpinionDialog> createState() => _CreateOpinionDialogState();
}

class _CreateOpinionDialogState extends State<CreateOpinionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _prompt = TextEditingController();
  final _left = TextEditingController();
  final _right = TextEditingController();
  @override
  void dispose() {
    _prompt.dispose();
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      (
        prompt: _prompt.text.trim(),
        left: _left.text.trim(),
        right: _right.text.trim(),
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required' : null;
  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Drop your hot take',
                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Keep it clear, then give everyone two sides to choose from.',
                  style: TextStyle(color: Color(0xFF77716C), height: 1.4),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  key: const Key('promptField'),
                  controller: _prompt,
                  validator: _required,
                  maxLength: 140,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Your opinion',
                    hintText: 'e.g. Breakfast food is best at night',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _left,
                        validator: _required,
                        decoration: const InputDecoration(
                          labelText: 'Side A',
                          hintText: 'Agree',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _right,
                        validator: _required,
                        decoration: const InputDecoration(
                          labelText: 'Side B',
                          hintText: 'Disagree',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('publishButton'),
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5A3D),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      child: const Text(
                        'Publish take',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
