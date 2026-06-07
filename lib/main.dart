import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_screen_recording/flutter_screen_recording.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const ThotivitiesApp());

class ThotivitiesApp extends StatelessWidget {
  const ThotivitiesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Thotivities',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF09090B),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9D4EDD),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

enum AppTab { wheel, activities, community, passes, history, topRated }

enum ChaosFilter {
  all,
  mild,
  spicy,
  dangerous,
  unhinged,
}

extension ChaosFilterInfo on ChaosFilter {
  String get label {
    switch (this) {
      case ChaosFilter.all:
        return 'All';
      case ChaosFilter.mild:
        return 'Mild';
      case ChaosFilter.spicy:
        return 'Spicy';
      case ChaosFilter.dangerous:
        return 'Dangerous';
      case ChaosFilter.unhinged:
        return 'Unhinged';
    }
  }

  bool accepts(int chaosLevel) {
    switch (this) {
      case ChaosFilter.all:
        return true;
      case ChaosFilter.mild:
        return chaosLevel >= 1 && chaosLevel <= 3;
      case ChaosFilter.spicy:
        return chaosLevel >= 4 && chaosLevel <= 6;
      case ChaosFilter.dangerous:
        return chaosLevel >= 7 && chaosLevel <= 8;
      case ChaosFilter.unhinged:
        return chaosLevel >= 9 && chaosLevel <= 10;
    }
  }
}

class Thotivity {
  final String id;
  final String title;
  final String category;
  final String notes;
  final int chaosLevel;
  final bool favorite;
  final bool enabledOnWheel;
  final int colorValue;
  final String mysterySymbol;

  Thotivity({
    required this.id,
    required this.title,
    required this.category,
    required this.notes,
    required this.chaosLevel,
    required this.favorite,
    required this.enabledOnWheel,
    required this.colorValue,
    required this.mysterySymbol,
  });

  Thotivity copyWith({
    String? title,
    String? category,
    String? notes,
    int? chaosLevel,
    bool? favorite,
    bool? enabledOnWheel,
    int? colorValue,
    String? mysterySymbol,
  }) {
    return Thotivity(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      notes: notes ?? this.notes,
      chaosLevel: chaosLevel ?? this.chaosLevel,
      favorite: favorite ?? this.favorite,
      enabledOnWheel: enabledOnWheel ?? this.enabledOnWheel,
      colorValue: colorValue ?? this.colorValue,
      mysterySymbol: mysterySymbol ?? this.mysterySymbol,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'notes': notes,
        'chaosLevel': chaosLevel,
        'favorite': favorite,
        'enabledOnWheel': enabledOnWheel,
        'colorValue': colorValue,
        'mysterySymbol': mysterySymbol,
      };

  factory Thotivity.fromMap(Map<String, dynamic> map) {
    return Thotivity(
      id: map['id'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: map['title'] ?? '',
      category: map['category'] ?? 'General',
      notes: map['notes'] ?? '',
      chaosLevel: map['chaosLevel'] ?? 5,
      favorite: map['favorite'] ?? false,
      enabledOnWheel: map['enabledOnWheel'] ?? true,
      colorValue: map['colorValue'] ?? 0xFF9D4EDD,
      mysterySymbol: map['mysterySymbol'] ?? '❓',
    );
  }
}

class SpinHistory {
  final String id;
  final String title;
  final String category;
  final String notes;
  final int chaosLevel;
  final int rating;
  final DateTime date;
  final int colorValue;
  final bool doubleTrouble;

  SpinHistory({
    required this.id,
    required this.title,
    required this.category,
    required this.notes,
    required this.chaosLevel,
    required this.rating,
    required this.date,
    required this.colorValue,
    required this.doubleTrouble,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'notes': notes,
        'chaosLevel': chaosLevel,
        'rating': rating,
        'date': date.toIso8601String(),
        'colorValue': colorValue,
        'doubleTrouble': doubleTrouble,
      };

  factory SpinHistory.fromMap(Map<String, dynamic> map) {
    return SpinHistory(
      id: map['id'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: map['title'] ?? '',
      category: map['category'] ?? 'General',
      notes: map['notes'] ?? '',
      chaosLevel: map['chaosLevel'] ?? 5,
      rating: map['rating'] ?? 0,
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      colorValue: map['colorValue'] ?? 0xFF9D4EDD,
      doubleTrouble: map['doubleTrouble'] ?? false,
    );
  }
}

class StorageService {
  static const activitiesKey = 'activities';
  static const historyKey = 'history';
  static const categoriesKey = 'categories';
  static const communitySubmissionsKey = 'community_submissions';

  static Future<List<Thotivity>> loadActivities() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(activitiesKey);

    if (raw == null || raw.isEmpty) {
      return starterActivities();
    }

    return (jsonDecode(raw) as List)
        .map((item) => Thotivity.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveActivities(List<Thotivity> items) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      activitiesKey,
      jsonEncode(items.map((item) => item.toMap()).toList()),
    );
  }

  static Future<List<SpinHistory>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(historyKey);

    if (raw == null || raw.isEmpty) {
      return [];
    }

    return (jsonDecode(raw) as List)
        .map((item) => SpinHistory.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveHistory(List<SpinHistory> items) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      historyKey,
      jsonEncode(items.map((item) => item.toMap()).toList()),
    );
  }

  static List<String> defaultCategories() => [
        'VIDEO CHALLENGE',
        'THOT ADVENTURE',
        'CERTIFIED THOTIVITY',
        'DANCE CHALLENGE',
        'GENERAL THOTIVITIES',
      ];

  static Future<List<String>> loadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(categoriesKey);

    if (raw == null || raw.isEmpty) {
      return defaultCategories();
    }

    final loaded = (jsonDecode(raw) as List)
        .map((item) => item.toString().trim().toUpperCase())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    final merged = [...defaultCategories(), ...loaded].toSet().toList();
    merged.sort();

    return merged;
  }

  static Future<void> saveCategories(List<String> categories) async {
    final prefs = await SharedPreferences.getInstance();

    final cleaned = categories
        .map((item) => item.trim().toUpperCase())
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList();

    cleaned.sort();

    await prefs.setString(categoriesKey, jsonEncode(cleaned));
  }


  static Future<List<CommunitySubmission>> loadCommunitySubmissions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(communitySubmissionsKey);

    if (raw == null || raw.isEmpty) {
      return [];
    }

    return (jsonDecode(raw) as List)
        .map((item) => CommunitySubmission.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<void> saveCommunitySubmissions(List<CommunitySubmission> items) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      communitySubmissionsKey,
      jsonEncode(items.map((item) => item.toMap()).toList()),
    );
  }

  static List<Thotivity> starterActivities() => [
        Thotivity(
          id: '1',
          title: 'Truth or Dare Roulette',
          category: 'GENERAL THOTIVITIES',
          notes: 'Spin again for extra chaos.',
          chaosLevel: 6,
          favorite: false,
          enabledOnWheel: true,
          colorValue: 0xFF9D4EDD,
          mysterySymbol: '❓',
        ),
        Thotivity(
          id: '2',
          title: 'Dance Break Challenge',
          category: 'DANCE CHALLENGE',
          notes: 'Thirty seconds. No hiding.',
          chaosLevel: 7,
          favorite: false,
          enabledOnWheel: true,
          colorValue: 0xFFFF4FD8,
          mysterySymbol: '🔥',
        ),
        Thotivity(
          id: '3',
          title: 'Compliment Battle',
          category: 'THOT ADVENTURE',
          notes: 'Smoothest compliment wins.',
          chaosLevel: 3,
          favorite: false,
          enabledOnWheel: true,
          colorValue: 0xFF6C757D,
          mysterySymbol: '💋',
        ),
        Thotivity(
          id: '4',
          title: 'Mystery Content Prompt',
          category: 'VIDEO CHALLENGE',
          notes: 'Create a quick video from a random prompt.',
          chaosLevel: 5,
          favorite: false,
          enabledOnWheel: true,
          colorValue: 0xFF7B2CBF,
          mysterySymbol: '🎲',
        ),
      ];
}


class SpinPass {
  final String passId;
  final String name;
  final int allowedSpins;
  final int usedSpins;
  final int remainingSpins;
  final String expiresAt;
  final String status;
  final String url;
  final DateTime createdAt;
  final List<Map<String, dynamic>> recentUses;

  SpinPass({
    required this.passId,
    required this.name,
    required this.allowedSpins,
    required this.usedSpins,
    required this.remainingSpins,
    required this.expiresAt,
    required this.status,
    required this.url,
    required this.createdAt,
    required this.recentUses,
  });

