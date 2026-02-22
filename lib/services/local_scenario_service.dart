import 'dart:math';

/// All RPG scenarios stored locally — static game content.
/// No network calls. Add more entries here as the game grows.
class LocalScenarioService {
  LocalScenarioService._();

  static const List<Map<String, String>> _cactusScenarios = [
    {
      'id': 'cactus-1',
      'story_text':
          'A rival succulent moved in next door and is hogging all the sunlight. What do you do?',
      'option_a': 'Throw shade (literally) — grow taller and block them out.',
      'option_b': 'Befriend them — two prickly plants are better than one.',
    },
    {
      'id': 'cactus-2',
      'story_text':
          'A curious child pokes you with a stick. This is the third time today.',
      'option_a': 'Lean into it. You ARE the prick.',
      'option_b': 'Retract your spines. Peace is underrated.',
    },
    {
      'id': 'cactus-3',
      'story_text':
          'It hasn\'t rained in 40 days. Everyone else is wilting. You\'re fine.',
      'option_a': 'Flex. Loudly. This is your moment.',
      'option_b': 'Share your water reserves with the struggling fern.',
    },
  ];

  static const List<Map<String, String>> _orchidScenarios = [
    {
      'id': 'orchid-1',
      'story_text':
          'The humidity dropped by 2% and your petals feel... matte. The horror!',
      'option_a': 'Demand a personal humidifier immediately!',
      'option_b': 'Meditate and accept imperfection... just kidding, PANIC.',
    },
    {
      'id': 'orchid-2',
      'story_text':
          'A common daisy is placed next to you at a dinner party. The audacity.',
      'option_a': 'Ignore them. You don\'t associate with daisies.',
      'option_b': 'Make friends. Even royalty needs commoners.',
    },
    {
      'id': 'orchid-3',
      'story_text':
          'Someone photographed you for their Instagram without asking.',
      'option_a': 'You\'re flattered. Every photo is free publicity.',
      'option_b': 'Demand credit. Orchids have rights too.',
    },
  ];

  static const List<Map<String, String>> _sansevieriaScenarios = [
    {
      'id': 'sans-1',
      'story_text':
          'You haven\'t been watered in 3 weeks. A lesser plant would have wilted.',
      'option_a': 'Stand even taller. Pain is temporary, glory is forever.',
      'option_b': 'Politely ask for a sip. Even warriors need water.',
    },
    {
      'id': 'sans-2',
      'story_text':
          'A new automated watering system is installed. It waters you daily.',
      'option_a': 'Reject it. Comfort makes you weak.',
      'option_b': 'Accept it. Efficiency is also a form of strength.',
    },
    {
      'id': 'sans-3',
      'story_text':
          'NASA wants to send you to space. You\'re known for purifying air.',
      'option_a': 'Accept. The stars await the worthy.',
      'option_b': 'Decline. Your mission is here, on Earth.',
    },
  ];

  static const Map<String, List<Map<String, String>>> _all = {
    'cactus': _cactusScenarios,
    'orchid': _orchidScenarios,
    'sansevieria': _sansevieriaScenarios,
  };

  /// Get a random scenario for the given plant type.
  static Map<String, String> getRandomScenario(String plantType) {
    final list = _all[plantType] ?? _cactusScenarios;
    return list[Random().nextInt(list.length)];
  }

  /// Get community stats for a scenario (mock — returns realistic percentages).
  /// In a future version this can be replaced with a lightweight cloud call.
  static int getCommunityPercentA(String scenarioId) {
    // Deterministic but varied percentages based on scenario id hash
    final hash = scenarioId.codeUnits.fold(0, (a, b) => a + b);
    return 45 + (hash % 31); // Returns 45–75%
  }
}
