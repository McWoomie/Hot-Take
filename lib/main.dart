import 'package:flutter/material.dart';

void main() => runApp(const HotTakeApp());

class HotTakeApp extends StatelessWidget {
  const HotTakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF181719);
    const coral = Color(0xFFFF5A3D);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hot Take',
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
      home: const HotTakeHome(),
    );
  }
}

enum Vote { left, right }

class Opinion {
  Opinion({
    required this.prompt,
    required this.leftSide,
    required this.rightSide,
    required this.leftVotes,
    required this.rightVotes,
    required this.author,
    required this.timeAgo,
    required this.category,
  });
  final String prompt;
  final String leftSide;
  final String rightSide;
  int leftVotes;
  int rightVotes;
  final String author;
  final String timeAgo;
  final String category;
  Vote? myVote;
  int get totalVotes => leftVotes + rightVotes;
}

class HotTakeHome extends StatefulWidget {
  const HotTakeHome({super.key});
  @override
  State<HotTakeHome> createState() => _HotTakeHomeState();
}

class _HotTakeHomeState extends State<HotTakeHome> {
  final List<Opinion> _opinions = [
    Opinion(
      prompt: 'Pineapple belongs on pizza.',
      leftSide: 'Absolutely',
      rightSide: 'Never',
      leftVotes: 128,
      rightVotes: 94,
      author: 'Maya',
      timeAgo: '12 min',
      category: 'Food',
    ),
    Opinion(
      prompt: 'Working from home makes teams more productive.',
      leftSide: 'Remote wins',
      rightSide: 'Office wins',
      leftVotes: 203,
      rightVotes: 147,
      author: 'Chris',
      timeAgo: '1 hr',
      category: 'Work',
    ),
    Opinion(
      prompt: 'The book is almost always better than the movie.',
      leftSide: 'Book first',
      rightSide: 'Movies rule',
      leftVotes: 76,
      rightVotes: 52,
      author: 'Jordan',
      timeAgo: '3 hr',
      category: 'Culture',
    ),
  ];

  void _vote(Opinion opinion, Vote vote) {
    setState(() {
      if (opinion.myVote == vote) return;
      if (opinion.myVote == Vote.left) opinion.leftVotes--;
      if (opinion.myVote == Vote.right) opinion.rightVotes--;
      if (vote == Vote.left) opinion.leftVotes++;
      if (vote == Vote.right) opinion.rightVotes++;
      opinion.myVote = vote;
    });
  }

  Future<void> _openCreateDialog() async {
    final created = await showDialog<Opinion>(
      context: context,
      builder: (context) => const CreateOpinionDialog(),
    );
    if (created != null) {
      setState(() => _opinions.insert(0, created));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Your hot take is live!')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F6F1),
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 72,
        titleSpacing: 24,
        title: const _Logo(),
        actions: [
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
                final opinion = _opinions[index - 1];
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
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFE8E4DC)),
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
      Opinion(
        prompt: _prompt.text.trim(),
        leftSide: _left.text.trim(),
        rightSide: _right.text.trim(),
        leftVotes: 0,
        rightVotes: 0,
        author: 'You',
        timeAgo: 'now',
        category: 'New',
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