  factory SpinPass.fromMap(Map<String, dynamic> map) {
    final id = (map['passId'] ?? '').toString();

    return SpinPass(
      passId: id,
      name: (map['name'] ?? 'Guest Spin Pass').toString(),
      allowedSpins: map['allowedSpins'] ?? 1,
      usedSpins: map['usedSpins'] ?? 0,
      remainingSpins: map['remainingSpins'] ?? 0,
      expiresAt: (map['expiresAt'] ?? '').toString(),
      status: (map['status'] ?? 'active').toString(),
      url: 'https://thotivites247.thot2thoughts.workers.dev/spin.html?pass=$id',
      createdAt: DateTime.tryParse((map['createdAt'] ?? '').toString()) ?? DateTime.now(),
      recentUses: (map['recentUses'] as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item))
          .toList(),
    );
  }
}


class CommunitySubmission {
  final String id;
  final String title;
  final String category;
  final String symbol;
  final int chaosLevel;
  final String source;
  final String sourceHandle;
  final String status;
  final DateTime createdAt;

  CommunitySubmission({
    required this.id,
    required this.title,
    required this.category,
    required this.symbol,
    required this.chaosLevel,
    required this.source,
    required this.sourceHandle,
    required this.status,
    required this.createdAt,
  });

  CommunitySubmission copyWith({
    String? title,
    String? category,
    String? symbol,
    int? chaosLevel,
    String? source,
    String? sourceHandle,
    String? status,
    DateTime? createdAt,
  }) {
    return CommunitySubmission(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      symbol: symbol ?? this.symbol,
      chaosLevel: chaosLevel ?? this.chaosLevel,
      source: source ?? this.source,
      sourceHandle: sourceHandle ?? this.sourceHandle,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'symbol': symbol,
        'chaosLevel': chaosLevel,
        'source': source,
        'sourceHandle': sourceHandle,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CommunitySubmission.fromMap(Map<String, dynamic> map) {
    return CommunitySubmission(
      id: (map['id'] ?? DateTime.now().microsecondsSinceEpoch.toString()).toString(),
      title: (map['title'] ?? '').toString(),
      category: (map['category'] ?? 'GENERAL THOTIVITIES').toString(),
      symbol: (map['symbol'] ?? '❓').toString(),
      chaosLevel: map['chaosLevel'] ?? 5,
      source: (map['source'] ?? 'manual').toString(),
      sourceHandle: (map['sourceHandle'] ?? '').toString(),
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse((map['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final Random random = Random();
  final ScreenshotController screenshotController = ScreenshotController();

  AppTab tab = AppTab.wheel;
  List<Thotivity> activities = [];
  List<SpinHistory> history = [];
  List<String> categories = [];
  List<Thotivity> selectedActivities = [];
  List<SpinPass> spinPasses = [];
  List<CommunitySubmission> communitySubmissions = [];

  int selectedRating = 0;
  bool resultRevealed = false;
  bool spinning = false;
  bool doubleTrouble = false;
  bool soundOn = true;
  ChaosFilter chaosFilter = ChaosFilter.all;
  String categoryFilter = 'ALL CATEGORIES';
  final Set<String> sessionRemovedIds = {};

  late AnimationController spinController;

  List<Thotivity> get wheelActivities => activities.where((item) {
        return item.enabledOnWheel &&
            !sessionRemovedIds.contains(item.id) &&
            chaosFilter.accepts(item.chaosLevel) &&
            (categoryFilter == 'ALL CATEGORIES' || item.category == categoryFilter);
      }).toList();

  @override
  void initState() {
    super.initState();

    spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    loadData();
  }

  @override
  void dispose() {
    spinController.dispose();
    super.dispose();
  }

  Future<void> playSpinFeedback() async {
    if (!soundOn) return;

    await SystemSound.play(SystemSoundType.click);
    await HapticFeedback.mediumImpact();
  }

  Future<void> playRevealFeedback() async {
    if (!soundOn) return;

    await SystemSound.play(SystemSoundType.alert);
    await HapticFeedback.heavyImpact();
  }

  Future<void> loadData() async {
    final loadedActivities = await StorageService.loadActivities();
    final loadedHistory = await StorageService.loadHistory();
    final loadedCategories = await StorageService.loadCategories();
    final loadedCommunitySubmissions = await StorageService.loadCommunitySubmissions();

    setState(() {
      activities = loadedActivities;
      history = loadedHistory;
      categories = loadedCategories;
      communitySubmissions = loadedCommunitySubmissions;
    });

    await StorageService.saveActivities(loadedActivities);
    await StorageService.saveCategories(loadedCategories);
  }

  List<Thotivity> pickWinners() {
    final active = [...wheelActivities];

    if (active.isEmpty) {
      return [];
    }

    active.shuffle(random);

    if (doubleTrouble && active.length >= 2) {
      return active.take(2).toList();
    }

    return [active.first];
  }

  Future<void> spinWheel() async {
    if (wheelActivities.isEmpty || spinning) return;

    await playSpinFeedback();

    setState(() {
      spinning = true;
      selectedActivities = [];
      selectedRating = 0;
      resultRevealed = false;
    });

    await spinController.forward(from: 0);

    final winners = pickWinners();

    setState(() {
      selectedActivities = winners;
      spinning = false;
    });

    await playRevealFeedback();
  }

  Future<void> openStreamerMode() async {
    if (wheelActivities.isEmpty) return;

    final result = await Navigator.push<List<Thotivity>>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => StreamerModeScreen(
          activities: wheelActivities,
          doubleTrouble: doubleTrouble,
          soundOn: soundOn,
        ),
      ),
    );

    if (result == null || result.isEmpty) return;

    setState(() {
      selectedActivities = result;
      selectedRating = 0;
      resultRevealed = false;
      tab = AppTab.wheel;
    });
  }

  Future<void> saveRating(int rating) async {
    if (selectedActivities.isEmpty) return;

    final title = selectedActivities.map((item) => item.title).join(' + ');
    final category = selectedActivities.map((item) => item.category).join(' + ');
    final notes = selectedActivities
        .map((item) => item.notes)
        .where((note) => note.trim().isNotEmpty)
        .join('\n');

    final chaos = selectedActivities
            .map((item) => item.chaosLevel)
            .fold<int>(0, (sum, value) => sum + value) ~/
        selectedActivities.length;

    final item = SpinHistory(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      category: category,
      notes: notes,
      chaosLevel: chaos,
      rating: rating,
      date: DateTime.now(),
      colorValue: selectedActivities.first.colorValue,
      doubleTrouble: selectedActivities.length > 1,
    );

    final updated = [item, ...history];

    setState(() {
      selectedRating = rating;
      history = updated;
    });

    await StorageService.saveHistory(updated);
  }

  Future<void> openImportScreen() async {
    final imported = await Navigator.push<List<Thotivity>>(
      context,
      MaterialPageRoute(
        builder: (_) => ImportXThreadScreen(
          categories: categories,
        ),
      ),
    );

    if (imported == null || imported.isEmpty) return;

    final updated = [...activities, ...imported];
    final updatedCategories = [
      ...categories,
      ...imported.map((item) => item.category),
    ].toSet().toList()
      ..sort();

    setState(() {
      activities = updated;
      categories = updatedCategories;
    });

    await StorageService.saveActivities(updated);
    await StorageService.saveCategories(updatedCategories);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Imported ${imported.length} #thotivities challenge(s).'),
      ),
    );
  }

  Future<void> addOrEditActivity({Thotivity? activity}) async {
    final result = await Navigator.push<Thotivity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityEditorScreen(
          activity: activity,
          categories: categories,
        ),
      ),
    );

    if (result == null) return;

    final updated = [...activities];
    final index = updated.indexWhere((item) => item.id == result.id);

    if (index >= 0) {
      updated[index] = result;
    } else {
      updated.add(result);
    }

    final updatedCategories = [...categories, result.category].toSet().toList()
      ..sort();

    setState(() {
      activities = updated;
      categories = updatedCategories;
    });

    await StorageService.saveActivities(updated);
    await StorageService.saveCategories(updatedCategories);
  }

  Future<void> deleteActivity(Thotivity activity) async {
    final updated = activities.where((item) => item.id != activity.id).toList();

    setState(() => activities = updated);
    await StorageService.saveActivities(updated);
  }

  Future<void> toggleFavorite(Thotivity activity) async {
    final updated = activities.map((item) {
      if (item.id == activity.id) {
        return item.copyWith(favorite: !item.favorite);
      }

      return item;
    }).toList();

    setState(() => activities = updated);
    await StorageService.saveActivities(updated);
  }

  Future<void> toggleWheelEnabled(Thotivity activity) async {
    final updated = activities.map((item) {
      if (item.id == activity.id) {
        return item.copyWith(enabledOnWheel: !item.enabledOnWheel);
      }

      return item;
    }).toList();

    setState(() => activities = updated);
    await StorageService.saveActivities(updated);
  }

  void quickRemoveCurrent() {
    if (selectedActivities.isEmpty) return;

    setState(() {
      for (final activity in selectedActivities) {
        sessionRemovedIds.add(activity.id);
      }

      selectedActivities = [];
      selectedRating = 0;
      resultRevealed = false;
    });
  }

  void resetSessionRemoves() {
    setState(() {
      sessionRemovedIds.clear();
    });
  }

  Future<void> clearHistory() async {
    setState(() => history = []);
    await StorageService.saveHistory([]);
  }

  Future<void> shareResultCard() async {
    if (selectedActivities.isEmpty) return;

    final Uint8List? bytes = await screenshotController.capture();

    if (bytes == null) return;

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/thotivities_result.png');

    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'My Thotivities result',
    );
  }

