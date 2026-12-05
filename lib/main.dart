import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:just_audio/just_audio.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    uurl: 'https://byundsxfsmncgkuwwedg.supabase.co',
    anonKey: 'sb_publishable_yravZ0R4IP4NmSmssRYZMQ_xxd3lFkr',
  );
  runApp(const MusicApp());
}

final supabase = Supabase.instance.client;

class MusicApp extends StatelessWidget {
  const MusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bongo Music Hub',
      theme: ThemeData.dark(useMaterial3: true),
      home: supabase.auth.currentSession != null
          ? const HomeScreen()
          : const AuthScreen(),
    );
  }
}

// 1. UKURASA WA KUJISAJILI NA KUINGIA (AUTH)
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      if (_isLogin) {
        await supabase.auth.signInWithPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        await supabase.auth.signUp(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      }
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hitilafu: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isLogin ? 'Ingia (Login)' : 'Jisajili (Register)')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Barua pepe (Email)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Neno la siri (Password)'),
            ),
            const SizedBox(height: 24),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _submit,
                    child: Text(_isLogin ? 'Ingia' : 'Fungua Akaunti'),
                  ),
            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(_isLogin
                  ? 'Huna akaunti? Jisajili hapa'
                  : 'Tayari una akaunti? Ingia'),
            ),
          ],
        ),
      ),
    );
  }
}

// 2. UKURASA MKUU: ORODHA YA NYIMBO, PLAY & DOWNLOAD
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioPlayer _player = AudioPlayer();
  String? _playingUrl;

  Future<List>> _fetchSongs() async {
    final res = await supabase
        .from('songs')
        .select()
        .order('created_at', ascending: false);
    return List>.from(res);
  }

  Future<void> _togglePlay(String url) async {
    if (_playingUrl == url && _player.playing) {
      await _player.pause();
      setState(() {});
    } else {
      await _player.setUrl(url);
      _player.play();
      setState(() => _playingUrl = url);
    }
  }

  Future<void> _downloadSong(String url, String title) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Inapakua $title...')),
      );
      final dir = await getApplicationDocumentsDirectory();
      final cleanName = title.replaceAll(RegExp(r'[^\w\s]+'), '');
      final savePath = '${dir.path}/$cleanName.mp3';
      await Dio().download(url, savePath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imepakuliwa: $savePath')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imeshindwa kupakua: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nyimbo Zote'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await supabase.auth.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
              }
            },
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UploadScreen()),
          );
          setState(() {});
        },
        icon: const Icon(Icons.upload),
        label: const Text('Pakia Wimbo'),
      ),
      body: FutureBuilder<List>>(
        future: _fetchSongs(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final songs = snapshot.data!;
          if (songs.isEmpty) {
            return const Center(child: Text('Hakuna nyimbo bado. Pakia wa kwanza!'));
          }
          return ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final song = songs[i];
              final isPlaying = _playingUrl == song['file_url'] && _player.playing;
              return ListTile(
                leading: IconButton(
                  icon: Icon(isPlaying ? Icons.pause_circle : Icons.play_circle, size: 36),
                  onPressed: () => _togglePlay(song['file_url']),
                ),
                title: Text(song['title']),
                subtitle: Text(song['artist']),
                trailing: IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: () => _downloadSong(song['file_url'], song['title']),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// 3. UKURASA WA KUPAKIA WIMBO (UPLOAD)
class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _titleCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  File? _selectedFile;
  bool _uploading = false;

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null && result.files.single.path != null) {
      setState(() => _selectedFile = File(result.files.single.path!));
    }
  }

  Future<void> _upload() async {
    if (_selectedFile == null || _titleCtrl.text.isEmpty || _artistCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jaza taarifa zote na uchague faili la wimbo.')),
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.mp3';
      await supabase.storage.from('songs').upload(fileName, _selectedFile!);
      final publicUrl = supabase.storage.from('songs').getPublicUrl(fileName);

      await supabase.from('songs').insert({
        'title': _titleCtrl.text.trim(),
        'artist': _artistCtrl.text.trim(),
        'file_url': publicUrl,
        'uploaded_by': supabase.auth.currentUser?.id,
      });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imeshindwa kupakia: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pakia Wimbo Mpya')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Jina la Wimbo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _artistCtrl,
              decoration: const InputDecoration(labelText: 'Jina la Msanii'),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _pickAudio,
              icon: const Icon(Icons.audio_file),
              label: Text(_selectedFile == null
                  ? 'Chagua Faili la MP3'
                  : 'Imechaguliwa: ${_selectedFile!.path.split('/').last}'),
            ),
            const SizedBox(height: 24),
            _uploading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _upload,
                    child: const Text('Pakia Sasa (Upload)'),
                  ),
          ],
        ),
      ),
    );
  }
}
