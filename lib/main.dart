import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const appVersion = '1.1.0';
const allowedExt = ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac', 'mp4', 'mkv', 'jpg', 'jpeg', 'png'];
const demoLat = 11.939;
const demoLng = 79.492;

String fmt(Duration d) =>
    '${d.inMinutes.remainder(60).toString().padLeft(2, '0')}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

String genAiraId() => 'AIRA-${100000 + math.Random().nextInt(900000)}';

String genUsername() {
  const c = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final r = math.Random();
  return 'aira${List.generate(3, (_) => c[r.nextInt(c.length)]).join()}';
}

double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const R = 6371.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLng = (lng2 - lng1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return R * c;
}

bool versionGreater(String a, String b) {
  final pa = a.split('.').map(int.tryParse).toList();
  final pb = b.split('.').map(int.tryParse).toList();
  final len = math.max(pa.length, pb.length);
  for (int i = 0; i < len; i++) {
    final av = i < pa.length ? (pa[i] ?? 0) : 0;
    final bv = i < pb.length ? (pb[i] ?? 0) : 0;
    if (av > bv) return true;
    if (av < bv) return false;
  }
  return false;
}

class Song {
  final String title, artist, path;
  Song(this.title, {this.artist = 'Aira Music', required this.path});
}

class Cfg {
  String lang = 'tanglish', theme = 'light';
  int accent = 4;
  bool wave = true, sleepDetector = false;
  double waveSpeed = 1.0, cacheMB = 142.5, ampBoost = 1.0;
  bool btOn = true, btAutoConnect = true;
  String btCodec = 'AAC', pairedDevice = '';
  bool syncActive = false;
  String name = '', email = '', uid = '', username = '', airaId = '';
  bool loggedIn = false, premium = false, isAdmin = false;
  bool ghostMode = false, anonymousMode = false;
  String latestVersion = appVersion, updateUrl = '', updateNotes = '';
  bool hasUpdate = false;
}

class Pal {
  final String theme;
  final int accent;
  Pal(this.theme, this.accent);
  bool get dark => theme != 'light';
  Color get bg => theme == 'light' ? const Color(0xFFF6F5FA) : (theme == 'amoled' ? Colors.black : const Color(0xFF0E0C13));
  Color get card => theme == 'light'
      ? Colors.white.withOpacity(0.86)
      : (theme == 'amoled' ? const Color(0xFF161616).withOpacity(0.92) : const Color(0xFF1B1626).withOpacity(0.85));
  Color get art => theme == 'light' ? const Color(0xFFEDE7F6) : const Color(0xFF2B2040);
  Color get text => dark ? Colors.white : const Color(0xFF1A1325);
  Color get sub => dark ? Colors.white60 : Colors.black54;
  Color get acc => const [Color(0xFFB388FF), Color(0xFF38BDF8), Color(0xFFFB923C), Color(0xFF34D399), Color(0xFFF43F5E)][accent % 5];
  Color get deep => const [Color(0xFF7C3AED), Color(0xFF0284C7), Color(0xFFEA580C), Color(0xFF059669), Color(0xFFE11D48)][accent % 5];
  LinearGradient get grad => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [deep, acc]);
}

// ══════════════════════════════════════════════════════════════
// MAIN
// ══════════════════════════════════════════════════════════════
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.example.aira_music.audio',
    androidNotificationChannelName: 'Aira Music Playback',
    androidNotificationOngoing: true,
  );
  runApp(const AiraApp());
}

class AiraApp extends StatefulWidget {
  const AiraApp({super.key});
  @override
  State<AiraApp> createState() => _AiraAppState();
}