  Future<void> revealResult() async {
    if (selectedActivities.isEmpty) return;

    setState(() {
      resultRevealed = true;
    });

    await playRevealFeedback();
  }

  String buildXPromptText({
    required String creator,
    required String challenge,
    required String category,
    required String symbol,
  }) {
    final cleanedCreator = creator.trim().isEmpty ? '@Thotivites247' : creator.trim();
    final cleanedChallenge = challenge
        .replaceAll(RegExp(r'https?:\/\/\S+', caseSensitive: false), '')
        .replaceAll(RegExp(r'@\w+'), '')
        .replaceAll(RegExp(r'#thotivities?', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return '$symbol $cleanedChallenge\n\n'
        'Category: $category\n'
        'Submitted by: $cleanedCreator\n\n'
        'Reply with your own challenge using #thotivities\n'
        '#thotivities #Thotivites247';
  }

  Future<void> openXPromptGenerator() async {
    final creatorController = TextEditingController(text: '@Thotivites247');
    final challengeController = TextEditingController();
    String selectedCategory = 'DANCE CHALLENGE';
    String selectedSymbol = '🔥';

    final generated = await showDialog<String>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Generate X Prompt'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: creatorController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Creator / X handle',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: challengeController,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Challenge idea',
                        hintText: 'Example: Create a 15 second dance challenge',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Category',
                      ),
                      items: StorageService.defaultCategories()
                          .map(
                            (category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() => selectedCategory = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedSymbol,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Mystery Symbol',
                      ),
                      items: const ['❓', '🔥', '🎲', '💋', '😈', '🎭', '👑', '⚡', '📸']
                          .map(
                            (symbol) => DropdownMenuItem(
                              value: symbol,
                              child: Text(symbol),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) return;
                        setDialogState(() => selectedSymbol = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final challenge = challengeController.text.trim();

                    if (challenge.isEmpty) return;

                    Navigator.pop(
                      context,
                      buildXPromptText(
                        creator: creatorController.text,
                        challenge: challenge,
                        category: selectedCategory,
                        symbol: selectedSymbol,
                      ),
                    );
                  },
                  child: const Text('Generate'),
                ),
              ],
            );
          },
        );
      },
    );

    creatorController.dispose();
    challengeController.dispose();

    if (generated == null || generated.trim().isEmpty) return;

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('X Prompt Ready'),
          content: SelectableText(generated),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: generated));
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('X prompt copied.')),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
            ),
            FilledButton.icon(
              onPressed: () async {
                await Share.share(generated, subject: 'Thotivites247 X Prompt');
              },
              icon: const Icon(Icons.ios_share),
              label: const Text('Share'),
            ),
          ],
        );
      },
    );
  }
  // ==============================
  // WEBSITE PUBLISH SETTINGS
  // ==============================
  // This endpoint must match your Cloudflare Worker /api/wheel route.
  static const String publishWheelApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/wheel';

  // This must match the Cloudflare Worker secret named PUBLISH_TOKEN.
  // Change this value to your real secret before building the APK.
  static const String publishToken =
      'Thotivites247-purple-wheel-2026-secret';

  Future<void> publishWheelToWebsite() async {
    final activeActivities = activities
        .where((item) => item.enabledOnWheel)
        .map(activityToPublishMap)
        .toList();

    if (activeActivities.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active wheel activities to publish.')),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(publishWheelApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Publish-Token': publishToken,
        },
        body: jsonEncode({
          'activities': activeActivities,
        }),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Published ${activeActivities.length} activities to website.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Publish failed: $error')),
      );
    }
  }

  static const String passCreateApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/create';

  static const String passListApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/list';

  static const String passDeleteApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/pass/delete';

  Future<void> loadSpinPasses() async {
    try {
      final response = await http.get(
        Uri.parse(passListApiUrl),
        headers: {'X-Publish-Token': publishToken},
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      final loaded = (data['passes'] as List? ?? [])
          .map((item) => SpinPass.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      setState(() => spinPasses = loaded);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pass list failed: $error')),
      );
    }
  }

  Future<void> createSpinPass({
    required int spins,
    required String name,
    required DateTime expiresAt,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(passCreateApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Publish-Token': publishToken,
        },
        body: jsonEncode({
          'name': name,
          'allowedSpins': spins,
          'expiresAt': expiresAt.toIso8601String(),
        }),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      final pass = SpinPass.fromMap(Map<String, dynamic>.from(data['pass']));

      setState(() {
        spinPasses = [
          pass,
          ...spinPasses.where((item) => item.passId != pass.passId),
        ];
      });

      await Clipboard.setData(ClipboardData(text: pass.url));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pass created and copied: ${pass.passId}'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Create pass failed: $error')),
      );
    }
  }

  Future<void> deleteSpinPass(SpinPass pass) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Delete Spin Pass?'),
          content: Text(
            'This will permanently remove pass ${pass.passId} from Cloudflare. Anyone with this link will no longer be able to use it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.delete),
              label: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse(passDeleteApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Publish-Token': publishToken,
        },
        body: jsonEncode({
          'passId': pass.passId,
        }),
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      setState(() {
        spinPasses = spinPasses.where((item) => item.passId != pass.passId).toList();
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted pass ${pass.passId}.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete pass failed: $error')),
      );
    }
  }

  Future<void> openCreatePassDialog({int defaultSpins = 1}) async {
    final nameController = TextEditingController(text: 'Guest Spin Pass');
    final customController = TextEditingController(text: defaultSpins.toString());
    int selectedSpins = defaultSpins;
    DateTime expiresAt = DateTime.now().add(const Duration(days: 30));

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create Spin Pass'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Pass Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 2, 4, 8].map((value) {
                        return ChoiceChip(
                          selected: selectedSpins == value,
                          label: Text('$value Spin${value == 1 ? "" : "s"}'),
                          onSelected: (_) {
                            setDialogState(() {
                              selectedSpins = value;
                              customController.text = value.toString();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: customController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Custom Spins',
                      ),
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        if (parsed != null && parsed > 0) {
                          setDialogState(() => selectedSpins = parsed);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Expiration'),
                      subtitle: Text(
                        '${expiresAt.year}-${expiresAt.month.toString().padLeft(2, '0')}-${expiresAt.day.toString().padLeft(2, '0')}',
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: expiresAt,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );

                        if (picked == null) return;

                        setDialogState(() => expiresAt = picked);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context, {
                      'spins': selectedSpins,
                      'name': nameController.text.trim().isEmpty
                          ? 'Guest Spin Pass'
                          : nameController.text.trim(),
                      'expiresAt': expiresAt,
                    });
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    customController.dispose();

    if (result == null) return;

    await createSpinPass(
      spins: result['spins'],
      name: result['name'],
      expiresAt: result['expiresAt'],
    );
  }

  Widget passesTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Spin Pass Manager',
          style: GoogleFonts.creepster(
            fontSize: 36,
            color: const Color(0xFFE0AAFF),
          ),
        ),
        Text(
          'Create temporary website spin links with QR codes.',
          style: TextStyle(color: Colors.grey.shade300),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(onPressed: () => openCreatePassDialog(defaultSpins: 1), child: const Text('1 Spin')),
            FilledButton(onPressed: () => openCreatePassDialog(defaultSpins: 2), child: const Text('2 Spins')),
            FilledButton(onPressed: () => openCreatePassDialog(defaultSpins: 4), child: const Text('4 Spins')),
            FilledButton(onPressed: () => openCreatePassDialog(defaultSpins: 8), child: const Text('8 Spins')),
            OutlinedButton(onPressed: () => openCreatePassDialog(defaultSpins: 10), child: const Text('Custom')),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: loadSpinPasses,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh Pass Dashboard'),
        ),
        const SizedBox(height: 14),
        if (spinPasses.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No passes loaded'),
              subtitle: Text('Create a pass or refresh the dashboard.'),
            ),
          )
        else
          ...spinPasses.map((pass) {
            final expired = pass.expiresAt.isNotEmpty &&
                (DateTime.tryParse(pass.expiresAt)?.isBefore(DateTime.now()) ?? false);
            final active = pass.status == 'active' && pass.remainingSpins > 0 && !expired;

            return Card(
              color: active
                  ? const Color(0xFF9D4EDD).withOpacity(0.16)
                  : Colors.grey.withOpacity(0.12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    ListTile(
                      leading: CircleAvatar(
                        backgroundColor: active ? const Color(0xFF9D4EDD) : Colors.grey,
                        child: Text('${pass.remainingSpins}'),
                      ),
                      title: Text(pass.name),
                      subtitle: Text(
                        'Pass: ${pass.passId}\n'
                        'Remaining: ${pass.remainingSpins}/${pass.allowedSpins}\n'
                        'Expires: ${pass.expiresAt.isEmpty ? "No expiration" : pass.expiresAt.split("T").first}\n'
                        'Status: ${active ? "ACTIVE" : "INACTIVE"}',
                      ),
                      isThreeLine: true,
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: QrImageView(
                        data: pass.url,
                        version: QrVersions.auto,
                        size: 170,
                      ),
                    ),
                    if (pass.recentUses.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Recent Guest Spins',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...pass.recentUses.take(5).map((use) {
                        final symbol = (use['symbol'] ?? '❓').toString();
                        final spinnerName = (use['spinnerName'] ?? 'Someone').toString();
                        final title = (use['title'] ?? 'Mystery Spin Result').toString();
                        final category = (use['category'] ?? 'GENERAL THOTIVITIES').toString();
                        final usedAtRaw = (use['usedAt'] ?? '').toString();
                        final usedAt = DateTime.tryParse(usedAtRaw);
                        final timeLabel = usedAt == null
                            ? ''
                            : '${usedAt.month}/${usedAt.day}/${usedAt.year} ${usedAt.hour.toString().padLeft(2, '0')}:${usedAt.minute.toString().padLeft(2, '0')}';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF09090B).withOpacity(0.65),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFE0AAFF).withOpacity(0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(symbol, style: const TextStyle(fontSize: 28)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$spinnerName spun:',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(title),
                                    Text(
                                      '$category${timeLabel.isEmpty ? "" : " • $timeLabel"}',
                                      style: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: pass.url));
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Pass link copied.')),
                            );
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy'),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            await Share.share(pass.url, subject: 'Thotivites247 Spin Pass');
                          },
                          icon: const Icon(Icons.ios_share),
                          label: const Text('Share'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => deleteSpinPass(pass),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete Pass'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  static const String xImportApiUrl =
      'https://thotivites247-api.thot2thoughts.workers.dev/api/x/import';

  Future<void> syncXSubmissions() async {
    try {
      final response = await http.get(Uri.parse(xImportApiUrl));
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? response.body);
      }

      final imported = (data['challenges'] as List? ?? [])
          .map((item) => CommunitySubmission.fromMap(Map<String, dynamic>.from(item)))
          .where((item) => item.title.trim().isNotEmpty)
          .toList();

      final existingIds = communitySubmissions.map((item) => item.id).toSet();
      final newItems = imported
          .where((item) => !existingIds.contains(item.id))
          .map((item) => item.copyWith(status: 'pending'))
          .toList();

      final updated = [...newItems, ...communitySubmissions];

      setState(() {
        communitySubmissions = updated;
      });

      await StorageService.saveCommunitySubmissions(updated);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Synced ${newItems.length} new X submission(s).')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('X sync failed: $error')),
      );
    }
  }

  Future<void> approveSubmission(CommunitySubmission submission) async {
    final activity = Thotivity(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: submission.title,
      category: submission.category,
      notes: 'Approved from ${submission.sourceHandle.isEmpty ? submission.source : submission.sourceHandle}.',
      chaosLevel: submission.chaosLevel,
      favorite: false,
      enabledOnWheel: true,
      colorValue: const Color(0xFF9D4EDD).value,
      mysterySymbol: submission.symbol,
    );

    final updatedActivities = [activity, ...activities];
    final updatedSubmissions = communitySubmissions
        .map((item) => item.id == submission.id ? item.copyWith(status: 'approved') : item)
        .toList();

    final updatedCategories = [...categories, submission.category].toSet().toList()..sort();

    setState(() {
      activities = updatedActivities;
      communitySubmissions = updatedSubmissions;
      categories = updatedCategories;
    });

    await StorageService.saveActivities(updatedActivities);
    await StorageService.saveCommunitySubmissions(updatedSubmissions);
    await StorageService.saveCategories(updatedCategories);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Submission approved and added to wheel.')),
    );
  }

  Future<void> rejectSubmission(CommunitySubmission submission) async {
    final updatedSubmissions = communitySubmissions
        .map((item) => item.id == submission.id ? item.copyWith(status: 'rejected') : item)
        .toList();

    setState(() {
      communitySubmissions = updatedSubmissions;
    });

    await StorageService.saveCommunitySubmissions(updatedSubmissions);
  }

  Future<void> editSubmission(CommunitySubmission submission) async {
    final tempActivity = Thotivity(
      id: submission.id,
      title: submission.title,
      category: submission.category,
      notes: 'Community submission',
      chaosLevel: submission.chaosLevel,
      favorite: false,
      enabledOnWheel: true,
      colorValue: const Color(0xFF9D4EDD).value,
      mysterySymbol: submission.symbol,
    );

    final edited = await Navigator.push<Thotivity>(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityEditorScreen(
          activity: tempActivity,
          categories: categories,
        ),
      ),
    );

    if (edited == null) return;

    final updatedSubmissions = communitySubmissions.map((item) {
      if (item.id != submission.id) return item;

      return item.copyWith(
        title: edited.title,
        category: edited.category,
        symbol: edited.mysterySymbol,
        chaosLevel: edited.chaosLevel,
      );
    }).toList();

    final updatedCategories = [...categories, edited.category].toSet().toList()..sort();

    setState(() {
      communitySubmissions = updatedSubmissions;
      categories = updatedCategories;
    });

    await StorageService.saveCommunitySubmissions(updatedSubmissions);
    await StorageService.saveCategories(updatedCategories);
  }

  Future<void> approveAndPublishSubmission(CommunitySubmission submission) async {
    await approveSubmission(submission);
    await publishWheelToWebsite();
  }

  Widget communityTab() {
    final pending = communitySubmissions.where((item) => item.status == 'pending').toList();
    final approved = communitySubmissions.where((item) => item.status == 'approved').toList();
    final rejected = communitySubmissions.where((item) => item.status == 'rejected').toList();

    Widget submissionCard(CommunitySubmission item) {
      return Card(
        color: item.status == 'pending'
            ? const Color(0xFF9D4EDD).withOpacity(0.16)
            : Colors.grey.withOpacity(0.12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              ListTile(
                leading: Text(item.symbol, style: const TextStyle(fontSize: 34)),
                title: Text(item.title),
                subtitle: Text(
                  '${item.category} • Chaos ${item.chaosLevel}/10\n'
                  '${item.sourceHandle.isEmpty ? item.source : item.sourceHandle} • ${item.status.toUpperCase()}',
                ),
                isThreeLine: true,
              ),
              if (item.status == 'pending')
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => approveSubmission(item),
                      icon: const Icon(Icons.check),
                      label: const Text('Approve'),
                    ),
                    FilledButton.icon(
                      onPressed: () => approveAndPublishSubmission(item),
                      icon: const Icon(Icons.cloud_upload),
                      label: const Text('Approve + Publish'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => editSubmission(item),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => rejectSubmission(item),
                      icon: const Icon(Icons.close),
                      label: const Text('Reject'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          'Community Queue',
          style: GoogleFonts.creepster(
            fontSize: 36,
            color: const Color(0xFFE0AAFF),
          ),
        ),
        Text(
          'Sync @Thotivites247 X posts using #thotivites, #thotivities, or #thotivity.',
          style: TextStyle(color: Colors.grey.shade300),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: syncXSubmissions,
          icon: const Icon(Icons.sync),
          label: const Text('Sync X Submissions'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: openXPromptGenerator,
          icon: const Icon(Icons.alternate_email),
          label: const Text('Generate X Prompt'),
        ),
        const SizedBox(height: 18),
        Text('Pending Review (${pending.length})', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (pending.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No pending submissions'),
              subtitle: Text('Post on X with #thotivites or tap Sync X Submissions.'),
            ),
          )
        else
          ...pending.map(submissionCard),
        const SizedBox(height: 16),
        ExpansionTile(
          title: Text('Approved (${approved.length})'),
          children: approved.map(submissionCard).toList(),
        ),
        ExpansionTile(
          title: Text('Rejected (${rejected.length})'),
          children: rejected.map(submissionCard).toList(),
        ),
      ],
    );
  }

  Future<void> openGoldenPrizeEditor() async {
    final titleController = TextEditingController(text: 'Golden Prize');
    final descriptionController = TextEditingController();
    final valueController = TextEditingController();
    final claimController = TextEditingController(text: 'Take a screenshot and DM @Thotivites247.');

    final result = await showDialog<Thotivity>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Create Golden Prize'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Prize Name',
                    hintText: 'Example: VIP 8 Spin Pass',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Prize Description',
                    hintText: 'What does the winner get?',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: valueController,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Prize Value',
                    hintText: 'Example: 8 bonus spins or a shoutout',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: claimController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Claim Instructions',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim().isEmpty
                    ? 'Golden Prize'
                    : titleController.text.trim();

                final description = descriptionController.text.trim();
                final value = valueController.text.trim();
                final claim = claimController.text.trim();

                final notes = [
                  'GOLDEN_PRIZE',
                  if (description.isNotEmpty) 'Description: $description',
                  if (value.isNotEmpty) 'Value: $value',
                  if (claim.isNotEmpty) 'Claim: $claim',
                ].join('\\n');

                Navigator.pop(
                  context,
                  Thotivity(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    title: title,
                    category: 'GOLDEN PRIZE',
                    notes: notes,
                    chaosLevel: 10,
                    favorite: true,
                    enabledOnWheel: true,
                    colorValue: const Color(0xFFFFD700).value,
                    mysterySymbol: '🏆',
                  ),
                );
              },
              child: const Text('Create Prize'),
            ),
          ],
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    valueController.dispose();
    claimController.dispose();

    if (result == null) return;

    final updatedCategories = [...categories, 'GOLDEN PRIZE'].toSet().toList()..sort();
    final updatedActivities = [result, ...activities];

    setState(() {
      activities = updatedActivities;
      categories = updatedCategories;
    });

    await StorageService.saveActivities(updatedActivities);
    await StorageService.saveCategories(updatedCategories);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Golden Prize added to the wheel.')),
    );
  }

  Map<String, dynamic> activityToPublishMap(Thotivity item) {
    final isGoldenPrize =
        item.category.toUpperCase() == 'GOLDEN PRIZE' ||
        item.notes.toUpperCase().contains('GOLDEN_PRIZE');

    return {
      'id': item.id,
      'title': item.title,
      'category': item.category,
      'symbol': item.mysterySymbol,
      'chaosLevel': item.chaosLevel,
      'colorValue': item.colorValue,
      'isGoldenPrize': isGoldenPrize,
      'prizeDescription': isGoldenPrize ? item.notes : '',
    };
  }

  Widget buildWheelHeader() {
    return Column(
      children: [
        Text(
          'THOTIVITIES',
          textAlign: TextAlign.center,
          style: GoogleFonts.creepster(
            fontSize: 52,
            color: const Color(0xFFE0AAFF),
            shadows: const [
              Shadow(color: Color(0xFFFF4FD8), blurRadius: 18),
            ],
          ),
        ),
        Text(
          'The Freaky Content Roulette',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: Colors.grey,
            fontSize: 16,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${wheelActivities.length} active • ${sessionRemovedIds.length} temporarily removed',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade400),
        ),
      ],
    );
  }

  Widget buildWheelControls() {
    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: ChaosFilter.values.map((filter) {
            final selected = chaosFilter == filter;

            return ChoiceChip(
              selected: selected,
              label: Text(filter.label),
              onSelected: (_) {
                setState(() {
                  chaosFilter = filter;
                  selectedActivities = [];
                  selectedRating = 0;
                  resultRevealed = false;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: categoryFilter,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Wheel Category',
          ),
          items: ['ALL CATEGORIES', ...categories]
              .toSet()
              .map(
                (category) => DropdownMenuItem(
                  value: category,
                  child: Text(category),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value == null) return;

            setState(() {
              categoryFilter = value;
              selectedActivities = [];
              selectedRating = 0;
              resultRevealed = false;
            });
          },
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          value: doubleTrouble,
          title: const Text('Double Trouble'),
          subtitle: const Text('Spin two activities at once'),
          onChanged: (value) {
            setState(() {
              doubleTrouble = value;
              selectedActivities = [];
              selectedRating = 0;
              resultRevealed = false;
            });
          },
        ),
        SwitchListTile(
          value: soundOn,
          title: const Text('Sound / Haptic Effects'),
          subtitle: const Text('Uses simple system sounds and vibration'),
          onChanged: (value) {
            setState(() => soundOn = value);
          },
        ),
      ],
    );
  }

  Widget wheelTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        buildWheelHeader(),
        const SizedBox(height: 18),
        buildWheelControls(),
        const SizedBox(height: 18),
        Center(
          child: SizedBox(
            width: 310,
            height: 320,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                RotationTransition(
                  turns: Tween<double>(
                    begin: 0,
                    end: 5 + random.nextDouble(),
                  ).animate(
                    CurvedAnimation(
                      parent: spinController,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: SizedBox(
                    width: 290,
                    height: 290,
                    child: CustomPaint(
                      painter: RouletteWheelPainter(activities: wheelActivities),
                      child: Center(
                        child: Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF09090B),
                            border: Border.all(
                              color: const Color(0xFFE0AAFF),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF9D4EDD).withOpacity(0.55),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.casino, size: 42),
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  top: -2,
                  child: RoulettePointer(size: 46),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: spinning || wheelActivities.isEmpty ? null : spinWheel,
          icon: spinning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.play_arrow),
          label: Text(spinning
              ? 'SPINNING...'
              : selectedActivities.isEmpty
                  ? 'SPIN'
                  : 'RESPIN'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: const Color(0xFF9D4EDD),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: wheelActivities.isEmpty ? null : openStreamerMode,
          icon: const Icon(Icons.fullscreen),
          label: const Text('Streamer Mode'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: publishWheelToWebsite,
          icon: const Icon(Icons.cloud_upload),
          label: const Text('Publish Wheel to Website'),
        ),
        const SizedBox(height: 10),
        if (selectedActivities.isNotEmpty)
          OutlinedButton.icon(
            onPressed: shareResultCard,
            icon: const Icon(Icons.ios_share),
            label: const Text('Share Spin'),
          ),
        if (selectedActivities.isNotEmpty)
          OutlinedButton.icon(
            onPressed: quickRemoveCurrent,
            icon: const Icon(Icons.remove_circle_outline),
            label: const Text('Quick Remove From This Session'),
          ),
        if (sessionRemovedIds.isNotEmpty)
          TextButton.icon(
            onPressed: resetSessionRemoves,
            icon: const Icon(Icons.refresh),
            label: const Text('Reset Temporary Removes'),
          ),
        const SizedBox(height: 18),
        if (wheelActivities.isEmpty)
          const Card(
            color: Color(0xFF17171C),
            child: ListTile(
              leading: Icon(Icons.warning_amber),
              title: Text('No activities active on wheel'),
              subtitle: Text(
                'Change the chaos filter, reset temporary removes, or turn activities on in the Activities tab.',
              ),
            ),
          )
        else if (selectedActivities.isEmpty)
          Card(
            color: const Color(0xFF17171C),
            child: ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: const Text('No thotivity selected yet'),
              subtitle: Text(
                'Hit SPIN or open Streamer Mode.',
                style: TextStyle(color: Colors.grey.shade300),
              ),
            ),
          )
        else
          Screenshot(
            controller: screenshotController,
            child: ResultCard(
              activities: selectedActivities,
              rating: selectedRating,
              revealed: resultRevealed,
              onReveal: revealResult,
              onRatingChanged: saveRating,
              onShare: shareResultCard,
            ),
          ),
      ],
    );
  }

  Widget activitiesTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        FilledButton.icon(
          onPressed: () => addOrEditActivity(),
          icon: const Icon(Icons.add),
          label: const Text('Add Thotivity'),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: openGoldenPrizeEditor,
          icon: const Icon(Icons.emoji_events),
          label: const Text('Add Golden Prize'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: openImportScreen,
          icon: const Icon(Icons.tag),
          label: const Text('Import #thotivities Thread/Text'),
        ),
        const SizedBox(height: 12),
        if (activities.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No activities yet'),
              subtitle: Text('Add your first roulette option.'),
            ),
          )
        else
          ...activities.map(
            (activity) => Card(
              color: Color(activity.colorValue).withOpacity(0.18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: Color(activity.colorValue),
                  width: 2,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(activity.colorValue),
                  child: Text('${activity.chaosLevel}'),
                ),
                title: Text(
                  activity.title,
                  style: GoogleFonts.creepster(
                    fontSize: 24,
                    color: const Color(0xFFE0AAFF),
                  ),
                ),
                subtitle: Text(
                  '${activity.mysterySymbol} • ${activity.category} • Chaos ${activity.chaosLevel}/10\n'
                  '${activity.enabledOnWheel ? "ON WHEEL" : "OFF WHEEL"} • '
                  '${activity.notes.isEmpty ? "No notes" : activity.notes}',
                ),
                isThreeLine: true,
                onTap: () => addOrEditActivity(activity: activity),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      tooltip: activity.enabledOnWheel
                          ? 'Remove from wheel'
                          : 'Add to wheel',
                      icon: Icon(
                        activity.enabledOnWheel
                            ? Icons.toggle_on
                            : Icons.toggle_off,
                        color: activity.enabledOnWheel
                            ? Colors.greenAccent
                            : Colors.grey,
                      ),
                      onPressed: () => toggleWheelEnabled(activity),
                    ),
                    IconButton(
                      icon: Icon(
                        activity.favorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: activity.favorite ? Colors.pinkAccent : null,
                      ),
                      onPressed: () => toggleFavorite(activity),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => deleteActivity(activity),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget historyTab() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (history.isNotEmpty)
          OutlinedButton.icon(
            onPressed: clearHistory,
            icon: const Icon(Icons.delete_sweep),
            label: const Text('Clear History'),
          ),
        const SizedBox(height: 12),
        if (history.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No history yet'),
              subtitle: Text('Spin and rate an activity first.'),
            ),
          )
        else
          ...history.map(
            (item) => Card(
              color: Color(item.colorValue).withOpacity(0.18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: Color(item.colorValue),
                  width: 2,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: ratingColor(item.rating),
                  child: Text('${item.rating}'),
                ),
                title: Text(item.title),
                subtitle: Text(
                  '${item.category} • ${item.doubleTrouble ? "Double Trouble" : "Single Spin"}\n'
                  '${eggplants(item.rating)} • ${ratingLabel(item.rating)}',
                ),
                isThreeLine: true,
              ),
            ),
          ),
      ],
    );
  }

  Widget topRatedTab() {
    final rated = [...history]..sort((a, b) => b.rating.compareTo(a.rating));

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (rated.isEmpty)
          const Card(
            child: ListTile(
              title: Text('No ratings yet'),
              subtitle: Text('Rated activities will show up here.'),
            ),
          )
        else
          ...rated.take(20).map(
                (item) => Card(
                  color: Color(item.colorValue).withOpacity(0.18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Color(item.colorValue),
                      width: 2,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: ratingColor(item.rating),
                      child: Text('${item.rating}'),
                    ),
                    title: Text(item.title),
                    subtitle: Text(
                      '${eggplants(item.rating)}\n${ratingLabel(item.rating)}',
                    ),
                    isThreeLine: true,
                  ),
                ),
              ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (tab) {
      AppTab.wheel => wheelTab(),
      AppTab.activities => activitiesTab(),
      AppTab.community => communityTab(),
      AppTab.passes => passesTab(),
      AppTab.history => historyTab(),
      AppTab.topRated => topRatedTab(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Thotivities',
          style: GoogleFonts.creepster(
            fontSize: 32,
            color: const Color(0xFFE0AAFF),
          ),
        ),
        centerTitle: true,
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (index) {
          final nextTab = AppTab.values[index];
          setState(() => tab = nextTab);
          if (nextTab == AppTab.passes) {
            loadSpinPasses();
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.casino), label: 'Wheel'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Activities'),
          NavigationDestination(icon: Icon(Icons.groups), label: 'Community'),
          NavigationDestination(icon: Icon(Icons.confirmation_number), label: 'Passes'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.star), label: 'Top'),
        ],
      ),
    );
  }
}

