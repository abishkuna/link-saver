import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

const appVersion = '1.0.0';
const githubRepo = 'abishkuna/link-saver';
const media = ['mp4', 'mkv', 'webm', 'mov', 'mp3', 'm4a', 'wav', 'jpg', 'jpeg', 'png'];

// ── Language strings ──────────────────────────────────────────
class S {
  final String lang;
  S(this.lang);

  String t(String tanglish, String english, String tamil) {
    if (lang == 'en') return english;
    if (lang == 'ta') return tamil;
    return tanglish;
  }

  String get title => t('Aira Music', 'Aira Music', 'ஐரா மியூசிக்');
  String get settings => t('Settings', 'Settings', 'அமைப்புகள்');
  String get login => t('Login', 'Login', 'உள்நுழை');
  String get logout => t('Logout', 'Logout', 'வெளியேறு');
  String get cancel => t('Cancel', 'Cancel', 'ரத்து');
  String get ok => t('OK', 'OK', 'சரி');
  String get save => t('Saved', 'Saved', 'சேமிக்கப்பட்டது');
  String get delete => t('File-a delete pannu', 'Delete file', 'கோப்பை நீக்கு');

  String get music => t('Music', 'Music', 'இசை');
  String get library => t('Library', 'Library', 'நூலகம்');
  String get playlist => t('Playlist', 'Playlist', 'பிளேலிஸ்ட்');
  String get me => t('Me', 'Me', 'நான்');

  String greet(int h) {
    if (h < 12) return t('Good morning,', 'Good morning,', 'காலை வணக்கம்,');
    if (h < 17) return t('Good afternoon,', 'Good afternoon,', 'மதிய வணக்கம்,');
    return t('Good evening,', 'Good evening,', 'மாலை வணக்கம்,');
  }
  String hello(String u) => u.isEmpty
      ? t('Hello', 'Hello', 'வணக்கம்')
      : t('Hello, $u', 'Hello, $u', 'வணக்கம், $u');
  String get recentlyPlayed =>
      t('Recently played', 'Recently played', 'சமீபத்தில் இயக்கியது');
  String get yourPlaylists =>
      t('Your playlists', 'Your playlists', 'உங்கள் பிளேலிஸ்ட்கள்');
  String get downloads => t('Downloads', 'Downloads', 'பதிவிறக்கங்கள்');
  String get noPlaylistYet =>
      t('Innum playlist illa', 'No playlist yet', 'இன்னும் பிளேலிஸ்ட் இல்லை');
  String get addPlaylistHint => t(
      'Song-oda 3 dot amukki serkkunga',
      'Tap 3 dots on a song to add',
      'பாடலின் 3 புள்ளியை அழுத்தி சேர்க்கவும்');

  String get all => t('All', 'All', 'அனைத்தும்');
  String get audio => t('Audio', 'Audio', 'ஆடியோ');
  String get video => t('Video', 'Video', 'வீடியோ');

  String get linkLabel =>
      t('YouTube illa file link', 'YouTube or file link', 'YouTube அல்லது கோப்பு இணைப்பு');
  String get audioOnlyLabel => t('YouTube: audio mattum (m4a)',
      'YouTube: audio only (m4a)', 'YouTube: ஆடியோ மட்டும் (m4a)');
  String get download => t('Download', 'Download', 'பதிவிறக்கம்');
  String get downloading => t('Download nadakkudhu...', 'Downloading...', 'பதிவிறக்குகிறது...');
  String get downloadCancelled =>
      t('Download niruthiyaachu', 'Download cancelled', 'பதிவிறக்கம் ரத்து');
  String get downloadFailed => t(
      'Download aagala. Link-um internet-um check pannunga',
      'Download failed. Check link and internet',
      'பதிவிறக்கம் தோல்வி. இணைப்பு மற்றும் இணையத்தை சரிபார்க்கவும்');
  String get ytFailed =>
      t('YouTube download aagala', 'YouTube download failed', 'YouTube பதிவிறக்கம் தோல்வி');
  String get invalidLink => t(
      '.mp4, .mp3, .jpg madhiri mudiyura direct file link podunga',
      'Paste a direct file link like .mp4, .mp3, .jpg',
      '.mp4, .mp3, .jpg போன்ற நேரடி இணைப்பை ஒட்டவும்');
  String get notMediaFile =>
      t('Idhu media file illa', 'Not a media file', 'இது மீடியா கோப்பு அல்ல');
  String get paste => t('Paste', 'Paste', 'ஒட்டு');

  String get noAppToOpen =>
      t('Indha file-a open panna app illa', 'No app to open this file', 'இந்த கோப்பை திறக்க செயலி இல்லை');
  String get cantPlay =>
      t('Indha song play aagala', 'Cannot play this song', 'இந்த பாடலை இயக்க முடியவில்லை');

  String get yourName => t('Unga peru', 'Your name', 'உங்கள் பெயர்');
  String get notLoggedIn => t('Login pannala', 'Not logged in', 'உள்நுழையவில்லை');
  String get loginToPersonalize => t(
      'Login pannunga (peru mattum phone-la save aagum)',
      'Login (name is saved on phone only)',
      'உள்நுழையவும் (பெயர் போனில் மட்டும் சேமிக்கப்படும்)');

  String get playlistName => t('Playlist peru', 'Playlist name', 'பிளேலிஸ்ட் பெயர்');
  String get newPlaylist => t('Pudhu playlist', 'New playlist', 'புதிய பிளேலிஸ்ட்');
  String get playlistExists =>
      t('Indha peru already irukku', 'Name already exists', 'இந்த பெயர் ஏற்கனவே உள்ளது');
  String get addToPlaylist => t('la serkka', ' add to ', '-ல் சேர்');
  String get added => t('Playlist-la serthachu', 'Added to playlist', 'பிளேலிஸ்ட்டில் சேர்க்கப்பட்டது');
  String get alreadyInPlaylist =>
      t('Already playlist-la irukku', 'Already in playlist', 'ஏற்கனவே பிளேலிஸ்ட்டில் உள்ளது');
  String get deletePlaylist =>
      t('Playlist-a delete pannu', 'Delete playlist', 'பிளேலிஸ்ட்டை நீக்கு');
  String songs(int n) => t('$n songs', '$n songs', '$n பாடல்கள்');

