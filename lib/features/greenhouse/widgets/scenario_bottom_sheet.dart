import 'package:flutter/material.dart';

/// RPG Scenario bottom sheet with two choices.
/// Shows story text, Option A, Option B, and community proof after choosing.
class ScenarioBottomSheet extends StatefulWidget {
  final String storyText;
  final String optionA;
  final String optionB;
  final String speciesEmoji;
  final String? scenarioId;
  final int communityPercentA;
  final void Function(String chosenOption) onChoose;

  const ScenarioBottomSheet({
    super.key,
    required this.storyText,
    required this.optionA,
    required this.optionB,
    required this.speciesEmoji,
    this.scenarioId,
    this.communityPercentA = 62,
    required this.onChoose,
  });

  @override
  State<ScenarioBottomSheet> createState() => _ScenarioBottomSheetState();
}

class _ScenarioBottomSheetState extends State<ScenarioBottomSheet> {
  String? _chosen;

  void _handleChoice(String option) {
    setState(() => _chosen = option);
    // Instant local value — no network call
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      widget.onChoose(option);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0E0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Row(
            children: [
              Text(widget.speciesEmoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'DAILY SCENARIO',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2E7D32),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Story text
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF5FFF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              widget.storyText,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1B1B1F),
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Choices (or community proof) ─────────────────
          if (_chosen == null) ...[
            // Option A
            _ChoiceButton(
              label: widget.optionA,
              tag: 'A',
              color: const Color(0xFF4CAF50),
              onTap: () => _handleChoice('a'),
            ),
            const SizedBox(height: 12),

            // Option B
            _ChoiceButton(
              label: widget.optionB,
              tag: 'B',
              color: const Color(0xFF42A5F5),
              onTap: () => _handleChoice('b'),
            ),
          ] else ...[
            _CommunityProof(
              chosenOption: _chosen!,
              percentA: widget.communityPercentA,
              optionALabel: widget.optionA,
              optionBLabel: widget.optionB,
            ),
          ],
        ],
      ),
    );
  }
}

// ── Choice Button ────────────────────────────────────────────
class _ChoiceButton extends StatelessWidget {
  final String label;
  final String tag;
  final Color color;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.label,
    required this.tag,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color.withValues(alpha: 0.9),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Community Proof ──────────────────────────────────────────
class _CommunityProof extends StatelessWidget {
  final String chosenOption;
  final int percentA;
  final String optionALabel;
  final String optionBLabel;

  const _CommunityProof({
    required this.chosenOption,
    required this.percentA,
    required this.optionALabel,
    required this.optionBLabel,
  });

  @override
  Widget build(BuildContext context) {
    final percentB = 100 - percentA;
    final isA = chosenOption == 'a';

    return Column(
      children: [
        // "You chose" header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD54F).withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '\u2705 You chose Option ${isA ? "A" : "B"}!',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B1B1F),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Option A bar
        _ProofBar(
          label: 'A: $optionALabel',
          percent: percentA,
          isChosen: isA,
          color: const Color(0xFF4CAF50),
        ),
        const SizedBox(height: 8),

        // Option B bar
        _ProofBar(
          label: 'B: $optionBLabel',
          percent: percentB,
          isChosen: !isA,
          color: const Color(0xFF42A5F5),
        ),

        const SizedBox(height: 12),
        Text(
          '${isA ? percentA : percentB}% of users agreed with you!',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF6B6B7B),
          ),
        ),
      ],
    );
  }
}

class _ProofBar extends StatelessWidget {
  final String label;
  final int percent;
  final bool isChosen;
  final Color color;

  const _ProofBar({
    required this.label,
    required this.percent,
    required this.isChosen,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isChosen ? FontWeight.w800 : FontWeight.w500,
                  color: isChosen ? color : const Color(0xFF6B6B7B),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$percent%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: isChosen ? color : const Color(0xFF6B6B7B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: const Color(0xFFE0E0E0).withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(5),
          ),
          child: FractionallySizedBox(
            widthFactor: percent / 100,
            alignment: Alignment.centerLeft,
            child: Container(
              decoration: BoxDecoration(
                color: isChosen ? color : color.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