class _AiraAppState extends State<AiraApp> {
  final cfg = Cfg();
  bool showIntro = true;
  void refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final p = Pal(cfg.theme, cfg.accent);
    return MaterialApp(
      title: 'Aira Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: p.dark ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: p.deep,
          brightness: p.dark ? Brightness.dark : Brightness.light,
          surface: p.bg,
        ),
        scaffoldBackgroundColor: p.bg,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: showIntro
            ? AiraIntroScreen(
                key: const ValueKey('intro'),
                onDone: () => setState(() => showIntro = false),
              )
            : Shell(
                key: const ValueKey('shell'),
                cfg: cfg,
                onUpdate: refresh,
              ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// INTRO
// ══════════════════════════════════════════════════════════════
class AiraIntroScreen extends StatefulWidget {
  final VoidCallback onDone;
  const AiraIntroScreen({super.key, required this.onDone});
  @override
  State<AiraIntroScreen> createState() => _AiraIntroScreenState();
}

class _AiraIntroScreenState extends State<AiraIntroScreen> with TickerProviderStateMixin {
  late final AnimationController _logoCtrl, _waveCtrl, _creditCtrl;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _logoCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    _creditCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) _creditCtrl.forward();
    });
    _timer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _logoCtrl.dispose();
    _waveCtrl.dispose();
    _creditCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const deep = Color(0xFF7C3AED);
    const acc = Color(0xFFF43F5E);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF140B24), Color(0xFF0E0C13), Color(0xFF2A0E1D)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, __) => CustomPaint(
                painter: _IntroWavePainter(t: _waveCtrl.value, accent: deep),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton(
                  onPressed: widget.onDone,
                  child: const Text(
                    'Skip →',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _logoCtrl,
                  builder: (_, __) {
                    final v = Curves.elasticOut.transform(_logoCtrl.value.clamp(0.0, 1.0));
                    final pulse = 0.5 + 0.5 * math.sin(_logoCtrl.value * math.pi * 3);
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 150 + pulse * 30,
                          height: 150 + pulse * 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: deep.withOpacity(0.25), width: 2),
                          ),
                        ),
                        Container(
                          width: 120 + pulse * 15,
                          height: 120 + pulse * 15,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: acc.withOpacity(0.4), blurRadius: 40, spreadRadius: 8)],
                          ),
                        ),
                        Transform.scale(
                          scale: 0.4 + 0.6 * v,
                          child: Container(
                            width: 92,
                            height: 92,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [deep, acc]),
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [BoxShadow(color: deep.withOpacity(0.6), blurRadius: 24, offset: const Offset(0, 8))],
                            ),
                            child: const Stack(
                              alignment: Alignment.center,
                              children: [
                                Text('A', style: TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w900, height: 1)),
                                Positioned(right: 12, bottom: 12, child: Icon(Icons.music_note, color: Colors.white70, size: 28)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 26),
                FadeTransition(
                  opacity: CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.4, 1.0, curve: Curves.easeOut)),
                  child: const Text(
                    'Aira Music',
                    style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                ),
                const SizedBox(height: 10),
                FadeTransition(
                  opacity: _creditCtrl,
                  child: SlideTransition(
                    position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _creditCtrl, curve: Curves.easeOut)),
                    child: Column(
                      children: [
                        const Text('by', style: TextStyle(color: Colors.white38, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w300)),
                        const SizedBox(height: 2),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFFFD700), Color(0xFFFFA500), Color(0xFFFFD700)],
                            stops: [0.0, 0.5, 1.0],
                          ).createShader(bounds),
                          child: const Text(
                            'Abishkuna',
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 3.5, height: 1.1),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 60,
                          height: 2,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Colors.transparent, Color(0xFFFFD700), Colors.transparent]),
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: [BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.6), blurRadius: 8)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FadeTransition(
                  opacity: CurvedAnimation(parent: _creditCtrl, curve: const Interval(0.5, 1.0, curve: Curves.easeOut)),
                  child: const Text('Your Music, Your Way 🎵', style: TextStyle(color: Colors.white60, fontSize: 12.5, letterSpacing: 0.8)),
                ),
              ],
            ),
          ),
          Positioned(
            left: 60,
            right: 60,
            bottom: 70,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedBuilder(
                    animation: _logoCtrl,
                    builder: (_, __) => LinearProgressIndicator(
                      value: _logoCtrl.value,
                      minHeight: 4,
                      backgroundColor: Colors.white12,
                      color: acc,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Loading your library...', style: TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntroWavePainter extends CustomPainter {
  final double t;
  final Color accent;
  _IntroWavePainter({required this.t, required this.accent});
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final orbX = w * (0.5 + 0.35 * math.sin(t * 2 * math.pi));
    final orbY = h * (0.4 + 0.15 * math.cos(t * 2 * math.pi));
    final orb = Paint()
      ..shader = RadialGradient(colors: [accent.withOpacity(0.35), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(orbX, orbY), radius: w * 0.7));
    canvas.drawCircle(Offset(orbX, orbY), w * 0.7, orb);
    for (int i = 0; i < 3; i++) {
      final phase = t * 2 * math.pi + i * 1.4;
      final baseY = h * (0.68 + i * 0.08);
      final amp = 20.0 + i * 12.0;
      final path = Path()..moveTo(0, h);
      for (double x = 0; x <= w; x += 14) {
        final y = baseY + math.sin((x / w) * 2 * math.pi * (1.1 + i * 0.3) + phase) * amp;
        path.lineTo(x, y);
      }
      path.lineTo(w, h);
      path.close();
      final paint = Paint()
        ..shader = LinearGradient(colors: [accent.withOpacity(0.14 - i * 0.03), const Color(0xFFF43F5E).withOpacity(0.05)])
            .createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawPath(path, paint);
    }
  }
  @override
  bool shouldRepaint(covariant _IntroWavePainter old) => true;
}

// ══════════════════════════════════════════════════════════════
// SHELL
// ══════════════════════════════════════════════════════════════
class Shell extends StatefulWidget {
  final Cfg cfg;
  final VoidCallback onUpdate;
  const Shell({super.key, required this.cfg, required this.onUpdate});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final player = AudioPlayer();
  final posNotifier = ValueNotifier<Duration>(Duration.zero);
  final searchCtrl = TextEditingController();

  List<Song> songs = [];
  Map<String, List<String>> playlists = {};
  Song? current;
  bool playing = false, shuffle = false;
  int repeatMode = 0, tab = 0, sleepMin = 0;
  CancelToken? cancelToken;
  double? progress;
  Timer? sleepTimer;
  String _dismissedUpdateVersion = '';

  Cfg get cfg => widget.cfg;
  Pal get p => Pal(cfg.theme, cfg.accent);

  @override
  void initState() {
    super.initState();
    _initPlayer();
    _initFirebase();
    _loadFiles();
  }

  void _initPlayer() {
    player.positionStream.listen((d) => posNotifier.value = d);
    player.playingStream.listen((v) {
      if (mounted) setState(() => playing = v);
    });
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed && sleepMin == -1) {
        player.pause();
        if (mounted) setState(() => sleepMin = 0);
      }
    });
    player.currentIndexStream.listen((idx) {
      if (idx == null) return;
      final seq = player.sequence;
      if (seq == null || idx < 0 || idx >= seq.length) return;
      final tag = seq[idx].tag;
      if (tag is MediaItem) {
        final songPath = tag.id;
        for (final s in songs) {
          if (s.path == songPath && current?.path != s.path) {
            setState(() => current = s);
            _publishLive(s);
            break;
          }
        }
      }
    });
  }

  Future<void> _initFirebase() async {
    try {
      var user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        final cred = await FirebaseAuth.instance.signInAnonymously();
        user = cred.user;
      }
      if (user == null) return;
      cfg.uid = user.uid;

      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final d = doc.data()!;
        cfg.name = (d['name'] ?? '').toString();
        cfg.username = (d['username'] ?? '').toString();
        cfg.airaId = (d['airaId'] ?? '').toString();
        cfg.email = (d['email'] ?? '').toString();
        cfg.premium = d['premium'] == true;
        cfg.loggedIn = cfg.username.isNotEmpty && cfg.email.isNotEmpty;
      }

      try {
        final adminDoc = await FirebaseFirestore.instance.collection('admins').doc(user.uid).get();
        cfg.isAdmin = adminDoc.exists;
      } catch (_) {
        cfg.isAdmin = false;
      }

      await _loadPlaylistsCloud();
      await _checkUpdateCloud();

      widget.onUpdate();
      setState(() {});

      if (cfg.hasUpdate && cfg.latestVersion != _dismissedUpdateVersion) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (mounted) _showUpdateDialog();
        });
      }
    } catch (e) {
      debugPrint('Firebase init: $e');
    }
  }

  Future<void> _loadPlaylistsCloud() async {
    if (cfg.uid.isEmpty) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(cfg.uid)
          .collection('playlists')
          .get();
      if (snap.docs.isNotEmpty) {
        final map = <String, List<String>>{};
        for (final d in snap.docs) {
          map[d.id] = List<String>.from((d.data()['songs'] as List?) ?? []);
        }
        setState(() => playlists = map);
      } else if (playlists.isEmpty) {
        setState(() => playlists = {'Favorites': [], 'Chill Vibes': []});
      }
    } catch (_) {}
  }

  Future<void> _saveAllPlaylists() async {
    if (cfg.uid.isEmpty) return;
    try {
      final ref = FirebaseFirestore.instance.collection('users').doc(cfg.uid).collection('playlists');
      for (final e in playlists.entries) {
        await ref.doc(e.key).set({
          'name': e.key,
          'songs': e.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {}
  }

  Future<void> _checkUpdateCloud() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('meta').doc('update').get();
      if (doc.exists) {
        final d = doc.data()!;
        cfg.latestVersion = (d['version'] ?? appVersion).toString();
        cfg.updateUrl = (d['apkUrl'] ?? '').toString();
        cfg.updateNotes = (d['notes'] ?? '').toString();
        cfg.hasUpdate = versionGreater(cfg.latestVersion, appVersion) && cfg.updateUrl.isNotEmpty;
      } else {
        cfg.hasUpdate = false;
      }
    } catch (_) {
      cfg.hasUpdate = false;
    }
  }

  void _showUpdateDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.system_update, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Update Available!', style: TextStyle(color: p.text, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('v$appVersion → v${cfg.latestVersion}', style: TextStyle(color: p.acc, fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            if (cfg.updateNotes.isNotEmpty)
              Text(cfg.updateNotes, style: TextStyle(color: p.sub, fontSize: 13, height: 1.4)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _dismissedUpdateVersion = cfg.latestVersion;
              Navigator.pop(ctx);
            },
            child: Text('Later', style: TextStyle(color: p.sub)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.deep, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(ctx);
              final uri = Uri.tryParse(cfg.updateUrl);
              if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    );
  }

  Future<void> _publishLive(Song s) async {
    if (cfg.uid.isEmpty) return;
    if (cfg.ghostMode) {
      try {
        await FirebaseFirestore.instance.collection('live_listeners').doc(cfg.uid).delete();
      } catch (_) {}
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('live_listeners').doc(cfg.uid).set({
        'username': cfg.username.isEmpty ? 'Guest' : cfg.username,
        'song': s.title,
        'artist': s.artist,
        'anonymous': cfg.anonymousMode,
        'ghost': false,
        'lat': demoLat,
        'lng': demoLng,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<Directory> _savedFolder() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/saved').create(recursive: true);
  }

  Future<Uri> _defaultCoverUri() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/aira_cover.png');
    if (await file.exists()) return Uri.file(file.path);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = 512.0;
    final rect = Rect.fromLTWH(0, 0, size, size);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7C3AED), Color(0xFFF43F5E)],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
    final tp = TextPainter(
      text: const TextSpan(
        text: 'A',
        style: TextStyle(color: Colors.white, fontSize: 260, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size - tp.width) / 2, (size - tp.height) / 2));
    final img = await recorder.endRecording().toImage(512, 512);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    return Uri.file(file.path);
  }

  Future<void> _loadFiles() async {
    try {
      final dir = await _savedFolder();
      final files = dir.listSync().whereType<File>().where((f) {
        final ext = f.path.split('.').last.toLowerCase();
        return !f.path.endsWith('.part') && allowedExt.contains(ext);
      }).toList();
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      final list = <Song>[];
      for (final f in files) {
        final name = f.uri.pathSegments.last;
        final dot = name.lastIndexOf('.');
        final title = dot > 0 ? name.substring(0, dot) : name;
        list.add(Song(title, artist: 'Local', path: f.path));
      }
      setState(() => songs = list);
    } catch (_) {}
  }

  bool _isAudio(Song s) {
    final ext = s.path.split('.').last.toLowerCase();
    return ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac'].contains(ext);
  }

  Future<void> _play(Song s, [List<Song>? from]) async {
    if (!_isAudio(s)) {
      final r = await OpenFilex.open(s.path);
      if (r.type != ResultType.done) _say('No app to open file');
      return;
    }
    setState(() => current = s);
    try {
      final artUri = await _defaultCoverUri();
      final list = (from ?? songs).where(_isAudio).toList();
      if (list.isEmpty) return;
      final children = <AudioSource>[];
      for (final song in list) {
        children.add(
          AudioSource.uri(
            Uri.file(song.path),
            tag: MediaItem(
              id: song.path,
              album: 'Aira Music',
              title: song.title,
              artist: song.artist,
              artUri: artUri,
            ),
          ),
        );
      }
      final startIndex = list.indexWhere((x) => x.path == s.path);
      await player.setAudioSource(
        ConcatenatingAudioSource(children: children),
        initialIndex: startIndex < 0 ? 0 : startIndex,
        initialPosition: Duration.zero,
      );
      await player.setLoopMode(
        repeatMode == 2
            ? LoopMode.one
            : (repeatMode == 1 ? LoopMode.all : LoopMode.off),
      );
      await player.setShuffleModeEnabled(shuffle);
      await player.play();
      _publishLive(s);
    } catch (e) {
      _say('Play error: $e');
    }
  }

  Future<void> _togglePlay() async {
    if (playing) {
      await player.pause();
    } else {
      await player.play();
      if (current != null) _publishLive(current!);
    }
  }

  void _skip(int step) {
    final seq = player.sequence;
    if (seq == null || seq.isEmpty) return;
    final curIdx = player.currentIndex ?? 0;
    int next = curIdx + step;
    if (next >= seq.length) next = 0;
    if (next < 0) next = seq.length - 1;
    player.seek(Duration.zero, index: next);
    player.play();
  }

  Future<void> _startDownload(String url) async {
    final low = url.trim().toLowerCase();
    if (low.contains('youtube.com') || low.contains('youtu.be')) {
      _say('YouTube links not allowed (Play Store safe)');
      return;
    }
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.scheme.startsWith('http')) {
      _say('Valid direct link podunga');
      return;
    }
    final last = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
    final ext = last.contains('.') ? last.split('.').last.toLowerCase() : '';
    if (!allowedExt.contains(ext)) {
      _say('Only .mp3, .mp4, .jpg links');
      return;
    }
    final ct = CancelToken();
    setState(() {
      cancelToken = ct;
      progress = null;
    });
    try {
      final dir = await _savedFolder();
      final safe = last.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final path = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$safe';
      final part = File('$path.part');
      await Dio().downloadUri(uri, part.path, cancelToken: ct, onReceiveProgress: (g, tot) {
        if (mounted && tot > 0) setState(() => progress = g / tot);
      });
      await part.rename(path);
      cfg.cacheMB += 8.5;
      _say('Saved!');
      await _loadFiles();
    } catch (e) {
      _say(ct.isCancelled ? 'Cancelled' : 'Download failed');
    } finally {
      if (mounted) setState(() => cancelToken = null);
    }
  }

  void _say(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 2)));
  }

  Future<void> _deleteFile(Song s) async {
    if (current?.path == s.path) {
      await player.stop();
      setState(() => current = null);
    }
    try {
      final f = File(s.path);
      if (await f.exists()) await f.delete();
      await _loadFiles();
      _say('Deleted');
    } catch (_) {}
  }

  @override
  void dispose() {
    sleepTimer?.cancel();
    player.dispose();
    posNotifier.dispose();
    searchCtrl.dispose();
    super.dispose();
  }

  // ── UI BUILDERS ──────────────────────────────────────────────
  Widget _songCard(Song s) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: ListTile(
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: p.art, borderRadius: BorderRadius.circular(8)),
            child: Icon(_isAudio(s) ? Icons.music_note : Icons.movie, color: p.acc),
          ),
          title: Text(
            s.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: Text(s.artist, style: TextStyle(color: p.sub, fontSize: 11)),
          trailing: IconButton(
            icon: Icon(Icons.delete_outline, color: p.sub, size: 18),
            onPressed: () => _deleteFile(s),
          ),
          onTap: () => _play(s),
        ),
      );

  Widget _buildMusicTab() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          cfg.loggedIn ? 'Hello, @${cfg.username}' : 'Hello, Music Lover',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: p.text),
        ),
        const SizedBox(height: 14),
        if (songs.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Column(
              children: [
                Icon(Icons.library_music_outlined, color: p.sub, size: 40),
                const SizedBox(height: 8),
                Text('+ button amukki direct link podunga', style: TextStyle(color: p.sub, fontSize: 12)),
              ],
            ),
          )
        else
          ...songs.map(_songCard),
        const SizedBox(height: 12),
        StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('meta').doc('promo').snapshots(),
          builder: (ctx, snap) {
            if (!snap.hasData || !snap.data!.exists) return const SizedBox.shrink();
            final d = snap.data!.data() as Map<String, dynamic>;
            if (d['active'] != true) return const SizedBox.shrink();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.campaign, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (d['title'] ?? '').toString(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          (d['message'] ?? '').toString(),
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  if ((d['url'] ?? '').toString().isNotEmpty)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: p.deep,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () async {
                        final uri = Uri.tryParse((d['url']).toString());
                        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                      },
                      child: Text(
                        (d['button'] ?? 'Open').toString(),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 70),
      ],
    );
  }

  Widget _buildLibraryTab() {
    final filtered = songs.where((s) => s.title.toLowerCase().contains(searchCtrl.text.toLowerCase())).toList();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Library', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: p.text)),
        const SizedBox(height: 10),
        TextField(
          controller: searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Song thedu...',
            prefixIcon: Icon(Icons.search, color: p.acc),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        ...filtered.map(_songCard),
        const SizedBox(height: 70),
      ],
    );
  }

  Widget _buildPlaylistTab() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Text('Playlists', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: p.text)),
            const Spacer(),
            TextButton.icon(
              onPressed: _newPlaylist,
              icon: Icon(Icons.add, color: p.acc),
              label: Text('New', style: TextStyle(color: p.acc, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: playlists.entries.map((e) {
            return Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openPlaylist(e.key),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.queue_music, color: Colors.white, size: 26),
                      ),
                      const Spacer(),
                      Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.text, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text('${e.value.length} songs', style: TextStyle(color: p.sub, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text('☁️ Playlists Firestore-ல sync ஆகும்', style: TextStyle(color: p.sub, fontSize: 11)),
        const SizedBox(height: 70),
      ],
    );
  }

  Future<void> _newPlaylist() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: p.card,
        title: Text('Playlist peru', style: TextStyle(color: p.text)),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text('Cancel', style: TextStyle(color: p.sub))),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text.trim()), child: const Text('OK')),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    setState(() => playlists[name] = []);
    await _saveAllPlaylists();
  }

  void _openPlaylist(String name) {
    final songList = playlists[name] ?? [];
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(name, style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () async {
                      setState(() => playlists.remove(name));
                      try {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(cfg.uid)
                            .collection('playlists')
                            .doc(name)
                            .delete();
                      } catch (_) {}
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              if (songList.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text('Songs இல்ல — song-ஓட 3 dot amukki add பண்ணுங்க', style: TextStyle(color: p.sub, fontSize: 12)),
                ),
              for (final s in songs)
                ListTile(
                  dense: true,
                  leading: Icon(Icons.music_note, color: p.acc),
                  title: Text(s.title, style: TextStyle(color: p.text, fontSize: 13)),
                  trailing: songList.contains(s.path)
                      ? IconButton(
                          icon: Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                          onPressed: () async {
                            setState(() => playlists[name]?.remove(s.path));
                            await _saveAllPlaylists();
                            setSheet(() {});
                          },
                        )
                      : IconButton(
                          icon: Icon(Icons.add_circle_outline, color: p.acc),
                          onPressed: () async {
                            setState(() => playlists[name]?.add(s.path));
                            await _saveAllPlaylists();
                            setSheet(() {});
                          },
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMeTab() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Me', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: p.text)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: p.grad),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: p.bg,
                  child: cfg.loggedIn
                      ? Text(
                          (cfg.username.isNotEmpty ? cfg.username[0] : 'A').toUpperCase(),
                          style: TextStyle(color: p.acc, fontWeight: FontWeight.bold, fontSize: 20),
                        )
                      : Icon(Icons.person_outline, color: p.acc, size: 26),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            cfg.loggedIn ? '@${cfg.username}' : 'Not logged in',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                        if (cfg.premium)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.verified, color: Colors.amberAccent, size: 15),
                          ),
                      ],
                    ),
                    if (cfg.loggedIn)
                      Text(cfg.airaId, style: TextStyle(color: p.acc, fontSize: 11, fontWeight: FontWeight.bold))
                    else
                      Text('Login pannunga', style: TextStyle(color: p.sub, fontSize: 11)),
                  ],
                ),
              ),
              if (cfg.loggedIn)
                IconButton(icon: Icon(Icons.logout, color: Colors.redAccent, size: 20), onPressed: _logout),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!cfg.loggedIn)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: p.deep,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => LoginPage(cfg: cfg, onLogin: _reloadUser)),
              );
            },
            icon: const Icon(Icons.login),
            label: const Text('Login / Sign Up'),
          ),
        if (cfg.loggedIn && !cfg.premium) ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _showPaywall,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(14)),
              child: const Row(
                children: [
                  Icon(Icons.workspace_premium, color: Colors.amberAccent, size: 24),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Upgrade to Premium', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('Lossless · Cloud Sync · ₹299 Lifetime', style: TextStyle(color: Colors.white70, fontSize: 10)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 70),
      ],
    );
  }

  Future<void> _reloadUser() async {
    if (cfg.uid.isEmpty) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(cfg.uid).get();
      if (doc.exists) {
        final d = doc.data()!;
        cfg.name = (d['name'] ?? '').toString();
        cfg.username = (d['username'] ?? '').toString();
        cfg.airaId = (d['airaId'] ?? '').toString();
        cfg.email = (d['email'] ?? '').toString();
        cfg.premium = d['premium'] == true;
        cfg.loggedIn = cfg.username.isNotEmpty;
      }
      widget.onUpdate();
      setState(() {});
    } catch (_) {}
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    cfg.loggedIn = false;
    cfg.username = '';
    cfg.airaId = '';
    cfg.premium = false;
    cfg.uid = '';
    widget.onUpdate();
    setState(() {});
    _initFirebase();
  }

  void _showPaywall() {
    int selectedPlan = 1;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Dialog(
          backgroundColor: p.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                  decoration: BoxDecoration(
                    gradient: p.grad,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                        child: const Icon(Icons.workspace_premium, color: Colors.amberAccent, size: 36),
                      ),
                      const SizedBox(height: 10),
                      const Text('Aira Music Premium', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _benefit('🎧', 'Lossless 320kbps & FLAC'),
                      _benefit('🔊', 'Sound Amplifier 200%'),
                      _benefit('☁️', 'Cloud Playlist Sync'),
                      _benefit('👑', 'Pro Badge & Themes'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setD(() => selectedPlan = 0),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: selectedPlan == 0 ? p.deep.withOpacity(0.15) : p.art.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: selectedPlan == 0 ? p.deep : Colors.white24, width: 2),
                                ),
                                child: Column(
                                  children: [
                                    Text('Monthly', style: TextStyle(color: p.sub, fontSize: 12)),
                                    Text('₹49', style: TextStyle(color: p.text, fontSize: 20, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setD(() => selectedPlan = 1),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: selectedPlan == 1 ? p.deep.withOpacity(0.18) : p.art.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: selectedPlan == 1 ? p.deep : Colors.white24, width: 2),
                                ),
                                child: Column(
                                  children: [
                                    Text('Lifetime', style: TextStyle(color: p.sub, fontSize: 12)),
                                    Text('₹299', style: TextStyle(color: p.text, fontSize: 20, fontWeight: FontWeight.w900)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: p.deep,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () async {
                          if (cfg.uid.isNotEmpty) {
                            try {
                              await FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(cfg.uid)
                                  .set({'premium': true}, SetOptions(merge: true));
                            } catch (_) {}
                          }
                          cfg.premium = true;
                          Navigator.pop(ctx);
                          widget.onUpdate();
                          setState(() {});
                          _say('👑 Premium Activated!');
                        },
                        icon: const Icon(Icons.shopping_cart_checkout),
                        label: Text(selectedPlan == 0 ? 'Buy Monthly — ₹49' : 'Buy Lifetime — ₹299'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Not now', style: TextStyle(color: p.sub))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _benefit(String emoji, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w500))),
            Icon(Icons.check_circle, color: p.deep, size: 18),
          ],
        ),
      );

  void _openAddSheet() {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🔗 Add Direct File Link', style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Direct files only (.mp3, .mp4). YouTube not supported.', style: TextStyle(color: p.sub, fontSize: 11)),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              enabled: cancelToken == null,
              decoration: const InputDecoration(
                labelText: 'https://example.com/song.mp3',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (cancelToken != null) ...[
              LinearProgressIndicator(value: progress, color: p.acc),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(progress == null ? 'Downloading...' : '${(progress! * 100).toStringAsFixed(0)}%'),
                  TextButton(onPressed: () => cancelToken?.cancel(), child: const Text('Cancel')),
                ],
              ),
            ] else
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.deep,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _startDownload(ctrl.text);
                },
                icon: const Icon(Icons.download),
                label: const Text('Download'),
              ),
          ],
        ),
      ),
    );
  }

  void _openFullPlayer() {
    if (current == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.card,
      builder: (ctx) => ValueListenableBuilder<Duration>(
        valueListenable: posNotifier,
        builder: (ctx, pos, __) {
          final cur = current!;
          final dur = player.duration ?? const Duration(minutes: 3);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: Icon(Icons.timer, color: p.sub), onPressed: () {}),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: p.acc.withOpacity(0.18), borderRadius: BorderRadius.circular(16)),
                      child: Text(
                        cfg.premium ? '👑 PRO · ${(cfg.ampBoost * 100).round()}%' : 'EQ · 320kbps',
                        style: TextStyle(color: p.acc, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(icon: Icon(Icons.keyboard_arrow_down, color: p.sub), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.music_note, color: Colors.white, size: 80),
                ),
                const SizedBox(height: 14),
                Text(cur.title, textAlign: TextAlign.center, style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(cur.artist, style: TextStyle(color: p.sub, fontSize: 12)),
                const SizedBox(height: 12),
                PulseSeekBar(
                  position: pos,
                  duration: dur,
                  playing: playing,
                  accent: p.acc,
                  sub: p.sub,
                  onSeek: (d) => player.seek(d),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(fmt(pos), style: TextStyle(color: p.acc, fontWeight: FontWeight.bold)),
                    Text('${fmt(pos)} / ${fmt(dur)}', style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(fmt(dur), style: TextStyle(color: p.sub)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      icon: Icon(shuffle ? Icons.shuffle_on : Icons.shuffle, color: shuffle ? p.acc : p.sub),
                      onPressed: () async {
                        setState(() => shuffle = !shuffle);
                        await player.setShuffleModeEnabled(shuffle);
                      },
                    ),
                    IconButton(iconSize: 34, color: p.text, onPressed: () => _skip(-1), icon: const Icon(Icons.skip_previous)),
                    IconButton(iconSize: 60, color: p.acc, onPressed: _togglePlay, icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill)),
                    IconButton(iconSize: 34, color: p.text, onPressed: () => _skip(1), icon: const Icon(Icons.skip_next)),
                    IconButton(
                      icon: Icon(repeatMode == 2 ? Icons.repeat_one : Icons.repeat, color: repeatMode == 0 ? p.sub : p.acc),
                      onPressed: () async {
                        setState(() => repeatMode = (repeatMode + 1) % 3);
                        await player.setLoopMode(
                          repeatMode == 2
                              ? LoopMode.one
                              : (repeatMode == 1 ? LoopMode.all : LoopMode.off),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (cfg.wave && tab != 2)
          Positioned.fill(
            child: WaveBg(
              dark: p.dark,
              active: playing,
              speed: cfg.waveSpeed,
              accent: p.acc,
              deep: p.deep,
            ),
          ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: Icon(Icons.settings, color: p.text),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    cfg: cfg,
                    onUpdate: () {
                      widget.onUpdate();
                      setState(() {});
                    },
                  ),
                ),
              ),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(6)),
                  child: const Center(
                    child: Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 8),
                Text('Aira Music', style: TextStyle(color: p.text, fontWeight: FontWeight.w800)),
                if (cfg.premium)
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.workspace_premium, color: Colors.amberAccent, size: 16),
                  ),
              ],
            ),
            actions: [
              if (!cfg.premium && cfg.loggedIn)
                TextButton(
                  onPressed: _showPaywall,
                  child: Text('👑 PRO', style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                ),
            ],
          ),
          body: tab == 1
              ? _buildLibraryTab()
              : tab == 2
                  ? LiveMapTab(
                      cfg: cfg,
                      onUpdate: () {
                        widget.onUpdate();
                        setState(() {});
                      },
                    )
                  : tab == 3
                      ? _buildPlaylistTab()
                      : tab == 4
                          ? _buildMeTab()
                          : _buildMusicTab(),
          floatingActionButton: tab != 2
              ? FloatingActionButton(
                  backgroundColor: p.deep,
                  foregroundColor: Colors.white,
                  onPressed: _openAddSheet,
                  child: const Icon(Icons.add),
                )
              : null,
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (cfg.syncActive && cfg.pairedDevice.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: p.deep.withOpacity(0.9),
                  child: Row(
                    children: [
                      const Icon(Icons.wifi_tethering, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Local Sync: ${cfg.pairedDevice}',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Text('🎵 LIVE', style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              if (current != null)
                Material(
                  color: p.card,
                  child: InkWell(
                    onTap: _openFullPlayer,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: ValueListenableBuilder<Duration>(
                        valueListenable: posNotifier,
                        builder: (_, pos, __) {
                          final dur = player.duration ?? const Duration(minutes: 3);
                          return Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(color: p.art, borderRadius: BorderRadius.circular(8)),
                                child: Icon(Icons.music_note, color: p.acc),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      current!.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    Text(
                                      '${fmt(pos)} / ${fmt(dur)}',
                                      style: TextStyle(color: p.acc, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill, color: p.acc, size: 34),
                                onPressed: _togglePlay,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              NavigationBar(
                backgroundColor: p.card,
                indicatorColor: p.acc.withOpacity(0.25),
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.music_note), label: 'Music'),
                  NavigationDestination(icon: Icon(Icons.library_music), label: 'Library'),
                  NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Map'),
                  NavigationDestination(icon: Icon(Icons.queue_music), label: 'Playlist'),
                  NavigationDestination(icon: Icon(Icons.person), label: 'Me'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════
// LIVE MAP
// ══════════════════════════════════════════════════════════════
class LiveMapTab extends StatefulWidget {
  final Cfg cfg;
  final VoidCallback onUpdate;
  const LiveMapTab({super.key, required this.cfg, required this.onUpdate});
  @override
  State<LiveMapTab> createState() => _LiveMapTabState();
}

class _LiveMapTabState extends State<LiveMapTab> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl;
  StreamSubscription<QuerySnapshot>? _liveSub;
  List<Map<String, dynamic>> _listeners = [];
  bool allowed = false;
  String radius = '2km';

  Cfg get cfg => widget.cfg;
  Pal get p => Pal(cfg.theme, cfg.accent);

  @override
  void initState() {
    super.initState();
    ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    ctrl.dispose();
    super.dispose();
  }

  void _startListening() {
    _liveSub?.cancel();
    _liveSub = FirebaseFirestore.instance
        .collection('live_listeners')
        .where('ghost', isEqualTo: false)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final now = DateTime.now();
      final list = <Map<String, dynamic>>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        final ts = d['updatedAt'];
        if (ts is Timestamp) {
          final age = now.difference(ts.toDate()).inMinutes;
          if (age > 10) continue;
        }
        final lat = ((d['lat'] ?? demoLat) as num).toDouble();
        final lng = ((d['lng'] ?? demoLng) as num).toDouble();
        final km = haversineKm(demoLat, demoLng, lat, lng);
        list.add({
          'uid': doc.id,
          'username': d['anonymous'] == true ? 'Anonymous' : (d['username'] ?? 'Unknown'),
          'song': d['song'] ?? '',
          'artist': d['artist'] ?? '',
          'km': km,
        });
      }
      list.sort((a, b) => (a['km'] as double).compareTo(b['km'] as double));
      setState(() => _listeners = list);
    });
  }

  List<Map<String, dynamic>> get _filtered {
    var l = List<Map<String, dynamic>>.from(_listeners);
    if (radius == '2km') l = l.where((u) => (u['km'] as double) <= 2.0).toList();
    if (radius == 'City') l = l.where((u) => (u['km'] as double) <= 50.0).toList();
    return l;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: ctrl,
            builder: (_, __) => CustomPaint(
              painter: _MapPainter(t: ctrl.value, ghost: cfg.ghostMode, accent: p.acc),
            ),
          ),
        ),
        Positioned(
          left: 14,
          right: 14,
          top: 6,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('Aira Live Map', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 6),
                            Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle)),
                          ],
                        ),
                        Text('${list.length} Live Nearby', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      setState(() => cfg.ghostMode = !cfg.ghostMode);
                      if (cfg.ghostMode && cfg.uid.isNotEmpty) {
                        try {
                          await FirebaseFirestore.instance.collection('live_listeners').doc(cfg.uid).delete();
                        } catch (_) {}
                      }
                      widget.onUpdate();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: cfg.ghostMode ? Colors.white24 : p.deep.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cfg.ghostMode ? Colors.white54 : p.acc),
                      ),
                      child: Text(
                        cfg.ghostMode ? '👻 Ghost' : '🟢 Live',
                        style: TextStyle(color: cfg.ghostMode ? Colors.white70 : p.acc, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final r in ['2km', 'City', 'Global'])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(r, style: const TextStyle(fontSize: 11)),
                        selected: radius == r,
                        selectedColor: p.deep,
                        onSelected: (_) => setState(() => radius = r),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (!allowed)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.acc.withOpacity(0.4)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [p.deep, p.acc])),
                    child: const Icon(Icons.location_on, color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 10),
                  Text('See who is listening nearby', style: TextStyle(color: p.text, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('Approximate location மட்டும்', textAlign: TextAlign.center, style: TextStyle(color: p.sub, fontSize: 11)),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: p.deep,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: () {
                      setState(() => allowed = true);
                      _startListening();
                    },
                    child: const Text('Enable Live Map'),
                  ),
                ],
              ),
            ),
          ),
        if (allowed)
          Positioned(
            left: 14,
            right: 14,
            bottom: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (list.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      'இப்போ யாரும் live-ல இல்ல. பாடல் play பண்ணா நீங்க map-ல வருவீங்க!',
                      style: TextStyle(color: p.sub, fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Container(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final l = list[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: p.deep,
                                child: Text(
                                  (l['username'] as String)[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l['username'] as String,
                                      style: TextStyle(color: p.text, fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    Text(
                                      '${(l['km'] as double).toStringAsFixed(1)} km · 🎵 ${l['song']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: p.acc, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  final double t;
  final bool ghost;
  final Color accent;
  _MapPainter({required this.t, required this.ghost, required this.accent});
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = ghost ? const Color(0xFF09090D) : const Color(0xFF0D0C14));
    if (!ghost) {
      final c = Offset(w * 0.5, h * 0.5);
      final paint = Paint()
        ..shader = SweepGradient(
          colors: [accent.withOpacity(0.18), accent.withOpacity(0.02), Colors.transparent],
          stops: const [0.0, 0.35, 1.0],
          transform: GradientRotation(t * 2 * math.pi),
        ).createShader(Rect.fromCircle(center: c, radius: w * 0.5));
      canvas.drawCircle(c, w * 0.5, paint);
    }
  }
  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}

// ══════════════════════════════════════════════════════════════
// LOGIN PAGE
// ══════════════════════════════════════════════════════════════
class LoginPage extends StatefulWidget {
  final Cfg cfg;
  final VoidCallback onLogin;
  const LoginPage({super.key, required this.cfg, required this.onLogin});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final userCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool signUp = false, loading = false;
  Cfg get cfg => widget.cfg;
  Pal get p => Pal(cfg.theme, cfg.accent);

  @override
  void dispose() {
    userCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final u = userCtrl.text.trim().replaceAll('@', '').toLowerCase();
    if (u.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username min 3 chars')));
      return;
    }
    if (emailCtrl.text.trim().isEmpty || passCtrl.text.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Email & Password required')));
      return;
    }
    setState(() => loading = true);
    try {
      UserCredential cred;
      if (signUp) {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: emailCtrl.text.trim(),
          password: passCtrl.text,
        );
      } else {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: emailCtrl.text.trim(),
          password: passCtrl.text,
        );
      }
      final uid = cred.user!.uid;
      final airaId = genAiraId();
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'name': u,
        'username': u,
        'email': emailCtrl.text.trim(),
        'airaId': airaId,
        'premium': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      cfg.name = u;
      cfg.username = u;
      cfg.uid = uid;
      cfg.airaId = airaId;
      cfg.email = emailCtrl.text.trim();
      cfg.loggedIn = true;
      widget.onLogin();
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Auth: ${e.message}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Text('Account', style: TextStyle(color: p.text, fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Sign In')),
                  selected: !signUp,
                  selectedColor: p.acc,
                  onSelected: (_) => setState(() => signUp = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Center(child: Text('Sign Up')),
                  selected: signUp,
                  selectedColor: p.acc,
                  onSelected: (_) => setState(() => signUp = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: userCtrl,
            decoration: const InputDecoration(labelText: 'Username', prefixText: '@', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password (4+ chars)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.deep,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: loading ? null : _submit,
            child: loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(signUp ? 'Create Account' : 'Sign In'),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SETTINGS PAGE
// ══════════════════════════════════════════════════════════════
class SettingsPage extends StatefulWidget {
  final Cfg cfg;
  final VoidCallback onUpdate;
  const SettingsPage({super.key, required this.cfg, required this.onUpdate});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Cfg get cfg => widget.cfg;
  Pal get p => Pal(cfg.theme, cfg.accent);
  void upd(VoidCallback fn) {
    setState(fn);
    widget.onUpdate();
  }

  Future<void> _checkUpdate() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('meta').doc('update').get();
      if (doc.exists) {
        final d = doc.data()!;
        cfg.latestVersion = (d['version'] ?? appVersion).toString();
        cfg.updateUrl = (d['apkUrl'] ?? '').toString();
        cfg.updateNotes = (d['notes'] ?? '').toString();
        cfg.hasUpdate = versionGreater(cfg.latestVersion, appVersion) && cfg.updateUrl.isNotEmpty;
      } else {
        cfg.hasUpdate = false;
      }
      widget.onUpdate();
      setState(() {});
      if (cfg.hasUpdate) {
        final uri = Uri.tryParse(cfg.updateUrl);
        if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Already latest ✅')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Text('Settings', style: TextStyle(color: p.text, fontWeight: FontWeight.bold, fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sec(Icons.palette_outlined, 'Appearance & Wave'),
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final e in [('dark', 'Dark'), ('light', 'Light'), ('amoled', 'AMOLED')])
                    ChoiceChip(
                      label: Text(e.$2),
                      selected: cfg.theme == e.$1,
                      selectedColor: p.acc,
                      onSelected: (_) => upd(() => cfg.theme = e.$1),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (i) {
                  const cols = [Color(0xFF7C3AED), Color(0xFF0284C7), Color(0xFFEA580C), Color(0xFF059669), Color(0xFFE11D48)];
                  return GestureDetector(
                    onTap: () => upd(() => cfg.accent = i),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: cols[i],
                        shape: BoxShape.circle,
                        border: Border.all(color: cfg.accent == i ? Colors.white : Colors.transparent, width: 3),
                      ),
                    ),
                  );
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Samsung Wave Background', style: TextStyle(color: p.text, fontSize: 13)),
                value: cfg.wave,
                activeColor: p.acc,
                onChanged: (v) => upd(() => cfg.wave = v),
              ),
            ],
          )),
          const SizedBox(height: 14),
          _sec(Icons.graphic_eq, 'Sound Amplifier'),
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Boost Volume', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: p.deep, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      '${(cfg.ampBoost * 100).round()}%',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              Slider(
                value: cfg.ampBoost,
                min: 0.0,
                max: 2.0,
                divisions: 20,
                activeColor: p.acc,
                onChanged: (v) => upd(() => cfg.ampBoost = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _preset('Normal', 1.0),
                  _preset('Loud', 1.5),
                  _preset('Max', 2.0),
                ],
              ),
            ],
          )),
          const SizedBox(height: 14),
          _sec(Icons.bluetooth, 'Bluetooth'),
          _card(Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.bluetooth, color: cfg.btOn ? p.acc : p.sub),
                title: Text('Bluetooth ON', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                value: cfg.btOn,
                activeColor: p.acc,
                onChanged: (v) => upd(() => cfg.btOn = v),
              ),
              if (cfg.btOn) ...[
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Auto-connect', style: TextStyle(color: p.text, fontSize: 13)),
                  value: cfg.btAutoConnect,
                  activeColor: p.acc,
                  onChanged: (v) => upd(() => cfg.btAutoConnect = v),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Audio Codec', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final c in ['SBC', 'AAC', 'LDAC'])
                            ChoiceChip(
                              label: Text(c, style: const TextStyle(fontSize: 11)),
                              selected: cfg.btCodec == c,
                              selectedColor: p.acc,
                              onSelected: (_) => upd(() => cfg.btCodec = c),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          )),
          const SizedBox(height: 14),
          _sec(Icons.system_update, 'Updates'),
          _card(Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aira Music v$appVersion', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.bold)),
                    Text(
                      cfg.hasUpdate ? 'New: v${cfg.latestVersion} available!' : 'Already latest version',
                      style: TextStyle(
                        color: cfg.hasUpdate ? Colors.orangeAccent : p.sub,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: cfg.hasUpdate ? Colors.orange.shade700 : p.art,
                  foregroundColor: cfg.hasUpdate ? Colors.white : p.text,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: _checkUpdate,
                child: Text(cfg.hasUpdate ? 'Update' : 'Check', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          )),
          const SizedBox(height: 14),
          if (cfg.isAdmin) ...[
            _sec(Icons.admin_panel_settings, 'Admin Control'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.red.shade700, Colors.orange.shade700]),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Admin Panel', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                        Text('Promo · Updates · Users · Stats', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.red.shade700,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminPage(
                            cfg: cfg,
                            onUpdate: () {
                              widget.onUpdate();
                              setState(() {});
                            },
                          ),
                        ),
                      );
                    },
                    child: const Text('Open', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _sec(Icons.info_outline, 'About'),
          _card(Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(gradient: p.grad, borderRadius: BorderRadius.circular(10)),
                child: const Center(child: Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aira Music v$appVersion', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.bold)),
                    const Text('by Abishkuna', style: TextStyle(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          )),
        ],
      ),
    );
  }

  Widget _preset(String label, double value) => GestureDetector(
        onTap: () => upd(() => cfg.ampBoost = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: (cfg.ampBoost - value).abs() < 0.05 ? p.deep : p.art,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: (cfg.ampBoost - value).abs() < 0.05 ? Colors.white : p.text,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );

  Widget _sec(IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
        child: Row(
          children: [
            Icon(icon, color: p.acc, size: 16),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(color: p.acc, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.4)),
          ],
        ),
      );

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: child,
      );
}

