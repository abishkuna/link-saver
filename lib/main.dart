import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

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

  String get title => t('Link Saver', 'Link Saver', 'லிங்க் சேவர்');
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
  String get localSongs => t('Phone-ல உள்ள songs', 'Local songs on phone', 'போனில் உள்ள பாடல்கள்');
  String get loadLocal => t('Local songs load pannu', 'Load local songs', 'உள்ளூர் பாடல்களை ஏற்று');
  String get localPermDenied => t('Audio permission kudukkala',
      'Audio permission denied', 'ஆடியோ அனுமதி மறுக்கப்பட்டது');
  String get localLoaded => t('Local songs serthachu', 'Local songs loaded', 'உள்ளூர் பாடல்கள் ஏற்றப்பட்டன');
  String get localEmpty => t('Phone-ல song illa', 'No songs on phone', 'போனில் பாடல்கள் இல்லை');
  String get localBadge => t('Local', 'Local', 'உள்ளூர்');
  String get savedBadge => t('Saved', 'Saved', 'சேமிப்பு');

  String get plusHint => t('+ button amukki link podunga',
      'Tap + to add a link', '+ அழுத்தி இணைப்பை சேர்க்கவும்');
  String filesPlaylists(int f, int p) =>
      t('$f files, $p playlists', '$f files, $p playlists', '$f கோப்புகள், $p பிளேலிஸ்ட்கள்');
}

// ── Palette ───────────────────────────────────────────────────
class Palette {
  final bool dark;
  Palette(this.dark);
  Color get bg => dark ? const Color(0xFF141416) : const Color(0xFFF4F4F6);
  Color get card => dark ? const Color(0xFF202024) : const Color(0xFFFFFFFF);
  Color get gold => dark ? const Color(0xFFCBA87C) : const Color(0xFFB8860B);
  Color get artBg => dark ? const Color(0xFF3A322A) : const Color(0xFFEFE4D2);
  Color get text => dark ? Colors.white : const Color(0xFF1A1A1A);
  Color get sub => dark ? Colors.white60 : Colors.black54;
}

// ── Foreground Task callback ──────────────────────────────────
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(TaskHandler());
}

class TaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}
  @override
  void onRepeatEvent(DateTime timestamp) {}
  @override
  Future<void> onDestroy(DateTime timestamp) async {}
  @override
  void onReceiveData(Object data) {}
}

// ── Main ──────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.example.link_saver.audio',
    androidNotificationChannelName: 'Music Playback',
    androidNotificationOngoing: true,
  );
  FlutterForegroundTask.initCommunicationPort();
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

  void change(String l, bool d) => setState(() {
        lang = l;
        dark = d;
      });

  @override
  Widget build(BuildContext context) {
    final p = Palette(dark);
    return MaterialApp(
      title: 'Link Saver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: p.gold,
          brightness: dark ? Brightness.dark : Brightness.light,
          surface: p.bg,
        ),
        scaffoldBackgroundColor: p.bg,
        appBarTheme: AppBarTheme(backgroundColor: p.bg, foregroundColor: p.text),
        cardTheme: CardTheme(color: p.card),
      ),
      home: Home(onChange: change, lang: lang, dark: dark),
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

class _HomeState extends State<Home> {
  final link = TextEditingController();
  final player = AudioPlayer();
  final tick = ValueNotifier<int>(0);
  final query = OnAudioQuery();

  List<File> files = [];       // app-இன் saved folder
  List<File> localFiles = [];  // phone-ல உள்ள local songs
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

  S get s => S(widget.lang);
  Palette get p => Palette(widget.dark);

