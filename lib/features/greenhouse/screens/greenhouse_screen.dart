import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/test_gesture_detector.dart';
import '../../../shared/widgets/game_bottom_nav.dart';
import '../../../shared/widgets/gradient_background.dart';
import '../../../shared/widgets/speech_bubble.dart';
import '../providers/greenhouse_providers.dart';
import '../widgets/dynamic_model_viewer.dart';
import '../widgets/water_level_bar.dart';
import '../widgets/water_button.dart';
import '../widgets/scenario_bottom_sheet.dart';
import '../../../services/archetype_mapper.dart';

/// Greenhouse Screen — local-first, zero network calls in the UI loop.
class GreenhouseScreen extends ConsumerStatefulWidget {
  const GreenhouseScreen({super.key});

  @override
  ConsumerState<GreenhouseScreen> createState() => _GreenhouseScreenState();
}

class _GreenhouseScreenState extends ConsumerState<GreenhouseScreen> {
  String _species = 'cactus';
  String? _tempModelUrl;
  bool _showNameDialog = true;
  bool _isInitializing = true;
  bool _didInit = false;
  final _nameController = TextEditingController();
  final PageController _plantPageController = PageController();

  // Mock scenario fallback keys match LocalScenarioService field names
  static const Map<String, Map<String, String>> _mockScenarios = {
    'cactus': {
      'id': 'cactus-1',
      'story_text':
          'A rival succulent moved in next door and is hogging sunlight. What do you do?',
      'option_a': 'Throw shade — grow taller and block them out.',
      'option_b': 'Befriend them — two prickly plants are better than one.',
    },
    'orchid': {
      'id': 'orchid-1',
      'story_text': 'The humidity dropped 2% and your petals feel matte. Horror!',
      'option_a': 'Demand a personal humidifier immediately!',
      'option_b': 'Meditate and accept it... just kidding, PANIC.',
    },
    'sansevieria': {
      'id': 'sans-1',
      'story_text':
          'You haven\'t been watered in 3 weeks. A lesser plant would have wilted.',
      'option_a': 'Stand even taller. Pain is temporary, glory is forever.',
      'option_b': 'Politely ask for a sip. Even warriors need water.',
    },
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;

    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      _species = args['species'] as String? ?? 'cactus';
      _tempModelUrl = args['model_path'] as String?;
    }
    _didInit = true;
    _initializeScreen();
  }

  @override
  void dispose() {
    _plantPageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  /// Try to load a returning user's plant from local storage.
  Future<void> _initializeScreen() async {
    try {
      final notifier = ref.read(greenhouseProvider.notifier);
      final hasPlant = await notifier.tryLoadSavedPlant()
          .timeout(const Duration(seconds: 7));
      if (mounted) {
        setState(() {
          _showNameDialog = !hasPlant;
          _isInitializing = false;
          if (hasPlant) {
            final plant = ref.read(greenhouseProvider).plant;
            if (plant != null) _species = plant.speciesType;
          }
        });
      }
    } catch (e, st) {
      AppLogger.error('_initializeScreen failed — forcing UI unlock', e, st);
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _showNameDialog = true; // Show name dialog as safe fallback
        });
      }
    }
  }

  String _speciesEmoji(String species) {
    switch (species) {
      case 'cactus': return '\ud83c\udf35';
      case 'orchid': return '\ud83c\udf38';
      case 'sansevieria': return '\ud83c\udf3f';
      default: return '\ud83c\udf31';
    }
  }

  String _speciesGreeting(String species) {
    switch (species) {
      case 'cactus':
        return 'I haven\u2019t been this thirsty even in the desert! Give me a name.';
      case 'orchid':
        return 'Finally, someone with taste! Name me something fabulous.';
      case 'sansevieria':
        return 'I\u2019ve survived worse. But a name would be nice, soldier.';
      default:
        return 'I\u2019m a mystery... but I still need a name!';
    }
  }

  void _submitName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _showNameDialog = false);
    // Save locally — instant, no network
    ref.read(greenhouseProvider.notifier).createPlant(
          species: _species,
          customName: name,
          modelUrl: _tempModelUrl,
        );
  }

  // ── Core Loop: Water → Suspense → Scenario ────────────────
  Future<void> _waterPlant() async {
    final notifier = ref.read(greenhouseProvider.notifier);

    // 1. Instant: animation starts
    notifier.startWatering();

    // 2. 1-second suspense
    await Future.delayed(const Duration(seconds: 1));

    // 3. Instant local write: update level + speech
    await notifier.completeWatering();

    // 4. Brief pause before scenario
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    // 5. Pick scenario from local const (zero network)
    final scenario = notifier.pickScenario();
    _showScenarioSheet(scenario);
  }

  void _showScenarioSheet(Map<String, String> scenario) {
    final communityPct =
        ref.read(greenhouseProvider.notifier).getCommunityPercentA();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ScenarioBottomSheet(
        storyText: scenario['story_text'] ??
            _mockScenarios[_species]!['story_text']!,
        optionA: scenario['option_a'] ??
            _mockScenarios[_species]!['option_a']!,
        optionB: scenario['option_b'] ??
            _mockScenarios[_species]!['option_b']!,
        speciesEmoji: _speciesEmoji(_species),
        scenarioId: scenario['id'],
        communityPercentA: communityPct,
        onChoose: (chosen) {
          if (sheetContext.mounted) {
            Navigator.of(sheetContext).pop();
          }
          if (!mounted) return;
          final traitDelta = chosen == 'a' ? 10 : -10;
          ref.read(greenhouseProvider.notifier).applyChoice(chosen, traitDelta);
        },
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final ghState = ref.watch(greenhouseProvider);
    final plant = ghState.plant;

    // Loading splash while checking local storage
    if (_isInitializing) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
          ),
        ),
      );
    }

    return TestGestureDetector(
      child: Scaffold(
        bottomNavigationBar: const GameBottomNav(currentRoute: AppRouter.greenhouse),
        body: GradientBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  const SizedBox(height: 16),

                  // ── Title ──────────────────────────────
                  Text(
                    plant != null
                        ? '\ud83c\udf3f ${plant.customName}'
                        : '\ud83c\udf3f Greenhouse',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Water Bar ──────────────────────────
                  if (plant != null)
                    WaterLevelBar(level: plant.waterLevel),

                  if (ghState.plants.isNotEmpty)
                    _buildPlantCarousel(ghState),

                  const SizedBox(height: 12),

                  // ── Speech Bubble ──────────────────────
                  if (ghState.speechText.isNotEmpty && !_showNameDialog)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: SpeechBubble(
                        text: ghState.speechText,
                        maxWidth: 320,
                      ),
                    ),

                  const SizedBox(height: 8),

                  // ── Dynamic 3D / 2D Character ──────────
                  Expanded(
                    child: _buildSwipePlantViewer(ghState),
                  ),

                  // ── Water Button ───────────────────────
                  if (!_showNameDialog)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: WaterButton(
                        onPressed: _waterPlant,
                        isWatering: ghState.isWatering,
                      ),
                    ),
                ],
              ),

              // ── Naming Dialog ──────────────────────────
              if (_showNameDialog && !_isInitializing)
                _buildNamingDialog(),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildPlantCarousel(GreenhouseState ghState) {
    final activePlantId = ghState.plant?.id;

    return SizedBox(
      height: 76,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: ghState.plants.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final listPlant = ghState.plants[index];
          final isActive = listPlant.id == activePlantId;

          return GestureDetector(
            onTap: () async {
              await _plantPageController.animateToPage(
                index,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
              );

              await ref.read(greenhouseProvider.notifier).selectPlant(listPlant.id);
              if (!mounted) return;
              setState(() {
                _species = listPlant.speciesType;
                _showNameDialog = false;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isActive
                    ? const Color(0xFF4CAF50)
                    : Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isActive
                      ? const Color(0xFF2E7D32)
                      : Colors.white,
                  width: isActive ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _speciesEmoji(listPlant.speciesType),
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    listPlant.customName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isActive ? Colors.white : const Color(0xFF1B1B1F),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSwipePlantViewer(GreenhouseState ghState) {
    final plants = ghState.plants;

    if (plants.isEmpty && ghState.plant != null) {
      final active = ghState.plant!;
      return Center(
        child: DynamicModelViewer(
          glbUrl: active.modelUrl,
          archetype: ArchetypeMapper.archetypeFromString(active.archetype),
          species: active.speciesType,
          colorTint: active.colorFilter != null ? _parseColor(active.colorFilter!) : null,
          width: 280,
          height: 300,
        ),
      );
    }

    if (plants.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeId = ghState.plant?.id;
    final activeIndex = activeId == null
        ? 0
        : plants.indexWhere((plant) => plant.id == activeId).clamp(0, plants.length - 1);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_plantPageController.hasClients) return;
      final currentPage = (_plantPageController.page ?? _plantPageController.initialPage.toDouble()).round();
      if (currentPage != activeIndex) {
        _plantPageController.jumpToPage(activeIndex);
      }
    });

    return PageView.builder(
      controller: _plantPageController,
      itemCount: plants.length,
      onPageChanged: (index) async {
        final selected = plants[index];
        await ref.read(greenhouseProvider.notifier).selectPlant(selected.id);
        if (!mounted) return;
        setState(() {
          _species = selected.speciesType;
          _showNameDialog = false;
        });
      },
      itemBuilder: (context, index) {
        final pagePlant = plants[index];
        final isActive = index == activeIndex;
        return Center(
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            scale: isActive ? 1.0 : 0.92,
            child: DynamicModelViewer(
              glbUrl: pagePlant.modelUrl,
              archetype: ArchetypeMapper.archetypeFromString(pagePlant.archetype),
              species: pagePlant.speciesType,
              colorTint: pagePlant.colorFilter != null
                  ? _parseColor(pagePlant.colorFilter!)
                  : null,
              width: 280,
              height: 300,
            ),
          ),
        );
      },
    );
  }

  /// Parse a hex color string to a Color object.
  Color? _parseColor(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return null;
    }
  }

  Widget _buildNamingDialog() {
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _speciesEmoji(_species),
                style: const TextStyle(fontSize: 64),
              ),
              const SizedBox(height: 16),
              Text(
                _speciesGreeting(_species),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B1B1F),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _nameController,
                autofocus: true,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  hintText: 'Name your plant...',
                  hintStyle: TextStyle(
                    color: AppTheme.textSecondary.withValues(alpha: 0.4),
                    fontWeight: FontWeight.w500,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF5FFF5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                ),
                onSubmitted: (_) => _submitName(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitName,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'LET\u2019S GO! \ud83d\ude80',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
