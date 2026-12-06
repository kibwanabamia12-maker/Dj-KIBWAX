import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://byundsxfsmncgkuwwedg.supabase.co';
const String supabaseAnonKey = 'sb_publishable_yravZ0R4IP4Nr6nssRYZWQ_xxd3lFkr';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const DjKibwaxMusicApp());
}

final supabase = Supabase.instance.client;

class DjKibwaxMusicApp extends StatelessWidget {
  const DjKibwaxMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DJ KIBWAX Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const SongsHomeScreen(),
    );
  }
}

class SongsHomeScreen extends StatefulWidget {
  const SongsHomeScreen({super.key});

  @override
  State<SongsHomeScreen> createState() => _SongsHomeScreenState();
}

class _SongsHomeScreenState extends State<SongsHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const SongsListTab(),
      const UploadSongTab(),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('DJ KIBWAX Music')),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.library_music), label: 'Nyimbo'),
          NavigationDestination(icon: Icon(Icons.upload_file), label: 'Pakia'),
        ],
      ),
    );
  }
}

class SongsListTab extends StatefulWidget {
  const SongsListTab({super.key});

  @override
  State<SongsListTab> createState() => _SongsListTabState();
}

class _SongsListTabState extends State<SongsListTab> {
  Future<List>> _fetchSongs() async {
    final response = await supabase.from('songs').select();
    return List>.from(response);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List>>(
      future: _fetchSongs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Hitilafu: ${snapshot.error}'));
        }
        final songs = snapshot.data ?? [];
        if (songs.isEmpty) {
          return const Center(child: Text('Hakuna nyimbo bado.'));
        }
        return ListView.builder(
          itemCount: songs.length,
          itemBuilder: (context, i) {
            final song = songs[i];
            return ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(song['title']?.toString() ?? 'Wimbo'),
              subtitle: Text(song['artist']?.toString() ?? 'Msanii'),
            );
          },
        );
      },
    );
  }
}

class UploadSongTab extends StatefulWidget {
  const UploadSongTab({super.key});

  @override
  State<UploadSongTab> createState() => _UploadSongTabState();
}

class _UploadSongTabState extends State<UploadSongTab> {
  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  Uint8List? _fileBytes;
  String? _fileName;
  bool _uploading = false;

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final picked = result.files.first;
      setState(() {
        _fileName = picked.name;
        _fileBytes = picked.bytes;
      });
    }
  }

  Future<void> _uploadSong() async {
    if (_fileBytes == null || _fileName == null || _titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chagua wimbo na uandike jina la wimbo.')),
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      final path = '${DateTime.now().millisecondsSinceEpoch}_$_fileName';
      await supabase.storage.from('songs').uploadBinary(path, _fileBytes!);
      final audioUrl = supabase.storage.from('songs').getPublicUrl(path);

      await supabase.from('songs').insert({
        'title': _titleController.text.trim(),
        'artist': _artistController.text.trim().isEmpty
            ? 'DJ KIBWAX'
            : _artistController.text.trim(),
        'audio_url': audioUrl,
      });

      _titleController.clear();
      _artistController.clear();
      setState(() {
        _fileBytes = null;
        _fileName = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wimbo umepakiwa kikamilifu!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imeshindikana kupakia: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Jina la wimbo'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _artistController,
            decoration: const InputDecoration(labelText: 'Jina la msanii'),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _pickAudio,
            icon: const Icon(Icons.audiotrack),
            label: Text(_fileName ?? 'Chagua faili la sauti'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _uploading ? null : _uploadSong,
            child: Text(_uploading ? 'Inapakia...' : 'Pakia Wimbo'),
          ),
        ],
      ),
    );
  }
}