class StreamerModeScreen extends StatefulWidget {
  final List<Thotivity> activities;
  final bool doubleTrouble;
  final bool soundOn;

  const StreamerModeScreen({
    super.key,
    required this.activities,
    required this.doubleTrouble,
    required this.soundOn,
  });

  @override
  State<StreamerModeScreen> createState() => _StreamerModeScreenState();
}

class _StreamerModeScreenState extends State<StreamerModeScreen>
    with SingleTickerProviderStateMixin {
  final Random random = Random();
  final ScreenshotController screenshotController = ScreenshotController();

  late AnimationController spinController;
  List<Thotivity> winners = [];
  bool spinning = false;
  bool revealed = false;
  bool recording = false;
  String lastRecordingPath = '';

  @override
  void initState() {
    super.initState();

    spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      spin();
    });
  }

  @override
  void dispose() {
    spinController.dispose();
    super.dispose();
  }

  Future<void> playFeedback(bool reveal) async {
    if (!widget.soundOn) return;

    await SystemSound.play(reveal ? SystemSoundType.alert : SystemSoundType.click);
    if (reveal) {
      await HapticFeedback.heavyImpact();
    } else {
      await HapticFeedback.mediumImpact();
    }
  }

  Future<void> spin() async {
    if (spinning || widget.activities.isEmpty) return;

    await playFeedback(false);

    setState(() {
      winners = [];
      spinning = true;
      revealed = false;
    });

    await spinController.forward(from: 0);

    final options = [...widget.activities]..shuffle(random);

    setState(() {
      winners = widget.doubleTrouble && options.length >= 2
          ? options.take(2).toList()
          : [options.first];
      spinning = false;
    });

    await playFeedback(true);
  }

  Future<void> shareReveal() async {
    if (winners.isEmpty) return;

    final Uint8List? bytes = await screenshotController.capture();

    if (bytes == null) return;

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/thotivities_streamer_reveal.png');

    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Thotivities reveal',
    );
  }

  Future<void> startRecording() async {
    try {
      final started = await FlutterScreenRecording.startRecordScreen(
        'thotivities_session_${DateTime.now().millisecondsSinceEpoch}',
        titleNotification: 'Thotivities Recording',
        messageNotification: 'Recording Streamer Mode',
      );

      if (!mounted) return;

      setState(() {
        recording = started;
        lastRecordingPath = '';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            started
                ? 'Recording started. Stop recording when finished.'
                : 'Recording did not start.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recording failed: $error'),
        ),
      );
    }
  }

  Future<void> stopRecording() async {
    try {
      final path = await FlutterScreenRecording.stopRecordScreen;

      if (!mounted) return;

      setState(() {
        recording = false;
        lastRecordingPath = path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            path.trim().isEmpty
                ? 'Recording stopped.'
                : 'Recording saved: $path',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        recording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stop recording failed: $error'),
        ),
      );
    }
  }

  Future<void> toggleRecording() async {
    if (recording) {
      await stopRecording();
    } else {
      await startRecording();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = winners.isEmpty
        ? 'SPINNING...'
        : revealed
            ? winners.map((item) => item.title).join(' + ')
            : winners.map((item) => item.mysterySymbol).join(' + ');

    final color = winners.isEmpty
        ? const Color(0xFF9D4EDD)
        : Color(winners.first.colorValue);

    return Scaffold(
      backgroundColor: const Color(0xFF050507),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      color.withOpacity(0.35),
                      const Color(0xFF050507),
                    ],
                  ),
                ),
              ),
            ),
            Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () async {
                        if (recording) {
                          await stopRecording();
                        }

                        if (!context.mounted) return;

                        Navigator.pop(context, winners);
                      },
                      icon: const Icon(Icons.close),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: toggleRecording,
                      icon: Icon(
                        recording ? Icons.stop_circle : Icons.fiber_manual_record,
                        color: recording ? Colors.redAccent : null,
                      ),
                      label: Text(recording ? 'Stop Rec' : 'Record'),
                    ),
                    TextButton.icon(
                      onPressed: winners.isEmpty || !revealed ? null : shareReveal,
                      icon: const Icon(Icons.ios_share),
                      label: const Text('Share'),
                    ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: Screenshot(
                      controller: screenshotController,
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.all(18),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: const Color(0xFF101014).withOpacity(0.95),
                          border: Border.all(
                            color: color,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withOpacity(0.6),
                              blurRadius: 40,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'THOTIVITIES',
                              style: GoogleFonts.creepster(
                                fontSize: 54,
                                color: const Color(0xFFE0AAFF),
                                shadows: [
                                  Shadow(color: color, blurRadius: 24),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'The Freaky Content Roulette',
                              style: GoogleFonts.inter(
                                letterSpacing: 1.5,
                                color: Colors.grey,
                              ),
                            ),
                            if (recording) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.redAccent),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.fiber_manual_record,
                                      color: Colors.redAccent,
                                      size: 14,
                                    ),
                                    SizedBox(width: 6),
                                    Text('RECORDING'),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 28),
                            SizedBox(
                              width: 270,
                              height: 280,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  RotationTransition(
                                    turns: Tween<double>(
                                      begin: 0,
                                      end: 6 + random.nextDouble(),
                                    ).animate(
                                      CurvedAnimation(
                                        parent: spinController,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ),
                                    child: SizedBox(
                                      width: 250,
                                      height: 250,
                                      child: CustomPaint(
                                        painter: RouletteWheelPainter(
                                          activities: widget.activities,
                                        ),
                                        child: const Center(
                                          child: Icon(Icons.casino, size: 56),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Positioned(
                                    top: 0,
                                    child: RoulettePointer(size: 42),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 30),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 450),
                              child: Text(
                                title,
                                key: ValueKey(title),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.creepster(
                                  fontSize: winners.isEmpty ? 44 : 50,
                                  color: winners.isEmpty
                                      ? Colors.grey
                                      : const Color(0xFFE0AAFF),
                                  shadows: [
                                    Shadow(color: color, blurRadius: 24),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (winners.isNotEmpty)
                              Text(
                                winners
                                    .map((item) =>
                                        '${item.category} • Chaos ${item.chaosLevel}/10')
                                    .join('\n'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 16),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: toggleRecording,
                          icon: Icon(
                            recording ? Icons.stop_circle : Icons.fiber_manual_record,
                            color: recording ? Colors.redAccent : null,
                          ),
                          label: Text(recording ? 'STOP' : 'REC'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: spinning ? null : spin,
                          icon: const Icon(Icons.replay),
                          label: const Text('RESPIN'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: winners.isEmpty
                              ? null
                              : revealed
                                  ? () => Navigator.pop(context, winners)
                                  : () async {
                                      setState(() {
                                        revealed = true;
                                      });
                                      await playFeedback(true);
                                    },
                          icon: Icon(revealed ? Icons.check : Icons.visibility),
                          label: Text(revealed ? 'USE RESULT' : 'REVEAL'),
                        ),
                      ),
                    ],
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

class ImportXThreadScreen extends StatefulWidget {
  final List<String> categories;

  const ImportXThreadScreen({
    super.key,
    required this.categories,
  });

  @override
  State<ImportXThreadScreen> createState() => _ImportXThreadScreenState();
}

class _ImportXThreadScreenState extends State<ImportXThreadScreen> {
  final threadText = TextEditingController();
  final customCategory = TextEditingController();

  late List<String> categoryOptions;
  String selectedCategory = 'VIDEO CHALLENGE';
  String selectedSymbol = '❓';
  Color selectedColor = const Color(0xFF9D4EDD);
  int chaosLevel = 5;

  final List<String> mysterySymbols = const [
    '❓',
    '🔥',
    '🎲',
    '💋',
    '😈',
    '🎭',
    '🃏',
    '❤️',
    '⚡',
    '👑',
    '🌶️',
    '💎',
    '🕶️',
    '🎬',
    '📸',
    '🎰',
  ];

  @override
  void initState() {
    super.initState();

    categoryOptions = [...widget.categories].toSet().toList()..sort();

    if (categoryOptions.isEmpty) {
      categoryOptions = StorageService.defaultCategories();
    }

    if (!categoryOptions.contains(selectedCategory)) {
      selectedCategory = categoryOptions.first;
    }
  }

  @override
  void dispose() {
    threadText.dispose();
    customCategory.dispose();
    super.dispose();
  }

  Future<void> pickColor() async {
    Color tempColor = selectedColor;

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Pick Import Color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: tempColor,
              onColorChanged: (color) {
                tempColor = color;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  selectedColor = tempColor;
                });

                Navigator.pop(context);
              },
              child: const Text('Save Color'),
            ),
          ],
        );
      },
    );
  }

  Future<void> addCustomCategory() async {
    customCategory.clear();

    final value = await showDialog<String>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Add Custom Category'),
          content: TextField(
            controller: customCategory,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Category Name',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, customCategory.text.trim().toUpperCase());
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (value == null || value.trim().isEmpty) return;

    setState(() {
      if (!categoryOptions.contains(value)) {
        categoryOptions.add(value);
        categoryOptions.sort();
      }

      selectedCategory = value;
    });
  }

  String cleanThotivityLine(String line) {
    var cleaned = line.trim();

    cleaned = cleaned.replaceAll(RegExp(r'https?:\/\/\S+'), '');
    cleaned = cleaned.replaceAll(RegExp(r'@\w+'), '');
    cleaned = cleaned.replaceAll(RegExp(r'#thotivities?', caseSensitive: false), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\d+[\).:-]\s*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    return cleaned;
  }

  List<String> extractChallenges() {
    final lines = threadText.text.split('\n');
    final results = <String>[];

    for (final line in lines) {
      if (!RegExp(r'#thotivities?', caseSensitive: false).hasMatch(line)) continue;

      final cleaned = cleanThotivityLine(line);

      if (cleaned.isNotEmpty) {
        results.add(cleaned);
      }
    }

    return results.toSet().toList();
  }

  void importChallenges() {
    final challenges = extractChallenges();

    if (challenges.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No #thotivities challenges found.'),
        ),
      );

      return;
    }

    final imported = challenges.map((challenge) {
      return Thotivity(
        id: '${DateTime.now().microsecondsSinceEpoch}_${challenges.indexOf(challenge)}',
        title: challenge,
        category: selectedCategory,
        notes: 'Imported from #thotivities thread/text.',
        chaosLevel: chaosLevel,
        favorite: false,
        enabledOnWheel: true,
        colorValue: selectedColor.value,
        mysterySymbol: selectedSymbol,
      );
    }).toList();

    Navigator.pop(context, imported);
  }

  @override
  Widget build(BuildContext context) {
    final preview = extractChallenges();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import #thotivities'),
        actions: [
          IconButton(
            onPressed: importChallenges,
            icon: const Icon(Icons.download),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Paste an X thread, post list, or notes. Each line with #thotivities becomes a new wheel activity.',
            style: TextStyle(color: Colors.grey.shade300),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: threadText,
            minLines: 8,
            maxLines: 14,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Paste #thotivities text',
              hintText:
                  '#thotivities Make a 15 second mystery video\n#thotivities Do a dance challenge',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: categoryOptions.contains(selectedCategory)
                ? selectedCategory
                : categoryOptions.first,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Import Category',
            ),
            items: categoryOptions
                .map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedCategory = value;
              });
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: addCustomCategory,
            icon: const Icon(Icons.add),
            label: const Text('Add Custom Category'),
          ),
          const SizedBox(height: 12),
          Card(
            color: selectedColor.withOpacity(0.18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: selectedColor, width: 2),
            ),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: selectedColor),
              title: const Text('Imported Activity Color'),
              subtitle: const Text('Used for all imported challenges'),
              trailing: const Icon(Icons.color_lens),
              onTap: pickColor,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Mystery Symbol',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: mysterySymbols.map((symbol) {
              return ChoiceChip(
                selected: selectedSymbol == symbol,
                label: Text(symbol, style: const TextStyle(fontSize: 22)),
                onSelected: (_) {
                  setState(() {
                    selectedSymbol = symbol;
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text('Chaos Level: $chaosLevel / 10'),
          Slider(
            value: chaosLevel.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$chaosLevel',
            activeColor: chaosColor(chaosLevel),
            onChanged: (value) {
              setState(() {
                chaosLevel = value.round();
              });
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: importChallenges,
            icon: const Icon(Icons.download),
            label: Text('Import ${preview.length} Challenge(s)'),
          ),
          const SizedBox(height: 16),
          Text(
            'Preview',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (preview.isEmpty)
            const Card(
              child: ListTile(
                title: Text('No #thotivities lines found yet'),
                subtitle: Text('Paste text that includes #thotivities.'),
              ),
            )
          else
            ...preview.map(
              (challenge) => Card(
                child: ListTile(
                  leading: Text(
                    selectedSymbol,
                    style: const TextStyle(fontSize: 26),
                  ),
                  title: Text(challenge),
                  subtitle: Text(selectedCategory),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ActivityEditorScreen extends StatefulWidget {
  final Thotivity? activity;
  final List<String> categories;

  const ActivityEditorScreen({
    super.key,
    this.activity,
    required this.categories,
  });

  @override
  State<ActivityEditorScreen> createState() => _ActivityEditorScreenState();
}

class _ActivityEditorScreenState extends State<ActivityEditorScreen> {
  final title = TextEditingController();
  final customCategory = TextEditingController();
  final notes = TextEditingController();

  late List<String> categoryOptions;
  String selectedCategory = 'GENERAL THOTIVITIES';

  int chaosLevel = 5;
  bool enabledOnWheel = true;
  Color selectedColor = const Color(0xFF9D4EDD);
  String selectedSymbol = '❓';

  final List<String> mysterySymbols = const [
    '❓', '🔥', '🎲', '💋', '😈', '🎭', '🃏', '❤️',
    '⚡', '👑', '🌶️', '💎', '🕶️', '🎬', '📸', '🎰',
  ];

  @override
  void initState() {
    super.initState();

    final item = widget.activity;

    categoryOptions = [...widget.categories].toSet().toList()..sort();
    if (categoryOptions.isEmpty) {
      categoryOptions = StorageService.defaultCategories();
    }

    title.text = item?.title ?? '';
    selectedCategory = item?.category ?? 'GENERAL THOTIVITIES';
    if (!categoryOptions.contains(selectedCategory)) {
      categoryOptions.add(selectedCategory);
      categoryOptions.sort();
    }
    notes.text = item?.notes ?? '';
    chaosLevel = item?.chaosLevel ?? 5;
    enabledOnWheel = item?.enabledOnWheel ?? true;
    selectedColor = Color(item?.colorValue ?? 0xFF9D4EDD);
    selectedSymbol = item?.mysterySymbol ?? '❓';
  }

  @override
  void dispose() {
    title.dispose();
    customCategory.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> addCustomCategory() async {
    customCategory.clear();

    final value = await showDialog<String>(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Add Custom Category'),
          content: TextField(
            controller: customCategory,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Category Name',
              hintText: 'Example: LATE NIGHT CHALLENGE',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context, customCategory.text.trim().toUpperCase());
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (value == null || value.trim().isEmpty) return;

    setState(() {
      if (!categoryOptions.contains(value)) {
        categoryOptions.add(value);
        categoryOptions.sort();
      }

      selectedCategory = value;
    });
  }

  Future<void> pickActivityColor() async {
    Color tempColor = selectedColor;

    await showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text('Pick Activity Color'),
          content: SingleChildScrollView(
            child: ColorPicker(
              pickerColor: tempColor,
              onColorChanged: (color) {
                tempColor = color;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  selectedColor = tempColor;
                });

                Navigator.pop(context);
              },
              child: const Text('Save Color'),
            ),
          ],
        );
      },
    );
  }

  void save() {
    final value = title.text.trim();

    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity title required.')),
      );
      return;
    }

    final existing = widget.activity;

    final activity = Thotivity(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: value,
      category: selectedCategory,
      notes: notes.text.trim(),
      chaosLevel: chaosLevel,
      favorite: existing?.favorite ?? false,
      enabledOnWheel: enabledOnWheel,
      colorValue: selectedColor.value,
      mysterySymbol: selectedSymbol,
    );

    Navigator.pop(context, activity);
  }

  Widget field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          labelText: label,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.activity != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Edit Thotivity' : 'Add Thotivity'),
        actions: [
          IconButton(onPressed: save, icon: const Icon(Icons.save)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          field(title, 'Activity Title'),
          DropdownButtonFormField<String>(
            value: categoryOptions.contains(selectedCategory)
                ? selectedCategory
                : categoryOptions.first,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Category',
            ),
            items: categoryOptions
                .map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                selectedCategory = value;
              });
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: addCustomCategory,
            icon: const Icon(Icons.add),
            label: const Text('Add Custom Category'),
          ),
          const SizedBox(height: 12),
          field(notes, 'Notes', maxLines: 3),
          Card(
            color: selectedColor.withOpacity(0.18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: selectedColor,
                width: 2,
              ),
            ),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: selectedColor),
              title: const Text('Activity Color'),
              subtitle: const Text('This color appears on the wheel'),
              trailing: const Icon(Icons.color_lens),
              onTap: pickActivityColor,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: selectedColor.withOpacity(0.12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mystery Symbol',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: mysterySymbols.map((symbol) {
                      final selected = selectedSymbol == symbol;

                      return ChoiceChip(
                        selected: selected,
                        label: Text(symbol, style: const TextStyle(fontSize: 22)),
                        onSelected: (_) {
                          setState(() {
                            selectedSymbol = symbol;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            value: enabledOnWheel,
            title: const Text('Add to Roulette Wheel'),
            subtitle: Text(
              enabledOnWheel
                  ? 'This activity can be selected when spinning.'
                  : 'This activity is saved but will not appear on the wheel.',
            ),
            onChanged: (value) {
              setState(() {
                enabledOnWheel = value;
              });
            },
          ),
          const SizedBox(height: 8),
          Text('Chaos Level: $chaosLevel / 10'),
          Slider(
            value: chaosLevel.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$chaosLevel',
            activeColor: chaosColor(chaosLevel),
            onChanged: (value) {
              setState(() => chaosLevel = value.round());
            },
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: save,
            icon: const Icon(Icons.save),
            label: const Text('Save Thotivity'),
          ),
        ],
      ),
    );
  }
}

class ResultCard extends StatelessWidget {
  final List<Thotivity> activities;
  final int rating;
  final bool revealed;
  final Future<void> Function() onReveal;
  final void Function(int rating) onRatingChanged;
  final VoidCallback onShare;

  const ResultCard({
    super.key,
    required this.activities,
    required this.rating,
    required this.revealed,
    required this.onReveal,
    required this.onRatingChanged,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    final activityColor = Color(activities.first.colorValue);
    final symbolTitle = activities.map((item) => item.mysterySymbol).join(' + ');
    final title = activities.map((item) => item.title).join(' + ');
    final details = activities
        .map((item) => '${item.category} • Chaos ${item.chaosLevel}/10')
        .join('\n');

    return Card(
      color: activityColor.withOpacity(0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: activityColor, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              activities.length > 1 ? 'DOUBLE TROUBLE MYSTERY' : 'MYSTERY RESULT',
              style: TextStyle(letterSpacing: 2, color: Colors.grey.shade300),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              child: revealed
                  ? Text(
                      title,
                      key: const ValueKey('revealed-title'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.creepster(
                        fontSize: 36,
                        color: const Color(0xFFE0AAFF),
                        shadows: [Shadow(color: activityColor, blurRadius: 14)],
                      ),
                    )
                  : Text(
                      symbolTitle,
                      key: const ValueKey('hidden-symbols'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 72,
                        shadows: [Shadow(color: activityColor, blurRadius: 18)],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            if (!revealed) ...[
              Text(
                'You landed on a mystery symbol. Tap reveal to show the activity.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade300),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onReveal,
                icon: const Icon(Icons.visibility),
                label: const Text('REVEAL'),
                style: FilledButton.styleFrom(backgroundColor: activityColor),
              ),
            ] else ...[
              Text(details, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              const Text('Rate the aftermath'),
              Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(10, (index) {
                  final value = index + 1;
                  final selected = value <= rating;
                  return IconButton(
                    onPressed: () => onRatingChanged(value),
                    icon: Text('🍆', style: TextStyle(fontSize: selected ? 28 : 22)),
                  );
                }),
              ),
              if (rating > 0) ...[
                Text(
                  ratingLabel(rating),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.creepster(fontSize: 28, color: ratingColor(rating)),
                ),
                const SizedBox(height: 8),
                Text(eggplants(rating), style: const TextStyle(fontSize: 22)),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onShare,
                icon: const Icon(Icons.ios_share),
                label: const Text('Share Result'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RoulettePointer extends StatelessWidget {
  final double size;

  const RoulettePointer({
    super.key,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: RoulettePointerPainter(),
    );
  }
}

class RoulettePointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFF4FD8).withOpacity(0.38)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFF4FD8),
          Color(0xFFE0AAFF),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Colors.white.withOpacity(0.85);

    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(size.width * 0.12, size.height * 0.18)
      ..quadraticBezierTo(
        size.width / 2,
        -size.height * 0.08,
        size.width * 0.88,
        size.height * 0.18,
      )
      ..close();

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, strokePaint);

    final heartPainter = TextPainter(
      text: const TextSpan(
        text: '♡',
        style: TextStyle(
          fontSize: 18,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    heartPainter.paint(
      canvas,
      Offset(
        size.width / 2 - heartPainter.width / 2,
        size.height * 0.19,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant RoulettePointerPainter oldDelegate) => false;
}

class RouletteWheelPainter extends CustomPainter {
  final List<Thotivity> activities;

  RouletteWheelPainter({
    required this.activities,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = min(size.width, size.height) / 2;
    final paint = Paint()..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFFE0AAFF);

    if (activities.isEmpty) {
      paint.color = const Color(0xFF2B2B2B);
      canvas.drawCircle(center, radius, paint);
      canvas.drawCircle(center, radius, borderPaint);
      return;
    }

    final sweep = (2 * pi) / activities.length;

    for (var i = 0; i < activities.length; i++) {
      paint.color = Color(activities[i].colorValue);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        sweep,
        true,
        paint,
      );

      final symbol = activities[i].mysterySymbol;
      final angle = i * sweep + sweep / 2;
      final textRadius = radius * 0.62;
      final textOffset = Offset(
        center.dx + cos(angle) * textRadius,
        center.dy + sin(angle) * textRadius,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: symbol,
          style: const TextStyle(
            fontSize: 28,
            shadows: [Shadow(color: Colors.black, blurRadius: 8)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        textOffset - Offset(textPainter.width / 2, textPainter.height / 2),
      );
    }

    canvas.drawCircle(center, radius, borderPaint);

  }

  @override
  bool shouldRepaint(covariant RouletteWheelPainter oldDelegate) {
    return oldDelegate.activities != activities;
  }
}

Color chaosColor(int value) {
  if (value <= 3) return Colors.grey;
  if (value <= 6) return const Color(0xFF9D4EDD);
  if (value <= 8) return Colors.pinkAccent;
  return Colors.redAccent;
}

Color ratingColor(int value) {
  if (value <= 3) return Colors.grey;
  if (value <= 6) return const Color(0xFF9D4EDD);
  if (value <= 8) return Colors.pinkAccent;
  return Colors.greenAccent;
}

String eggplants(int value) {
  if (value <= 0) return '';
  return List.generate(value, (_) => '🍆').join();
}

String ratingLabel(int value) {
  switch (value) {
    case 1:
      return 'Sucks Dino Dick';
    case 2:
      return 'Booty Cheeks';
    case 3:
      return 'Kinda Mid';
    case 4:
      return 'Warm Up';
    case 5:
      return 'Decent';
    case 6:
      return 'Spicy';
    case 7:
      return 'Dangerously Fun';
    case 8:
      return 'Elite Chaos';
    case 9:
      return 'Legendary';
    case 10:
      return 'Certified Thotivity';
    default:
      return 'Unrated';
  }
}