  // All playable files = saved + local
  List<File> get allFiles => [...files, ...localFiles];

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    tick.value++;
  }

  @override
  void initState() {
    super.initState();
    _initForeground();
    start();
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed) skip(1);
    });
  }

  Future<void> _initForeground() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'link_saver_bg',
        channelName: 'Link Saver',
        channelDescription: 'Background service',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(60000),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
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
        notificationTitle: 'Link Saver running',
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

  Future<void> _loadLocalSongs() async {
    final status = await Permission.audio.request();
    if (!status.isGranted) {
      say(s.localPermDenied);
      return;
    }
    try {
      final songs = await query.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
      );
      final list = <File>[];
      for (final song in songs) {
        final path = song.data;
        if (path.isNotEmpty && File(path).existsSync()) {
          list.add(File(path));
        }
      }
      if (list.isEmpty) {
        say(s.localEmpty);
      } else {
        setState(() => localFiles = list);
        say('${s.localLoaded}: ${list.length}');
      }
    } catch (e) {
      say('Local songs load aagala: $e');
    }
  }

  @override
  void dispose() {
    player.stop();
    player.dispose();
    link.dispose();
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
      recent = List<String>.from(d['recent'] ?? []);
      playlists = (d['playlists'] as Map? ?? {})
          .map((k, v) => MapEntry(k as String, List<String>.from(v)));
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

      StreamManifest? manifest;
      try {
        manifest = await yt.videos.streams.getManifest(
          id,
          ytClients: [YoutubeApiClient.androidSdkless],
        );
      } catch (_) {
        manifest = await yt.videos.streams.getManifest(
          id,
          ytClients: [YoutubeApiClient.visionOs],
        );
      }

      final StreamInfo info = audioOnly
          ? manifest.audioOnly
              .where((st) => st.container == StreamContainer.mp4)
              .withHighestBitrate()
          : manifest.muxed.bestQuality;
      final ext = audioOnly ? 'm4a' : info.container.name;
      final title = videoTitle.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '_');
      final short = title.length > 60 ? title.substring(0, 60) : title;
      final dir = await folder();
      final path = '${dir.path}/${short}_$id.$ext';
      part = File('$path.part');
      sink = part.openWrite();
      var got = 0;
      await for (final chunk in yt.videos.streams.get(info)) {
        if (ct.isCancelled) throw const FormatException('Cancelled');
        sink.add(chunk);
        got += chunk.length;
        if (mounted) setState(() => progress = got / info.size.totalBytes);
      }
      await sink.close();
      sink = null;
      await part.rename(path);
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
      ['mp3', 'm4a', 'wav', 'flac', 'ogg', 'aac'].contains(id(f).split('.').last.toLowerCase());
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
    setState(() => current = f);
    try {
      await player.setAudioSource(
        AudioSource.file(
          f.path,
          tag: MediaItem(
            id: f.path,
            title: title(f),
            artist: 'Link Saver',
          ),
        ),
      );
      player.play();
    } catch (_) {
      say(s.cantPlay);
    }
  }

  void skip(int step) {
    if (queue.isEmpty || current == null) return;
    final i = queue.indexWhere((f) => f.path == current!.path);
    if (i >= 0) play(queue[(i + step) % queue.length], queue);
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
            leading: const Icon(Icons.playlist_add),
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
          leading: const Icon(Icons.delete_outline),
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
                onPressed: paste, icon: Icon(Icons.paste, color: p.gold)),
          ),
        ),
        SwitchListTile(
          title: Text(s.audioOnlyLabel),
          value: audioOnly,
          onChanged:
              token == null ? (v) => setState(() => audioOnly = v) : null,
        ),
        if (token != null) ...[
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 8),
          Text(progress == null
              ? s.downloading
              : '${(progress! * 100).toStringAsFixed(0)}%'),
          TextButton(
              onPressed: () => token?.cancel(), child: Text(s.cancel)),
        ] else
          FilledButton.icon(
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
          Text(s.settings, style: Theme.of(c).textTheme.titleLarge),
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
                color: p.gold,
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
                color: p.gold,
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
            leading: Icon(Icons.picture_in_picture_alt, color: p.gold),
            title: Text(s.overlayPerm),
            subtitle: Text(s.overlaySub),
            onTap: _requestOverlayPermission,
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.folder_open, color: p.gold),
            title: Text(s.loadLocal),
            subtitle: Text(s.localSongs),
            onTap: () async {
              Navigator.pop(c);
              await _loadLocalSongs();
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.ytDefaultAudio),
            value: audioOnly,
            onChanged: (v) {
              setState(() => audioOnly = v);
              save();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.history, color: p.gold),
            title: Text(s.clearRecent),
            onTap: () {
              setState(() => recent.clear());
              save();
              Navigator.pop(c);
            },
          ),
        ],
      ));

  Widget art(File? f, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: p.artBg,
            borderRadius: BorderRadius.circular(size / 8)),
        child: Icon(
            f == null || isAudio(f) ? Icons.music_note : Icons.movie,
            color: p.gold,
            size: size / 2),
      );

  Widget playButton(double size) => StreamBuilder<bool>(
        stream: player.playingStream,
        builder: (c, snap) {
          final on = snap.data ?? false;
          return IconButton(
              iconSize: size,
              color: p.text,
              onPressed: () => on ? player.pause() : player.play(),
              icon: Icon(on ? Icons.pause : Icons.play_arrow));
        },
      );

  void fullPlayer() => sheet((c) {
        final f = current;
        if (f == null) return const SizedBox();
        return Column(children: [
          art(f, 240),
          const SizedBox(height: 24),
          Text(title(f),
              maxLines: 2,
              textAlign: TextAlign.center,
              style: Theme.of(c)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: p.text)),
          StreamBuilder<Duration>(
            stream: player.positionStream,
            builder: (c, snap) {
              final max = (player.duration?.inMilliseconds ?? 1).toDouble();
              final pos = (snap.data?.inMilliseconds ?? 0)
                  .toDouble()
                  .clamp(0.0, max);
              return Slider(
                  value: pos,
                  max: max,
                  activeColor: p.gold,
                  onChanged: (v) =>
                      player.seek(Duration(milliseconds: v.round())));
            },
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                iconSize: 40,
                color: p.text,
                onPressed: () => skip(-1),
                icon: const Icon(Icons.skip_previous)),
            playButton(60),
            IconButton(
                iconSize: 40,
                color: p.text,
                onPressed: () => skip(1),
                icon: const Icon(Icons.skip_next)),
          ]),
        ]);
      });

  Widget row(File f, [List<File>? from]) {
    final isLocal = localFiles.any((lf) => lf.path == f.path);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: art(f, 52),
      title: Text(title(f),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.text)),
      subtitle: Text(
          '${(f.lengthSync() / 1048576).toStringAsFixed(1)} MB${isLocal ? ' · ${s.localBadge}' : ''}',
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
                fontWeight: FontWeight.w600,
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
                child: InkWell(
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
                          art(null, 64),
                          const Spacer(),
                          Text(e.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.text)),
                          Text(s.songs(e.value.length),
                              style: TextStyle(color: p.sub)),
                        ]),
                  ),
                ),
              ),
          ],
        );

  List<Widget> page() {
    final played = pick(recent);
    if (tab == 1) {
      return [
        heading(s.library),
        if (allFiles.isEmpty)
          Text(s.plusHint, style: TextStyle(color: p.sub)),
        for (final f in allFiles) row(f),
      ];
    }
    if (tab == 2) {
      return [
        heading(s.playlist),
        grid(),
        const SizedBox(height: 12),
        OutlinedButton.icon(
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
          leading: Icon(Icons.person, color: p.gold),
          title: Text(user.isEmpty ? s.notLoggedIn : user,
              style: TextStyle(color: p.text)),
          subtitle: Text(s.filesPlaylists(files.length, playlists.length),
              style: TextStyle(color: p.sub)),
        ),
        if (user.isEmpty)
          Text(s.loginToPersonalize,
              style: TextStyle(color: p.sub, fontSize: 12)),
        const SizedBox(height: 8),
        OutlinedButton(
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
      const SizedBox(height: 12),
      Text(s.greet(hour), style: TextStyle(color: p.sub)),
      Text(s.hello(user),
          style: TextStyle(
              fontSize: 26, fontWeight: FontWeight.w600, color: p.text)),
      const SizedBox(height: 16),
      if (last != null)
        Card(
          color: p.card,
          margin: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: art(last, 56),
            title: Text(title(last),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.text)),
            subtitle: Text(s.recentlyPlayed, style: TextStyle(color: p.sub)),
            trailing: Icon(Icons.play_arrow, color: p.gold),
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
              onSelected: (_) => setState(() => filter = e.$1)),
      ]),
      heading(s.yourPlaylists),
      grid(),
      heading(played.isEmpty ? s.downloads : s.recentlyPlayed),
      for (final f in shown) row(f),
      const SizedBox(height: 72),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final now = current;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.bg,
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
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: page()),
      floatingActionButton: FloatingActionButton(
          backgroundColor: p.gold,
          foregroundColor: widget.dark ? const Color(0xFF141416) : Colors.white,
          tooltip: s.download,
          onPressed: addLink,
          child: const Icon(Icons.add)),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (now != null)
          Material(
            color: p.card,
            child: ListTile(
              onTap: fullPlayer,
              leading: art(now, 40),
              title: Text(title(now),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text)),
              trailing: playButton(30),
            ),
          ),
        NavigationBar(
          backgroundColor: p.card,
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.music_note), label: s.music),
            NavigationDestination(
                icon: const Icon(Icons.library_music), label: s.library),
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