// ══════════════════════════════════════════════════════════════
// ADMIN PAGE
// ══════════════════════════════════════════════════════════════
class AdminPage extends StatefulWidget {
  final Cfg cfg;
  final VoidCallback onUpdate;
  const AdminPage({super.key, required this.cfg, required this.onUpdate});
  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  Cfg get cfg => widget.cfg;
  Pal get p => Pal(cfg.theme, cfg.accent);

  bool promoActive = false;
  List<Map<String, dynamic>> users = [];
  bool loading = true, saving = false;

  final promoTitleCtrl = TextEditingController();
  final promoMsgCtrl = TextEditingController();
  final promoUrlCtrl = TextEditingController();
  final promoBtnCtrl = TextEditingController(text: 'Open');
  final updVerCtrl = TextEditingController();
  final updUrlCtrl = TextEditingController();
  final updNotesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => loading = true);
    try {
      final promoDoc = await FirebaseFirestore.instance.collection('meta').doc('promo').get();
      if (promoDoc.exists) {
        final d = promoDoc.data()!;
        promoActive = d['active'] == true;
        promoTitleCtrl.text = (d['title'] ?? '').toString();
        promoMsgCtrl.text = (d['message'] ?? '').toString();
        promoUrlCtrl.text = (d['url'] ?? '').toString();
        promoBtnCtrl.text = (d['button'] ?? 'Open').toString();
      }
      final updDoc = await FirebaseFirestore.instance.collection('meta').doc('update').get();
      if (updDoc.exists) {
        final d = updDoc.data()!;
        updVerCtrl.text = (d['version'] ?? '1.0.0').toString();
        updUrlCtrl.text = (d['apkUrl'] ?? '').toString();
        updNotesCtrl.text = (d['notes'] ?? '').toString();
      } else {
        updVerCtrl.text = '1.0.0';
      }
      final snap = await FirebaseFirestore.instance.collection('users').get();
      users = snap.docs.map((d) => <String, dynamic>{'uid': d.id, ...d.data()}).toList();
    } catch (e) {
      debugPrint('Admin load: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _savePromo() async {
    setState(() => saving = true);
    try {
      await FirebaseFirestore.instance.collection('meta').doc('promo').set({
        'active': promoActive,
        'title': promoTitleCtrl.text,
        'message': promoMsgCtrl.text,
        'url': promoUrlCtrl.text,
        'button': promoBtnCtrl.text,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': cfg.uid,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Promo saved!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _saveUpdate() async {
    setState(() => saving = true);
    try {
      await FirebaseFirestore.instance.collection('meta').doc('update').set({
        'version': updVerCtrl.text,
        'apkUrl': updUrlCtrl.text,
        'notes': updNotesCtrl.text,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': cfg.uid,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Update pushed!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _togglePremium(String uid, bool premium) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({'premium': premium}, SetOptions(merge: true));
      await _loadAll();
    } catch (_) {}
  }

  @override
  void dispose() {
    promoTitleCtrl.dispose();
    promoMsgCtrl.dispose();
    promoUrlCtrl.dispose();
    promoBtnCtrl.dispose();
    updVerCtrl.dispose();
    updUrlCtrl.dispose();
    updNotesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Row(
          children: [
            const Icon(Icons.shield, color: Colors.red, size: 22),
            const SizedBox(width: 8),
            Text('Admin Control', style: TextStyle(color: p.text, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [IconButton(icon: Icon(Icons.refresh, color: p.acc), onPressed: _loadAll)],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _sec(Icons.bar_chart, 'Dashboard'),
                Row(
                  children: [
                    Expanded(child: _statCard('👥 Users', '${users.length}')),
                    const SizedBox(width: 8),
                    Expanded(child: _statCard('👑 Premium', '${users.where((u) => u['premium'] == true).length}')),
                  ],
                ),
                const SizedBox(height: 16),
                _sec(Icons.campaign, 'Promo Banner'),
                _card(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: p.acc,
                      title: Text('Show Promo', style: TextStyle(color: p.text, fontSize: 13, fontWeight: FontWeight.w600)),
                      value: promoActive,
                      onChanged: (v) => setState(() => promoActive = v),
                    ),
                    _field('Title', promoTitleCtrl),
                    _field('Message', promoMsgCtrl),
                    _field('URL', promoUrlCtrl),
                    _field('Button', promoBtnCtrl),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: p.deep, foregroundColor: Colors.white),
                        onPressed: saving ? null : _savePromo,
                        icon: const Icon(Icons.save, size: 16),
                        label: const Text('Save Promo'),
                      ),
                    ),
                  ],
                )),
                const SizedBox(height: 16),
                _sec(Icons.system_update, 'App Update Push'),
                _card(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field('Version (e.g. 1.0.2)', updVerCtrl),
                    _field('APK URL', updUrlCtrl),
                    _field('Release Notes', updNotesCtrl),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white),
                        onPressed: saving ? null : _saveUpdate,
                        icon: const Icon(Icons.upload, size: 16),
                        label: const Text('Push Update'),
                      ),
                    ),
                  ],
                )),
                const SizedBox(height: 16),
                _sec(Icons.people, 'Users (${users.length})'),
                if (users.isEmpty)
                  _card(Padding(padding: const EdgeInsets.all(20), child: Text('No users yet', style: TextStyle(color: p.sub))))
                else
                  ...users.map(_userCard),
                const SizedBox(height: 40),
              ],
            ),
    );
  }

  Widget _userCard(Map<String, dynamic> u) {
    final isPremium = u['premium'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isPremium ? Colors.amberAccent : p.art,
            child: Text(
              (u['username'] ?? 'U').toString()[0].toUpperCase(),
              style: TextStyle(color: isPremium ? Colors.black : p.text, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('@${u['username'] ?? 'unknown'}', style: TextStyle(color: p.text, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(
                  '${u['airaId'] ?? ''} · ${u['email'] ?? ''}',
                  style: TextStyle(color: p.sub, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Switch(
            value: isPremium,
            activeColor: Colors.amberAccent,
            onChanged: (v) => _togglePremium(u['uid'], v),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: p.sub, fontSize: 11)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: p.text, fontSize: 22, fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _field(String label, TextEditingController ctrl) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          style: TextStyle(color: p.text, fontSize: 13),
        ),
      );

  Widget _sec(IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Row(
          children: [
            Icon(icon, color: p.acc, size: 16),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(color: p.acc, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      );

  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white24)),
        child: child,
      );
}

// ══════════════════════════════════════════════════════════════
// PULSE SEEK BAR
// ══════════════════════════════════════════════════════════════
class PulseSeekBar extends StatefulWidget {
  final Duration position, duration;
  final bool playing;
  final Color accent, sub;
  final ValueChanged<Duration> onSeek;
  const PulseSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.playing,
    required this.accent,
    required this.sub,
    required this.onSeek,
  });
  @override
  State<PulseSeekBar> createState() => _PulseSeekBarState();
}

class _PulseSeekBarState extends State<PulseSeekBar> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl;
  @override
  void initState() {
    super.initState();
    ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = widget.duration.inMilliseconds <= 0 ? 1 : widget.duration.inMilliseconds;
    final progress = (widget.position.inMilliseconds / maxMs).clamp(0.0, 1.0);
    const rainbow = [Color(0xFFFF2A85), Color(0xFFF43F5E), Color(0xFFA855F7), Color(0xFF7C3AED), Color(0xFF38BDF8), Color(0xFF34D399), Color(0xFFFB923C)];
    return LayoutBuilder(
      builder: (ctx, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => widget.onSeek(Duration(milliseconds: (maxMs * (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)).round())),
        child: SizedBox(
          height: 36,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: ctrl,
            builder: (_, __) {
              final t = ctrl.value * 2 * math.pi;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(28, (i) {
                  final active = (i / 27) <= progress;
                  final amp = widget.playing
                      ? (0.35 + 0.65 * ((math.sin(t * 2 + i * 0.55).abs() + math.cos(t * 1.3 - i * 0.35).abs()) / 2))
                      : 0.25;
                  final h = ((7 + (i / 27) * 17) * amp).clamp(5.0, 32.0);
                  final col = rainbow[(i + (t * 2).round()) % rainbow.length];
                  return Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        height: active ? h : 5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: active ? col : widget.sub.withOpacity(0.25),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// SAMSUNG WAVE BG
// ══════════════════════════════════════════════════════════════
class WaveBg extends StatefulWidget {
  final bool dark, active;
  final double speed;
  final Color accent, deep;
  const WaveBg({
    super.key,
    required this.dark,
    required this.active,
    required this.speed,
    required this.accent,
    required this.deep,
  });
  @override
  State<WaveBg> createState() => _WaveBgState();
}

class _WaveBgState extends State<WaveBg> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl;
  @override
  void initState() {
    super.initState();
    ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: ctrl,
        builder: (_, __) => CustomPaint(
          painter: _WavePainter(
            t: (ctrl.value * widget.speed) % 1.0,
            dark: widget.dark,
            active: widget.active,
            accent: widget.accent,
            deep: widget.deep,
          ),
        ),
      );
}

class _WavePainter extends CustomPainter {
  final double t;
  final bool dark, active;
  final Color accent, deep;
  _WavePainter({required this.t, required this.dark, required this.active, required this.accent, required this.deep});
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = dark ? const Color(0xFF0E0C13) : const Color(0xFFF6F5FA));
    final intensity = active ? 1.0 : 0.45;
    final orbX = w * (0.5 + 0.35 * math.sin(t * 2 * math.pi));
    final orbY = h * (0.35 + 0.15 * math.cos(t * 2 * math.pi));
    final orb = Paint()
      ..shader = RadialGradient(colors: [deep.withOpacity(0.25 * intensity), accent.withOpacity(0.07 * intensity), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(orbX, orbY), radius: w * 0.7));
    canvas.drawCircle(Offset(orbX, orbY), w * 0.7, orb);
    for (int i = 0; i < 4; i++) {
      final phase = t * 2 * math.pi + i * 1.3;
      final baseY = h * (0.56 + i * 0.085);
      final amp = (22.0 + i * 9.0) * (active ? 1.15 : 0.7);
      final alpha = (dark ? 0.15 : 0.10) * intensity * (1 - i * 0.14);
      final path = Path()..moveTo(0, h);
      for (double x = 0; x <= w; x += 16) {
        final y = baseY + math.sin((x / w) * 2 * math.pi * (1.2 + i * 0.25) + phase) * amp;
        path.lineTo(x, y);
      }
      path.lineTo(w, h);
      path.close();
      final paint = Paint()
        ..shader = LinearGradient(colors: [deep.withOpacity(alpha), accent.withOpacity(alpha * 0.8), Colors.transparent])
            .createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawPath(path, paint);
    }
  }
  @override
  bool shouldRepaint(covariant _WavePainter old) => true;
}