  String get language => t('Language', 'Language', 'மொழி');
  String get theme => t('Theme', 'Theme', 'தீம்');
  String get dark => t('Dark', 'Dark', 'இருண்ட');
  String get light => t('Light', 'Light', 'ஒளிர்');
  String get clearRecent => t('Recently played list-a clear pannu',
      'Clear recently played', 'சமீபத்தில் இயக்கியதை அழி');
  String get ytDefaultAudio => t('YouTube default: audio mattum',
      'YouTube default: audio only', 'YouTube இயல்புநிலை: ஆடியோ மட்டும்');
  String get bgRun => t('Background-ல run pannu', 'Run in background', 'பின்னணியில் இயக்கு');
  String get bgRunSub => t('Notification-la running kattum',
      'Shows running in notification', 'அறிவிப்பில் இயங்குவதைக் காட்டும்');
  String get overlayPerm => t('Overlay permission', 'Overlay permission', 'ஓவர்லே அனுமதி');
  String get overlaySub => t('App-ஐ விட்டு வெளியே வரும்போது popup',
      'Popup when leaving app', 'செயலியை விட்டு வெளியேறும்போது பாப்அப்');

  String get searchHint => t('Song thedu...', 'Search songs...', 'பாடல் தேடு...');
  String get sortNewest => t('Newest', 'Newest', 'புதியது');
  String get sortName => t('Name A-Z', 'Name A-Z', 'பெயர் A-Z');
  String get sortSize => t('Size', 'Size', 'அளவு');
  String get shuffleOn => t('Shuffle ON', 'Shuffle ON', 'ஷஃபிள் ON');
  String get shuffleOff => t('Shuffle OFF', 'Shuffle OFF', 'ஷஃபிள் OFF');
  String get repeatOff => t('Repeat OFF', 'Repeat OFF', 'ரிப்பீட் OFF');
  String get repeatAll => t('Repeat All', 'Repeat All', 'அனைத்தும் ரிப்பீட்');
  String get repeatOne => t('Repeat One', 'Repeat One', 'ஒன்று ரிப்பீட்');
  String get sleepTimer => t('Sleep Timer', 'Sleep Timer', 'ஸ்லீப் டைமர்');
  String get sleepOff => t('Off', 'Off', 'ஆஃப்');
  String get sleepEndSong => t('End of song', 'End of song', 'பாடல் முடியும் வரை');
  String get checkUpdate => t('Check for updates', 'Check for updates', 'அப்டேட் பார்');
  String get upToDate => t('Already latest version', 'Already latest version', 'ஏற்கனவே சமீபத்திய பதிப்பு');
  String get updateAvailable => t('Pudhu update irukku!', 'New update available!', 'புதிய அப்டேட் உள்ளது!');
  String get updateNow => t('Update pannu', 'Update now', 'இப்போது அப்டேட் செய்');
  String get updating => t('Update download aagudhu...', 'Downloading update...', 'அப்டேட் பதிவிறக்குகிறது...');
  String get updateFail => t('Update download aagala', 'Update download failed', 'அப்டேட் பதிவிறக்கம் தோல்வி');

  String get promoAd => t('Ad', 'Ad', 'விளம்பரம்');
  String get promoOpen => t('Open', 'Open', 'திற');
  String get promoLater => t('Later', 'Later', 'பிறகு');
  String get promoFail => t('Link open aagala', 'Cannot open link', 'இணைப்பை திறக்க முடியவில்லை');

  String get plusHint => t('+ button amukki link podunga',
      'Tap + to add a link', '+ அழுத்தி இணைப்பை சேர்க்கவும்');
  String filesPlaylists(int f, int p) =>
      t('$f files, $p playlists', '$f files, $p playlists', '$f கோப்புகள், $p பிளேலிஸ்ட்கள்');
}

// ── Purple Palette ────────────────────────────────────────────
int accentIndex = 0;
const accentLight = [Color(0xFF7C3AED), Color(0xFF0284C7), Color(0xFFEA580C), Color(0xFF059669), Color(0xFFE11D48)];
const accentDark = [Color(0xFFB388FF), Color(0xFF38BDF8), Color(0xFFFB923C), Color(0xFF34D399), Color(0xFFF43F5E)];

class Palette {
  final bool dark;
  Palette(this.dark);
  Color get bg => dark ? const Color(0xFF0F0D14) : const Color(0xFFF7F5FC);
  Color get card => dark ? const Color(0xFF1C1726) : const Color(0xFFFFFFFF);
  Color get accent => (dark ? accentDark : accentLight)[accentIndex % 5];
  Color get accentDeep => accentLight[accentIndex % 5];
  Color get artBg => dark ? const Color(0xFF2B2040) : const Color(0xFFEDE7F6);
  Color get text => dark ? Colors.white : const Color(0xFF1A1325);
  Color get sub => dark ? Colors.white60 : Colors.black54;
  LinearGradient get grad => const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF7C3AED), Color(0xFFA855F7)]);
}

// ── Foreground Task ───────────────────────────────────────────
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(AiraTaskHandler());
}

class AiraTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onReceiveData(Object data) {}
}

Future<void> _initForeground() async {
  FlutterForegroundTask.initCommunicationPort();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'aira_music_bg',
      channelName: 'Aira Music',
      channelDescription: 'Background service',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: false,
      playSound: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(60000),
      autoRunOnBoot: false,
      allowWakeLock: true,
      allowWifiLock: false,
    ),
  );
}

// ── Main ──────────────────────────────────────────────────────
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'aira_music_audio',
    androidNotificationChannelName: 'Aira Music Playback',
    androidNotificationOngoing: true,
  );
  await _initForeground();
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  String lang = 'tanglish';
  bool dark = true;
  bool intro = true;

  void change(String l, bool d) => setState(() {
        lang = l;
        dark = d;
      });

  @override
  Widget build(BuildContext context) {
    final p = Palette(dark);
    return MaterialApp(
      title: 'Aira Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: p.accentDeep,
          brightness: dark ? Brightness.dark : Brightness.light,
          surface: p.bg,
        ),
        scaffoldBackgroundColor: p.bg,
        appBarTheme: AppBarTheme(backgroundColor: p.bg, foregroundColor: p.text),
        cardTheme: CardThemeData(color: p.card),
      ),
      home: intro
          ? Intro(onDone: () => setState(() => intro = false))
          : Home(onChange: change, lang: lang, dark: dark),
    );
  }
}

class Home extends StatefulWidget {
  final void Function(String, bool) onChange;
  final String lang;
  final bool dark;
  const Home(
      {super.key,
      required this.onChange,
      required this.lang,
      required this.dark});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  final link = TextEditingController();
  final searchCtrl = TextEditingController();
  final player = AudioPlayer();
  final tick = ValueNotifier<int>(0);

  List<File> files = [];
  List<String> recent = [];
  Map<String, List<String>> playlists = {};
  List<File> queue = [];
  File? current;
  CancelToken? token;
  double? progress;
  bool audioOnly = true;
  bool bgRunning = false;
  String user = '';
  String message = '';
  String filter = 'All';
  int tab = 0;
  WebViewController? onAir;

