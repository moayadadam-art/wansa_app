import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef NoteRow = Map<String, dynamic>;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _supabase = Supabase.instance.client;
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  late Future<List<NoteRow>> _notesFuture;

  @override
  void initState() {
    super.initState();
    _notesFuture = _fetchNotes();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<List<NoteRow>> _fetchNotes() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return <NoteRow>[];

    final rows = await _supabase
        .from('wansa_notes')
        .select('id, title, body, created_at, updated_at')
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _addNote() async {
    final userId = _supabase.auth.currentUser?.id;
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (userId == null || title.isEmpty) return;

    await _supabase.from('wansa_notes').insert({
      'user_id': userId,
      'title': title,
      'body': body,
    });

    _titleController.clear();
    _bodyController.clear();
    setState(() => _notesFuture = _fetchNotes());
  }

  Future<void> _deleteNote(String id) async {
    await _supabase.from('wansa_notes').delete().eq('id', id);
    setState(() => _notesFuture = _fetchNotes());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ونسة — الملاحظات')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'العنوان'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _bodyController,
              decoration: const InputDecoration(labelText: 'المحتوى'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _addNote,
              child: const Text('إضافة ملاحظة'),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<NoteRow>>(
                future: _notesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('خطأ: ${snapshot.error}'));
                  }
                  final notes = snapshot.data ?? const <NoteRow>[];
                  if (notes.isEmpty) {
                    return const Center(child: Text('لا توجد ملاحظات بعد'));
                  }
                  return ListView.builder(
                    itemCount: notes.length,
                    itemBuilder: (context, i) {
                      final note = notes[i];
                      return ListTile(
                        title: Text(note['title']?.toString() ?? ''),
                        subtitle: Text(note['body']?.toString() ?? ''),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => _deleteNote(note['id'].toString()),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
