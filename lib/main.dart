import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

const media = ['mp4', 'mkv', 'webm', 'mov', 'mp3', 'm4a', 'wav', 'jpg', 'jpeg', 'png'];
const gold = Color(0xFFCBA87C);
const bg = Color(0xFF141416);
const card = Color(0xFF202024);

void main() => runApp(MaterialApp(
      title: 'Link Saver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: gold, brightness: Brightness.dark, surface: bg),
        scaffoldBackgroundColor: bg,
      ),
      home: const Home(),
    ));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final link = TextEditingController();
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
  String user = '';
  String message = '';
  String filter = 'All';
  int tab = 0;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    tick.value++;
  }

  @override
  void initState() {
    super.initState();
    start();
    player.processingStateStream.listen((st) {
      if (st == ProcessingState.completed) skip(1);
    });
  }

  @override
  void dispose() {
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
      recent = List<String>.from(d['recent'] ?? []);
      playlists = (d['playlists'] as Map? ?? {})
          .map((k, v) => MapEntry(k as String, List<String>.from(v)));
    } catch (_) {}
    await load();
  }

  Future<void> save() async {
    await (await store()).writeAsString(jsonEncode({
      'user': user,
      'audioOnly': audioOnly,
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
      final video = await yt.videos.get(id);
      final manifest = await yt.videos.streams.getManifest(id);
      final StreamInfo info = audioOnly
          ? manifest.audioOnly
              .where((s) => s.container == StreamContainer.mp4)
              .withHighestBitrate()
          : manifest.muxed.bestQuality;
      final ext = audioOnly ? 'm4a' : info.container.name;
      final title = video.title.replaceAll(RegExp(r'[\\/:*?"<>|\n]'), '_');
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
      say('Saved');
    } catch (e) {
      await sink?.close();
      if (part != null && await part.exists()) await part.delete();
      say(ct.isCancelled
          ? 'Download niruthiyaachu'
          : 'YouTube download aagala: $e');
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
      say('.mp4, .mp3, .jpg madhiri mudiyura direct file link podunga');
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
      if (type.startsWith('text/')) {
        throw const FormatException('Not a media file');
      }
      await part.rename(path);
      link.clear();
      say('Saved');
    } catch (e) {
      if (part != null && await part.exists()) await part.delete();
      say(ct.isCancelled
          ? 'Download niruthiyaachu'
          : 'Download aagala. Link-um internet-um check pannunga');
    } finally {
      if (mounted) setState(() => token = null);
      await load();
    }
  }

  String id(File f) => f.uri.pathSegments.last;
  String title(File f) => id(f).substring(0, id(f).lastIndexOf('.'));
  bool isAudio(File f) =>
      ['mp3', 'm4a', 'wav'].contains(id(f).split('.').last.toLowerCase());
  List<File> pick(List<String> names) => [
        for (final n in names) ...files.where((f) => id(f) == n)
      ];

  Future<void> play(File f, [List<File>? from]) async {
    recent.remove(id(f));
    recent.insert(0, id(f));
    if (recent.length > 20) recent.removeLast();
    save();
    if (!isAudio(f)) {
      await player.pause();
      final r = await OpenFilex.open(f.path);
      if (r.type != ResultType.done) say('Indha file-a open panna app illa');
      return;
    }
    queue = (from ?? files).where(isAudio).toList();
    setState(() => current = f);
    try {
      await player.setFilePath(f.path);
      player.play();
    } catch (_) {
      say('Indha song play aagala');
    }
  }

  void skip(int step) {
    final i = queue.indexWhere((f) => f.path == current?.path);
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
              onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, input.text.trim()),
              child: const Text('OK')),
        ],
      ),
    );
  }

  Future<void> login() async {
    final name = await ask('Unga peru', user);
    if (name == null) return;
    setState(() => user = name);
    await save();
  }

  Future<void> newPlaylist() async {
    final name = await ask('Playlist peru');
    if (name == null || name.isEmpty) return;
    setState(() => playlists.putIfAbsent(name, () => []));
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
    await f.delete();
    await save();
    await load();
  }

  void sheet(Widget Function(BuildContext) body) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: card,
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
        for (final name in playlists.keys)
          ListTile(
            leading: const Icon(Icons.playlist_add),
            title: Text('$name-la serkka'),
            onTap: () {
              if (!playlists[name]!.contains(id(f))) {
                playlists[name]!.add(id(f));
              }
              save();
              Navigator.pop(c);
              setState(() {});
            },
          ),
        ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text('File-a delete pannu'),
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
            labelText: 'YouTube illa file link',
            suffixIcon: IconButton(
                onPressed: paste, icon: const Icon(Icons.paste)),
          ),
        ),
        SwitchListTile(
          title: const Text('YouTube: audio mattum (m4a)'),
          value: audioOnly,
          onChanged:
              token == null ? (v) => setState(() => audioOnly = v) : null,
        ),
        if (token != null) ...[
          LinearProgressIndicator(value: progress),
          TextButton(
              onPressed: () => token?.cancel(), child: const Text('Cancel')),
        ] else
          FilledButton.icon(
              onPressed: () {
                setState(() => message = '');
                download();
              },
              icon: const Icon(Icons.download),
              label: const Text('Download')),
        if (message.isNotEmpty)
          Padding(padding: const EdgeInsets.all(8), child: Text(message)),
      ]));

  void settings() => sheet((c) => Column(children: [
        SwitchListTile(
          title: const Text('YouTube default: audio mattum'),
          value: audioOnly,
          onChanged: (v) {
            setState(() => audioOnly = v);
            save();
          },
        ),
        ListTile(
          leading: const Icon(Icons.history),
          title: const Text('Recently played list-a clear pannu'),
          onTap: () {
            setState(() => recent.clear());
            save();
            Navigator.pop(c);
          },
        ),
      ]));

  Widget art(File? f, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: const Color(0xFF3A322A),
            borderRadius: BorderRadius.circular(size / 8)),
        child: Icon(
            f == null || isAudio(f) ? Icons.music_note : Icons.movie,
            color: gold,
            size: size / 2),
      );

  Widget playButton(double size) => StreamBuilder<bool>(
        stream: player.playingStream,
        builder: (c, snap) {
          final on = snap.data ?? false;
          return IconButton(
              iconSize: size,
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
              style: Theme.of(c).textTheme.titleLarge),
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
                  onChanged: (v) =>
                      player.seek(Duration(milliseconds: v.round())));
            },
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                iconSize: 40,
                onPressed: () => skip(-1),
                icon: const Icon(Icons.skip_previous)),
            playButton(60),
            IconButton(
                iconSize: 40,
                onPressed: () => skip(1),
                icon: const Icon(Icons.skip_next)),
          ]),
        ]);
      });

  Widget row(File f, [List<File>? from]) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: art(f, 52),
        title: Text(title(f), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${(f.lengthSync() / 1048576).toStringAsFixed(1)} MB'),
        trailing: IconButton(
            onPressed: () => more(f), icon: const Icon(Icons.more_vert)),
        onTap: () => play(f, from),
      );

  Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(text,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      );

  Widget grid() => playlists.isEmpty
      ? const Text('Innum playlist illa')
      : GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            for (final e in playlists.entries)
              Card(
                color: card,
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () => sheet((c) {
                    final songs = pick(playlists[e.key] ?? []);
                    return Column(children: [
                      Text(e.key, style: Theme.of(c).textTheme.titleLarge),
                      if (songs.isEmpty)
                        const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Song-oda 3 dot amukki serkkunga')),
                      for (final f in songs) row(f, songs),
                      TextButton(
                          onPressed: () {
                            Navigator.pop(c);
                            setState(() => playlists.remove(e.key));
                            save();
                          },
                          child: const Text('Playlist-a delete pannu')),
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
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('${e.value.length} songs',
                              style: const TextStyle(color: Colors.white60)),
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
        heading('Library'),
        if (files.isEmpty) const Text('+ button amukki link podunga'),
        for (final f in files) row(f),
      ];
    }
    if (tab == 2) {
      return [
        heading('Playlists'),
        grid(),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: newPlaylist,
            icon: const Icon(Icons.add),
            label: const Text('Pudhu playlist')),
      ];
    }
    if (tab == 3) {
      return [
        heading('Me'),
        ListTile(
          leading: const Icon(Icons.person),
          title: Text(user.isEmpty ? 'Login pannala' : user),
          subtitle: Text(
              '${files.length} files, ${playlists.length} playlists'),
        ),
        OutlinedButton(
            onPressed: user.isEmpty
                ? login
                : () {
                    setState(() => user = '');
                    save();
                  },
            child: Text(user.isEmpty ? 'Login' : 'Logout')),
      ];
    }
    final hour = DateTime.now().hour;
    final greet = hour < 12
        ? 'Good morning,'
        : (hour < 17 ? 'Good afternoon,' : 'Good evening,');
    final last = played.isEmpty ? null : played.first;
    final shown = (played.isEmpty ? files : played)
        .where((f) => filter == 'All' || (filter == 'Audio') == isAudio(f))
        .toList();
    return [
      const SizedBox(height: 12),
      Text(greet, style: const TextStyle(color: Colors.white60)),
      Text(user.isEmpty ? 'Hello' : 'Hello, $user',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16),
      if (last != null)
        Card(
          color: card,
          margin: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: art(last, 56),
            title: Text(title(last),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: const Text('Recently played'),
            trailing: const Icon(Icons.play_arrow),
            onTap: () => play(last),
          ),
        ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        for (final name in ['All', 'Audio', 'Video'])
          ChoiceChip(
              label: Text(name),
              selected: filter == name,
              onSelected: (_) => setState(() => filter = name)),
      ]),
      heading('Your playlists'),
      grid(),
      heading(played.isEmpty ? 'Downloads' : 'Recently played'),
      for (final f in shown) row(f),
      const SizedBox(height: 72),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final now = current;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg,
        leading: IconButton(
            tooltip: 'Settings',
            onPressed: settings,
            icon: const Icon(Icons.settings_outlined)),
        actions: [
          IconButton(
              tooltip: 'Login',
              onPressed: login,
              icon: const Icon(Icons.account_circle_outlined)),
        ],
      ),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: page()),
      floatingActionButton: FloatingActionButton(
          tooltip: 'Download link',
          onPressed: addLink,
          child: const Icon(Icons.add)),
      bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
        if (now != null)
          Material(
            color: card,
            child: ListTile(
              onTap: fullPlayer,
              leading: art(now, 40),
              title: Text(title(now),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: playButton(30),
            ),
          ),
        NavigationBar(
          backgroundColor: card,
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.music_note), label: 'Music'),
            NavigationDestination(
                icon: Icon(Icons.library_music), label: 'Library'),
            NavigationDestination(
                icon: Icon(Icons.queue_music), label: 'Playlist'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Me'),
          ],
        ),
      ]),
    );
  }
}