  bool shuffle = false;
  int repeatMode = 0;
  Timer? sleepTimer;
  int sleepMinutes = 0;
  String search = '';
  String sortBy = 'newest';

  String? latestVersion;
  String? latestApkUrl;
  bool updating = false;
  double? updateProgress;

  Map<String, dynamic>? promo;
  String promoDismissed = '';

  S get s => S(widget.lang);
  Palette get p => Palette(widget.dark);
  List<File> get allFiles => files;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    tick.value++;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed) {
        player.pause();
        player.seek(Duration.zero);
        if (sleepMinutes == -1) setState(() => sleepMinutes = 0);
      }
    });
    // follows track changes, including ones made from the lock screen
    player.sequenceStateStream.listen((st) {
      final item = st?.currentSource?.tag;
      if (item is! MediaItem || item.id == current?.path) return;
      final i = queue.indexWhere((x) => x.path == item.id);
      if (i < 0 || !mounted) return;
      if (sleepMinutes == -1) {
        player.pause();
        sleepMinutes = 0;
      }
      setState(() => current = queue[i]);
      recent.remove(id(queue[i]));
      recent.insert(0, id(queue[i]));
      if (recent.length > 20) recent.removeLast();
      save();
    });
    Future.delayed(const Duration(seconds: 3), () => _checkUpdate(silent: true));
    Future.delayed(const Duration(seconds: 1), _loadPromo);
  }

  // On-Air: the normal mobile site; video stops when it is not on screen
  void openTab(int next) {
    if (next == 4) {
      player.pause();
      // create once, so the page is not reloaded on every visit
      if (onAir == null) {
        onAir = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (r) => r.url.startsWith('http')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ))
        ..loadRequest(Uri.parse('https://m.youtube.com'));
      }
    } else if (tab == 4) {
      stopOnAir();
    }
    setState(() => tab = next);
  }

  void stopOnAir() => onAir?.runJavaScript(
      "document.querySelectorAll('video').forEach(v => v.pause())");

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) stopOnAir();
  }

  Future<void> _loadPromo() async {
    try {
      final res = await Dio().get(
        'https://raw.githubusercontent.com/$githubRepo/main/promo.json?t=${DateTime.now().millisecondsSinceEpoch}',
        options: Options(headers: {'User-Agent': 'AiraMusic'}),
      );
      final body = res.data is String ? jsonDecode(res.data) : res.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        if (mounted) setState(() => promo = map);
        _maybeShowPromoDialog();
      }
    } catch (_) {}
  }

  bool get _promoVisible {
    final pr = promo;
    if (pr == null || pr['active'] != true) return false;
    final id = (pr['id'] ?? '').toString();
    if (id.isNotEmpty && promoDismissed == id) return false;
    return true;
  }

  Future<void> _dismissPromo() async {
    final id = (promo?['id'] ?? '').toString();
    setState(() => promoDismissed = id);
    await save();
  }

  Future<void> _openPromoUrl() async {
    final url = (promo?['url'] ?? '').toString();
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) say(s.promoFail);
  }

  void _maybeShowPromoDialog() {
    final pr = promo;
    if (pr == null || pr['active'] != true || pr['dialog'] != true) return;
    final id = (pr['id'] ?? '').toString();
    if (id.isNotEmpty && promoDismissed == id) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: p.card,
          title: Text((pr['title'] ?? '').toString(),
              style: TextStyle(color: p.text)),
          content: Text((pr['message'] ?? '').toString(),
              style: TextStyle(color: p.sub)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(c);
                _dismissPromo();
              },
              child: Text(s.promoLater),
            ),
            if ((pr['url'] ?? '').toString().isNotEmpty)
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: p.accentDeep,
                    foregroundColor: Colors.white),
                onPressed: () {
                  Navigator.pop(c);
                  _dismissPromo();
                  _openPromoUrl();
                },
                child: Text((pr['button'] ?? s.promoOpen).toString()),
              ),
          ],
        ),
      );
    });
  }

  Future<void> _toggleBackground(bool enable) async {
    if (enable) {
      final notif = await FlutterForegroundTask.checkNotificationPermission();
      if (notif != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
      if (await FlutterForegroundTask.isRunningService) {
        setState(() => bgRunning = true);
        return;
      }
      await FlutterForegroundTask.startService(
        notificationTitle: 'Aira Music running',
        notificationText: 'Background service active',
        callback: startCallback,
      );
      setState(() => bgRunning = true);
    } else {
      await FlutterForegroundTask.stopService();
      setState(() => bgRunning = false);
    }
  }

  Future<void> _requestOverlayPermission() async {
    final has = await FlutterOverlayWindow.isPermissionGranted();
    if (has == true) {
      say('Overlay permission already granted');
      return;
    }
    await FlutterOverlayWindow.requestPermission();
  }

  Future<void> _checkUpdate({bool silent = false}) async {
    if (!silent) say('Checking updates...');
    try {
      final res = await Dio().get(
        'https://api.github.com/repos/$githubRepo/releases/latest',
        options: Options(headers: {'User-Agent': 'AiraMusic'}),
      );
      final tag = (res.data['tag_name'] ?? '').toString().replaceAll('v', '');
      final assets = res.data['assets'] as List? ?? [];
      String? url;
      for (final a in assets) {
        if ((a['name'] ?? '').toString().endsWith('.apk')) {
          url = a['browser_download_url'];
          break;
        }
      }
      if (tag.isNotEmpty && tag != appVersion && url != null) {
        latestVersion = tag;
        latestApkUrl = url;
        if (mounted) showUpdateDialog();
      } else if (!silent) {
        say(s.upToDate);
      }
    } catch (_) {
      if (!silent) say('Update check fail aachu');
    }
  }

  void showUpdateDialog() => sheet((c) => Column(children: [
        logo(64),
        const SizedBox(height: 12),
        Text(s.updateAvailable,
            style: TextStyle(
                color: p.text, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('v$appVersion → v$latestVersion',
            style: TextStyle(color: p.sub, fontSize: 14)),
        const SizedBox(height: 16),
        if (updating) ...[
          LinearProgressIndicator(value: updateProgress, color: p.accent),
          const SizedBox(height: 8),
          Text(updateProgress == null
              ? s.updating
              : '${(updateProgress! * 100).toStringAsFixed(0)}%'),
        ] else
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: p.accentDeep, foregroundColor: Colors.white),
            onPressed: _downloadUpdate,
            icon: const Icon(Icons.system_update),
            label: Text(s.updateNow),
          ),
      ]));

  Future<void> _downloadUpdate() async {
    if (latestApkUrl == null) return;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/aira_update_$latestVersion.apk';
    setState(() {
      updating = true;
      updateProgress = 0;
    });
    try {
      await Dio().download(latestApkUrl!, path, onReceiveProgress: (g, t) {
        if (mounted && t > 0) setState(() => updateProgress = g / t);
      });
      setState(() => updating = false);
      await OpenFilex.open(path);
    } catch (_) {
      setState(() => updating = false);
      say(s.updateFail);
    }
  }

  void setSleepTimer(int mins) {
    sleepTimer?.cancel();
    if (mins == 0) {
      setState(() => sleepMinutes = 0);
      say('Sleep timer OFF');
      return;
    }
    if (mins == -1) {
      setState(() => sleepMinutes = -1);
      say('Song mudinjadhum pause aagum');
      return;
    }
    setState(() => sleepMinutes = mins);
    sleepTimer = Timer(Duration(minutes: mins), () {
      player.pause();
      if (mounted) setState(() => sleepMinutes = 0);
    });
    say('Sleep timer: $mins min');
  }

  void sleepDialog() => sheet((c) => Column(children: [
        Text(s.sleepTimer,
            style: TextStyle(
                color: p.text, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        for (final e in [
          (0, s.sleepOff),
          (15, '15 min'),
          (30, '30 min'),
          (60, '60 min'),
          (-1, s.sleepEndSong),
        ])
          ListTile(
            leading: Icon(
              sleepMinutes == e.$1
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: p.accent,
            ),
            title: Text(e.$2, style: TextStyle(color: p.text)),
            onTap: () {
              Navigator.pop(c);
              setSleepTimer(e.$1);
            },
          ),
      ]));

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    sleepTimer?.cancel();
    player.stop();
    player.dispose();
    link.dispose();
    searchCtrl.dispose();
    tick.dispose();
    super.dispose();
  }

  Future<File> store() async =>
      File('${(await getApplicationDocumentsDirectory()).path}/data.json');

  Future<void> start() async {
    try {
      final d = jsonDecode(await (await store()).readAsString());
      user = d['user'] ?? '';
      audioOnly = d['audioOnly'] ?? true;
      bgRunning = d['bgRunning'] ?? false;
      shuffle = d['shuffle'] ?? false;
      repeatMode = d['repeatMode'] ?? 0;
      accentIndex = d['accent'] ?? 0;
      promoDismissed = d['promoDismissed'] ?? '';
      recent = List<String>.from(d['recent'] ?? []);
      playlists = (d['playlists'] as Map? ?? {})
          .map((k, v) => MapEntry(k as String, List<String>.from(v)));
      if (d['lang'] != null || d['dark'] != null) {
        widget.onChange(d['lang'] ?? widget.lang, d['dark'] ?? widget.dark);
      }
      if (bgRunning && !(await FlutterForegroundTask.isRunningService)) {
        await _toggleBackground(true);
      }
    } catch (_) {}
    await load();
  }

  Future<void> save() async {
    await (await store()).writeAsString(jsonEncode({
      'user': user,
      'audioOnly': audioOnly,
      'bgRunning': bgRunning,
      'shuffle': shuffle,
      'repeatMode': repeatMode,
      'accent': accentIndex,
      'promoDismissed': promoDismissed,
      'lang': widget.lang,
      'dark': widget.dark,
      'recent': recent,
      'playlists': playlists,
    }));
  }

  Future<Directory> folder() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory('${base.path}/saved').create(recursive: true);
  }

  Future<void> load() async {
    final all = (await folder()).listSync().whereType<File>()
        .where((f) => !f.path.endsWith('.part'))
        .toList();
    all.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    if (mounted) setState(() => files = all);
  }

  void say(String text) {
    if (!mounted) return;
    setState(() => message = text);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> paste() async {
    final data = await Clipboard.getData('text/plain');
    link.text = data?.text?.trim() ?? '';
  }

  Future<void> youtube(String id) async {
    final ct = CancelToken();
    setState(() {
      token = ct;
      progress = null;
    });
    final yt = YoutubeExplode();
    File? part;
    IOSink? sink;
    try {
      String videoTitle = id;
      try {
        final video = await yt.videos.get(id);
        videoTitle = video.title;
      } catch (_) {}

      final title = videoTitle.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '_');
      final short = title.length > 60 ? title.substring(0, 60) : title;
      final dir = await folder();
      Object? lastError;
      var saved = false;
      for (final client in [
        YoutubeApiClient.androidSdkless,
        YoutubeApiClient.androidVr,
        YoutubeApiClient.tv,
        null,
      ]) {
        try {
          final manifest = await yt.videos.streams.getManifest(id,
              ytClients: client == null ? null : [client]);
          final StreamInfo info = audioOnly
              ? manifest.audioOnly
                  .where((st) =>
                      st.container == StreamContainer.mp4 &&
                      st.url.host.isNotEmpty)
                  .withHighestBitrate()
              : manifest.muxed
                  .where((st) => st.url.host.isNotEmpty)
                  .withHighestBitrate();
          final ext = audioOnly ? 'm4a' : info.container.name;
          final path = '${dir.path}/${short}_$id.$ext';
          part = File('$path.part');
          sink = part.openWrite();
          var got = 0;
          await for (final chunk in yt.videos.streams.get(info)) {
            if (ct.isCancelled) throw const FormatException('Cancelled');
            sink!.add(chunk);
            got += chunk.length;
            if (mounted) {
              setState(() => progress = got / info.size.totalBytes);
            }
          }
          await sink!.close();
          sink = null;
          await part.rename(path);
          saved = true;
          break;
        } catch (e) {
          lastError = e;
          await sink?.close();
          sink = null;
          if (part != null && await part.exists()) await part.delete();
          if (ct.isCancelled) break;
        }
      }
      if (!saved) throw lastError ?? const FormatException('No stream');
      link.clear();
      say(s.save);
    } catch (e) {
      await sink?.close();
      if (part != null && await part.exists()) await part.delete();
      say(ct.isCancelled ? s.downloadCancelled : '${s.ytFailed}: $e');
    } finally {
      yt.close();
      if (mounted) setState(() => token = null);
      await load();
    }
  }

  Future<void> importSongs() async {
    try {
      final result = await FilePicker.pickFiles(
          type: FileType.audio, allowMultiple: true);
      if (result == null) return;
      final dir = await folder();
      var added = 0;
      for (final from in result.paths.whereType<String>()) {
        final name = from.split('/').last;
        if (!name.contains('.')) continue;
        await File(from).copy('${dir.path}/$name');
        added++;
      }
      await load();
      say(s.t('$added song serthachu', '$added songs added',
          '$added பாடல்கள் சேர்க்கப்பட்டன'));
    } catch (e) {
      say('$e');
    }
  }

  // Files of exactly the same size are very likely copies of one song
  void findDuplicates() => sheet((c) {
        final groups = <int, List<File>>{};
        for (final f in allFiles) {
          groups.putIfAbsent(f.lengthSync(), () => []).add(f);
        }
        final copies = [
          for (final g in groups.values)
            if (g.length > 1) ...g
        ];
        return Column(children: [
          if (copies.isEmpty)
            Text(s.t('Duplicate illa', 'No duplicates', 'நகல்கள் இல்லை'),
                style: TextStyle(color: p.text)),
          for (final f in copies) row(f),
        ]);
      });

  Future<void> download() async {
    final id = VideoId.parseVideoId(link.text.trim());
    if (id != null) return youtube(id);
    final uri = Uri.tryParse(link.text.trim());
    final last = (uri == null || uri.pathSegments.isEmpty)
        ? ''
        : uri.pathSegments.last;
    final ext = last.split('.').last.toLowerCase();
    if (uri == null || !uri.scheme.startsWith('http') || !media.contains(ext)) {
      say(s.invalidLink);
      return;
    }
    final safe = last.replaceAll(RegExp(r'[^\w.\- ]'), '_');
    final name = safe.length > 80 ? safe.substring(safe.length - 80) : safe;
    final ct = CancelToken();
    setState(() {
      token = ct;
      progress = null;
    });
    File? part;
    try {
      final dir = await folder();
      final path = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$name';
      part = File('$path.part');
      final res = await Dio().downloadUri(uri, part.path, cancelToken: ct,
          onReceiveProgress: (got, total) {
        if (mounted && total > 0) setState(() => progress = got / total);
      });
      final type = res.headers.value('content-type') ?? '';
      if (type.startsWith('text/') || type.contains('json')) {
        throw FormatException(s.notMediaFile);
      }
      await part.rename(path);
      link.clear();
      say(s.save);
    } catch (e) {
      if (part != null && await part.exists()) await part.delete();
      say(ct.isCancelled ? s.downloadCancelled : s.downloadFailed);
    } finally {
      if (mounted) setState(() => token = null);
      await load();
    }
  }

  String id(File f) => f.uri.pathSegments.last;
  String title(File f) {
    final n = id(f);
    final i = n.lastIndexOf('.');
    return i < 0 ? n : n.substring(0, i);
  }

  bool isAudio(File f) =>
      ['mp3', 'm4a', 'wav', 'flac', 'ogg', 'aac']
          .contains(id(f).split('.').last.toLowerCase());

  List<File> pick(List<String> names) => [
        for (final n in names) ...allFiles.where((f) => id(f) == n)
      ];

  Future<void> play(File f, [List<File>? from]) async {
    recent.remove(id(f));
    recent.insert(0, id(f));
    if (recent.length > 20) recent.removeLast();
    save();
    if (!isAudio(f)) {
      await player.pause();
      final r = await OpenFilex.open(f.path);
      if (r.type != ResultType.done) say(s.noAppToOpen);
      return;
    }
    queue = (from ?? allFiles).where(isAudio).toList();
    var index = queue.indexWhere((x) => x.path == f.path);
    if (index < 0) {
      queue = [f];
      index = 0;
    }
    setState(() => current = f);
    try {
      await player.setAudioSource(
        ConcatenatingAudioSource(children: [
          for (final x in queue)
            AudioSource.file(x.path,
                tag: MediaItem(
                    id: x.path, title: title(x), artist: 'Aira Music')),
        ]),
        initialIndex: index,
      );
      await applyModes();
      player.play();
    } catch (_) {
      say(s.cantPlay);
    }
  }

  Future<void> applyModes() async {
    await player.setLoopMode(
        const [LoopMode.off, LoopMode.all, LoopMode.one][repeatMode]);
    if (shuffle) await player.shuffle();
    await player.setShuffleModeEnabled(shuffle);
  }

  void skip(int step) {
    if (step > 0) {
      player.seekToNext();
    } else {
      player.seekToPrevious();
    }
  }

  Future<String?> ask(String heading, [String value = '']) {
    final input = TextEditingController(text: value);
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(heading),
        content: TextField(controller: input, autofocus: true, maxLength: 30),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: Text(s.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(c, input.text.trim()),
              child: Text(s.ok)),
        ],
      ),
    );
  }

  Future<void> login() async {
    final name = await ask(s.yourName, user);
    if (name == null || name.isEmpty) return;
    setState(() => user = name);
    await save();
  }

  Future<void> newPlaylist() async {
    final name = await ask(s.playlistName);
    if (name == null || name.isEmpty) return;
    if (playlists.containsKey(name)) {
      say(s.playlistExists);
      return;
    }
    setState(() => playlists[name] = []);
    await save();
  }

  Future<void> remove(File f) async {
    if (current?.path == f.path) {
      await player.stop();
      current = null;
    }
    recent.remove(id(f));
    for (final list in playlists.values) {
      list.remove(id(f));
    }
    if (await f.exists()) await f.delete();
    await save();
    await load();
  }

  void sheet(Widget Function(BuildContext) body) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: p.card,
        builder: (c) => ValueListenableBuilder<int>(
          valueListenable: tick,
          builder: (c, _, __) => Padding(
            padding: EdgeInsets.fromLTRB(
                20, 0, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
            child: SingleChildScrollView(child: body(c)),
          ),
        ),
      );

  void more(File f) => sheet((c) => Column(children: [
        if (playlists.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(s.noPlaylistYet),
          ),
        for (final name in playlists.keys)
          ListTile(
            leading: Icon(Icons.playlist_add, color: p.accent),
            title: Text('$name${s.addToPlaylist}'),
            onTap: () {
              final added = !playlists[name]!.contains(id(f));
              if (added) playlists[name]!.add(id(f));
              save();
              Navigator.pop(c);
              setState(() {});
              say(added ? s.added : s.alreadyInPlaylist);
            },
          ),
        ListTile(
          leading: Icon(Icons.delete_outline, color: p.accent),
          title: Text(s.delete),
          onTap: () {
            Navigator.pop(c);
            remove(f);
          },
        ),
      ]));

  void addLink() => sheet((c) => Column(children: [
        TextField(
          controller: link,
          enabled: token == null,
          decoration: InputDecoration(
            labelText: s.linkLabel,
            suffixIcon: IconButton(
                onPressed: paste, icon: Icon(Icons.paste, color: p.accent)),
          ),
        ),
        SwitchListTile(
          title: Text(s.audioOnlyLabel),
          activeColor: p.accent,
          value: audioOnly,
          onChanged:
              token == null ? (v) => setState(() => audioOnly = v) : null,
        ),
        if (token != null) ...[
          LinearProgressIndicator(value: progress, color: p.accent),
          const SizedBox(height: 8),
          Text(progress == null
              ? s.downloading
              : '${(progress! * 100).toStringAsFixed(0)}%'),
          TextButton(
              onPressed: () => token?.cancel(), child: Text(s.cancel)),
        ] else
          FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: p.accentDeep,
                  foregroundColor: Colors.white),
              onPressed: () {
                setState(() => message = '');
                download();
              },
              icon: const Icon(Icons.download),
              label: Text(s.download)),
        if (message.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(message, textAlign: TextAlign.center),
          ),
      ]));

  void settings() => sheet((c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            logo(36),
            const SizedBox(width: 10),
            Text(s.settings, style: Theme.of(c).textTheme.titleLarge),
          ]),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 0; i < 5; i++)
              GestureDetector(
                onTap: () {
                  setState(() => accentIndex = i);
                  widget.onChange(widget.lang, widget.dark);
                  save();
                },
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: accentLight[i],
                  child: accentIndex == i
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ]),
          const SizedBox(height: 16),
          Text(s.language,
              style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final e in [
            ('tanglish', 'Tanglish'),
            ('en', 'English'),
            ('ta', 'தமிழ்'),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                widget.lang == e.$1
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: p.accent,
              ),
              title: Text(e.$2),
              onTap: () {
                widget.onChange(e.$1, widget.dark);
                Navigator.pop(c);
              },
            ),
          const Divider(),
          Text(s.theme,
              style: TextStyle(color: p.sub, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final e in [
            (true, 'Dark', s.dark),
            (false, 'Light', s.light),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                widget.dark == e.$1
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: p.accent,
              ),
              title: Text(e.$3),
              onTap: () {
                widget.onChange(widget.lang, e.$1);
                Navigator.pop(c);
              },
            ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: p.accent,
            title: Text(s.bgRun),
            subtitle: Text(s.bgRunSub),
            value: bgRunning,
            onChanged: (v) async {
              await _toggleBackground(v);
              await save();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.picture_in_picture_alt, color: p.accent),
            title: Text(s.overlayPerm),
            subtitle: Text(s.overlaySub),
            onTap: _requestOverlayPermission,
          ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeColor: p.accent,
            title: Text(s.ytDefaultAudio),
            value: audioOnly,
            onChanged: (v) {
              setState(() => audioOnly = v);
              save();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.history, color: p.accent),
            title: Text(s.clearRecent),
            onTap: () {
              setState(() => recent.clear());
              save();
              Navigator.pop(c);
            },
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.system_update, color: p.accent),
            title: Text(s.checkUpdate),
            subtitle: Text('v$appVersion'),
            onTap: () {
              Navigator.pop(c);
              _checkUpdate(silent: false);
            },
          ),
        ],
      ));

  Widget logo(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: p.grad,
          borderRadius: BorderRadius.circular(size / 4),
          boxShadow: [
            BoxShadow(
                color: p.accent.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              'A',
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.55,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            Positioned(
              right: size * 0.14,
              bottom: size * 0.12,
              child: Icon(
                Icons.music_note,
                color: Colors.white.withValues(alpha: 0.9),
                size: size * 0.32,
              ),
            ),
          ],
        ),
      );

  Widget _promoIcon() => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          gradient: p.grad,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.campaign, color: Colors.white, size: 28),
      );

  Widget promoBanner() {
    if (!_promoVisible) return const SizedBox.shrink();
    final pr = promo!;
    final title = (pr['title'] ?? '').toString();
    final msg = (pr['message'] ?? '').toString();
    final label = (pr['label'] ?? s.promoAd).toString();
    final btn = (pr['button'] ?? s.promoOpen).toString();
    final url = (pr['url'] ?? '').toString();
    final img = (pr['image'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.accent.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: url.isEmpty ? null : _openPromoUrl,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (img.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(img,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _promoIcon()),
                )
              else
                _promoIcon(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(),
                        style: TextStyle(
                            color: p.accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8)),
                    const SizedBox(height: 2),
                    Text(title,
                        style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 14)),
                    if (msg.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(msg,
                            style: TextStyle(color: p.sub, fontSize: 12)),
                      ),
                    if (url.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(btn,
                            style: TextStyle(
                                color: p.accent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12)),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.close, size: 18, color: p.sub),
                onPressed: _dismissPromo,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget art(File? f, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: p.artBg,
            borderRadius: BorderRadius.circular(size / 6)),
        child: Icon(
            f == null || isAudio(f) ? Icons.music_note : Icons.movie,
            color: p.accent,
            size: size / 2),
      );

  Widget playButton(double size) => StreamBuilder<bool>(
        stream: player.playingStream,
        builder: (c, snap) {
          final on = snap.data ?? false;
          return IconButton(
              iconSize: size,
              color: p.accent,
              onPressed: () => on ? player.pause() : player.play(),
              icon: Icon(on ? Icons.pause_circle_filled : Icons.play_circle_fill));
        },
      );

  String clock(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  void toggleFavorite(File f) {
    final list = playlists.putIfAbsent('Favorites', () => []);
    setState(() {
      if (!list.remove(id(f))) list.add(id(f));
    });
    save();
  }

  void showQueue() => sheet((c) => Column(children: [
        for (var i = 0; i < queue.length; i++)
          ListTile(
            leading: Icon(
                queue[i].path == current?.path
                    ? Icons.graphic_eq
                    : Icons.music_note,
                color: p.accent),
            title: Text(title(queue[i]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.text)),
            onTap: () {
              player.seek(Duration.zero, index: i);
              player.play();
              Navigator.pop(c);
            },
          ),
      ]));

  Widget tool(IconData icon, VoidCallback onTap,
          [bool on = false, double size = 28]) =>
      IconButton(
          iconSize: size,
          color: on ? const Color(0xFFD8B4FE) : Colors.white,
          onPressed: onTap,
          icon: Icon(icon));

  void fullPlayer() => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<int>(
          valueListenable: tick,
          builder: (c, _, __) {
            final f = current;
            return Scaffold(
              backgroundColor: const Color(0xFF0D0B14),
              body: MovingBackground(
                playing: player.playingStream,
                hue: f == null ? 265 : (title(f).hashCode % 360).toDouble(),
                child: SafeArea(
                  child: f == null
                      ? Center(child: tool(Icons.close, () => Navigator.pop(c)))
                      : playerBody(c, f),
                ),
              ),
            );
          },
        ),
      ));

  Widget playerBody(BuildContext c, File f) {
    final liked = playlists['Favorites']?.contains(id(f)) ?? false;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Row(children: [
          tool(Icons.keyboard_arrow_down, () => Navigator.pop(c), false, 34),
          const Spacer(),
          tool(sleepMinutes != 0 ? Icons.timer : Icons.timer_outlined,
              sleepDialog, sleepMinutes != 0),
          tool(Icons.more_vert, () => more(f)),
        ]),
        const SizedBox(height: 16),
        art(f, 260),
        const SizedBox(height: 24),
        Text(title(f),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600)),
        const Text('Aira Music', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          tool(Icons.queue_music, showQueue),
          tool(liked ? Icons.favorite : Icons.favorite_border,
              () => toggleFavorite(f), liked),
          tool(Icons.add, () => more(f)),
        ]),
        StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (c, snap) {
            final total = player.duration ?? Duration.zero;
            final max = total.inMilliseconds > 0
                ? total.inMilliseconds.toDouble()
                : 1.0;
            final now = snap.data ?? Duration.zero;
            return Column(children: [
              Slider(
                  value: now.inMilliseconds.toDouble().clamp(0.0, max),
                  max: max,
                  activeColor: Colors.white,
                  inactiveColor: Colors.white24,
                  onChanged: (v) =>
                      player.seek(Duration(milliseconds: v.round()))),
              Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(clock(now),
                        style: const TextStyle(color: Colors.white70)),
                    Text(clock(total),
                        style: const TextStyle(color: Colors.white70)),
                  ]),
            ]);
          },
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          tool(Icons.shuffle, () {
            setState(() => shuffle = !shuffle);
            applyModes();
            save();
          }, shuffle),
          tool(Icons.skip_previous, () => skip(-1), false, 40),
          IconTheme(
              data: const IconThemeData(color: Colors.white),
              child: playButton(64)),
          tool(Icons.skip_next, () => skip(1), false, 40),
          tool(repeatMode == 2 ? Icons.repeat_one : Icons.repeat, () {
            setState(() => repeatMode = (repeatMode + 1) % 3);
            applyModes();
            save();
          }, repeatMode != 0),
        ]),
        StreamBuilder<double>(
          stream: player.volumeStream,
          builder: (c, snap) => Row(children: [
            const Icon(Icons.volume_down, color: Colors.white70),
            Expanded(
                child: Slider(
                    value: (snap.data ?? 1).clamp(0.0, 1.0),
                    activeColor: Colors.white70,
                    inactiveColor: Colors.white24,
                    onChanged: player.setVolume)),
            const Icon(Icons.volume_up, color: Colors.white70),
          ]),
        ),
      ]),
    );
  }

  Widget row(File f, [List<File>? from]) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: art(f, 52),
      title: Text(title(f),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.text, fontWeight: FontWeight.w500)),
      subtitle: Text(
          '${(f.lengthSync() / 1048576).toStringAsFixed(1)} MB',
          style: TextStyle(color: p.sub)),
      trailing: IconButton(
          onPressed: () => more(f),
          icon: Icon(Icons.more_vert, color: p.sub)),
      onTap: () => play(f, from),
    );
  }

  Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(text,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: p.text)),
      );

  Widget grid() => playlists.isEmpty
      ? Text(s.noPlaylistYet, style: TextStyle(color: p.sub))
      : GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            for (final e in playlists.entries)
              Card(
                color: p.card,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => sheet((c) {
                    final songs = pick(playlists[e.key] ?? []);
                    return Column(children: [
                      Text(e.key,
                          style: Theme.of(c)
                              .textTheme
                              .titleLarge
                              ?.copyWith(color: p.text)),
                      if (songs.isEmpty)
                        Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(s.addPlaylistHint,
                                style: TextStyle(color: p.sub))),
                      for (final f in songs) row(f, songs),
                      TextButton(
                          onPressed: () {
                            Navigator.pop(c);
                            setState(() => playlists.remove(e.key));
                            save();
                          },
                          child: Text(s.deletePlaylist)),
                    ]);
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              gradient: p.grad,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.queue_music,
                                color: Colors.white, size: 32),
                          ),
                          const Spacer(),
                          Text(e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: p.text, fontWeight: FontWeight.w600)),
                          Text(s.songs(e.value.length),
                              style: TextStyle(color: p.sub)),
                        ]),
                  ),
                ),
              ),
          ],
        );

  List<File> get filteredLibrary {
    var list = List<File>.from(allFiles);
    if (search.trim().isNotEmpty) {
      final q = search.toLowerCase();
      list = list.where((f) => title(f).toLowerCase().contains(q)).toList();
    }
    if (sortBy == 'name') {
      list.sort((a, b) =>
          title(a).toLowerCase().compareTo(title(b).toLowerCase()));
    } else if (sortBy == 'size') {
      list.sort((a, b) => b.lengthSync().compareTo(a.lengthSync()));
    } else {
      list.sort(
          (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    }
    return list;
  }

  List<Widget> page() {
    final played = pick(recent);
    if (tab == 1) {
      final lib = filteredLibrary;
      return [
        heading(s.library),
        TextField(
          controller: searchCtrl,
          onChanged: (v) => setState(() => search = v),
          decoration: InputDecoration(
            hintText: s.searchHint,
            prefixIcon: Icon(Icons.search, color: p.accent),
            suffixIcon: search.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      searchCtrl.clear();
                      setState(() => search = '');
                    })
                : null,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final e in [
            ('newest', s.sortNewest),
            ('name', s.sortName),
            ('size', s.sortSize),
          ])
            ChoiceChip(
                label: Text(e.$2),
                selected: sortBy == e.$1,
                selectedColor: p.accent,
                onSelected: (_) => setState(() => sortBy = e.$1)),
        ]),
        const SizedBox(height: 8),
        if (lib.isEmpty) Text(s.plusHint, style: TextStyle(color: p.sub)),
        OutlinedButton.icon(
            onPressed: importSongs,
            icon: const Icon(Icons.library_add),
            label: Text(s.t('Phone songs serkka', 'Add songs from phone',
                'போனில் உள்ள பாடல்களைச் சேர்'))),
        TextButton.icon(
            onPressed: findDuplicates,
            icon: const Icon(Icons.content_copy),
            label: const Text('Duplicates')),
        for (final f in lib) row(f),
      ];
    }
    if (tab == 2) {
      return [
        heading(s.playlist),
        grid(),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
                foregroundColor: p.accent,
                side: BorderSide(color: p.accent)),
            onPressed: newPlaylist,
            icon: const Icon(Icons.add),
            label: Text(s.newPlaylist)),
      ];
    }
    if (tab == 3) {
      return [
        heading(s.me),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.person, color: p.accent),
          title: Text(user.isEmpty ? s.notLoggedIn : user,
              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
          subtitle: Text(s.filesPlaylists(files.length, playlists.length),
              style: TextStyle(color: p.sub)),
        ),
        if (user.isEmpty)
          Text(s.loginToPersonalize,
              style: TextStyle(color: p.sub, fontSize: 12)),
        const SizedBox(height: 8),
        OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: p.accent,
                side: BorderSide(color: p.accent)),
            onPressed: user.isEmpty
                ? login
                : () {
                    setState(() => user = '');
                    save();
                  },
            child: Text(user.isEmpty ? s.login : s.logout)),
      ];
    }
    final hour = DateTime.now().hour;
    final last = played.isEmpty ? null : played.first;
    final shown = (played.isEmpty ? allFiles : played)
        .where((f) => filter == 'All' || (filter == 'Audio') == isAudio(f))
        .toList();
    return [
      const SizedBox(height: 8),
      Row(children: [
        logo(40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.greet(hour),
                  style: TextStyle(color: p.sub, fontSize: 12)),
              Text(s.hello(user),
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
            ],
          ),
        ),
      ]),
      const SizedBox(height: 16),
      if (last != null)
        Container(
          decoration: BoxDecoration(
            gradient: p.grad,
            borderRadius: BorderRadius.circular(18),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: art(last, 52),
            title: Text(title(last),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            subtitle: Text(s.recentlyPlayed,
                style: const TextStyle(color: Colors.white70)),
            trailing: const Icon(Icons.play_circle_fill,
                color: Colors.white, size: 34),
            onTap: () => play(last),
          ),
        ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        for (final e in [
          ('All', s.all),
          ('Audio', s.audio),
          ('Video', s.video),
        ])
          ChoiceChip(
              label: Text(e.$2),
              selected: filter == e.$1,
              selectedColor: p.accent,
              onSelected: (_) => setState(() => filter = e.$1)),
      ]),
      heading(s.yourPlaylists),
      grid(),
      heading(played.isEmpty ? s.downloads : s.recentlyPlayed),
      for (final f in shown) row(f),
      promoBanner(),
      const SizedBox(height: 72),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final now = current;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.bg,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            logo(26),
            const SizedBox(width: 8),
            Text(s.title,
                style: TextStyle(
                    color: p.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ],
        ),
        leading: IconButton(
            tooltip: s.settings,
            onPressed: settings,
            icon: Icon(Icons.settings_outlined, color: p.text)),
        actions: [
          IconButton(
              tooltip: s.login,
              onPressed: login,
              icon: Icon(Icons.account_circle_outlined, color: p.text)),
        ],
      ),
      body: tab == 4
          ? PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) async {
                if (didPop) return;
                if (await onAir!.canGoBack()) {
                  await onAir!.goBack();
                } else {
                  openTab(0);
                }
              },
              child: WebViewWidget(controller: onAir!),
            )
          : MovingBackground(
              playing: player.playingStream,
              hue: HSLColor.fromColor(p.accentDeep).hue,
              strength: 0.22,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: page()),
            ),
      floatingActionButton: tab == 4 ? null : FloatingActionButton(
          backgroundColor: p.accentDeep,
          foregroundColor: Colors.white,
          tooltip: s.download,
          onPressed: addLink,
          child: const Icon(Icons.add)),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (now != null)
          Material(
            color: p.card,
            elevation: 8,
            child: ListTile(
              onTap: fullPlayer,
              leading: art(now, 40),
              title: Text(title(now),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
              trailing: playButton(30),
            ),
          ),
        NavigationBar(
          backgroundColor: p.card,
          indicatorColor: p.accent.withValues(alpha: 0.25),
          selectedIndex: const [0, 1, 4, 2, 3].indexOf(tab),
          onDestinationSelected: (i) => openTab(const [0, 1, 4, 2, 3][i]),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.music_note), label: s.music),
            NavigationDestination(
                icon: const Icon(Icons.library_music), label: s.library),
            const NavigationDestination(
                icon: Icon(Icons.sensors), label: 'On-Air'),
            NavigationDestination(
                icon: const Icon(Icons.queue_music), label: s.playlist),
            NavigationDestination(
                icon: const Icon(Icons.person), label: s.me),
          ],
        ),
      ]),
    );
  }
}

// Soft colour blobs that drift slowly while a song is playing
class MovingBackground extends StatefulWidget {
  const MovingBackground(
      {super.key,
      required this.playing,
      required this.hue,
      this.strength = 0.65,
      required this.child});
  final Stream<bool> playing;
  final double hue;
  final double strength;
  final Widget child;
  @override
  State<MovingBackground> createState() => _MovingBackgroundState();
}

class _MovingBackgroundState extends State<MovingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController move =
      AnimationController(vsync: this, duration: const Duration(seconds: 12));
  StreamSubscription<bool>? sub;

  @override
  void initState() {
    super.initState();
    sub = widget.playing.listen((on) {
      if (on) {
        move.repeat(reverse: true);
      } else {
        move.stop();
      }
    });
  }

  @override
  void dispose() {
    sub?.cancel();
    move.dispose();
    super.dispose();
  }

  Widget blob(double x, double y, double hue) => Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: Alignment(x, y), radius: 1.1, colors: [
              HSLColor.fromAHSL(widget.strength, hue % 360, 0.7, 0.45).toColor(),
              Colors.transparent,
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Stack(children: [
        AnimatedBuilder(
          animation: move,
          builder: (_, __) {
            final t = Curves.easeInOut.transform(move.value) * 2 - 1;
            return Stack(children: [
              blob(t, -0.6, widget.hue),
              blob(-t, 0.7, widget.hue + 70),
              blob(0.8, t, widget.hue - 60),
            ]);
          },
        ),
        Positioned.fill(child: widget.child),
      ]);
}

class Intro extends StatefulWidget {
  const Intro({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> with SingleTickerProviderStateMixin {
  late final AnimationController run = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    run.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    run.dispose();
    super.dispose();
  }

  // value of one part of the timeline, from 0 to 1
  double part(double from, double to) =>
      Interval(from, to, curve: Curves.easeOutCubic).transform(run.value);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        body: AnimatedBuilder(
          animation: run,
          builder: (_, __) => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Opacity(
                opacity: part(0, 0.3),
                child: Transform.scale(
                  scale: 0.7 + 0.3 * part(0, 0.45),
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF7C3AED), Color(0xFFF43F5E)]),
                      boxShadow: const [
                        BoxShadow(color: Color(0x807C3AED), blurRadius: 40)
                      ],
                    ),
                    child: const Icon(Icons.music_note,
                        color: Colors.white, size: 60),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: part(0.3, 0.65),
                child: const Text('Aira Music',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
              ),
              const SizedBox(height: 8),
              Opacity(
                opacity: part(0.55, 0.9),
                child: const Text('by Abishkuna',
                    style:
                        TextStyle(color: Colors.white54, letterSpacing: 2)),
              ),
            ]),
          ),
        ),
      );
}
