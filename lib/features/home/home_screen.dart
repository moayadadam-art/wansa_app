import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class WansaNote {
  const WansaNote({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String title;
  final String content;
  final DateTime? createdAt;

  factory WansaNote.fromMap(Map<String, dynamic> map) {
    return WansaNote(
      id: map['id'].toString(),
      userId: map['user_id'].toString(),
      title: (map['title'] ?? '').toString(),
      content: (map['content'] ?? '').toString(),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  List<WansaNote> _notes = const [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _loadNotes() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _notes = const [];
        _errorMessage = 'يلزم تسجيل الدخول لعرض ملاحظات wansa_notes.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await _supabase
          .from('wansa_notes')
          .select('id, user_id, title, content, created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final parsed = (response as List<dynamic>)
          .map((row) => WansaNote.fromMap(Map<String, dynamic>.from(row as Map)))
          .toList();

      if (!mounted) return;
      setState(() {
        _notes = parsed;
        _isLoading = false;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
      _showSnackBar('تعذر جلب الملاحظات: ${e.message}', isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'حدث خطأ غير متوقع أثناء تحميل الملاحظات.';
      });
      _showSnackBar('حدث خطأ غير متوقع أثناء تحميل الملاحظات.', isError: true);
    }
  }

  Future<void> _openNoteDialog({WansaNote? note}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _showSnackBar('سجّل الدخول أولاً لإدارة الملاحظات.', isError: true);
      return;
    }

    final isEditing = note != null;
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: note?.title ?? '');
    final contentController = TextEditingController(text: note?.content ?? '');

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !_isSubmitting,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (!(formKey.currentState?.validate() ?? false)) return;

              setDialogState(() => _isSubmitting = true);
              try {
                final payload = {
                  'title': titleController.text.trim(),
                  'content': contentController.text.trim(),
                };

                if (isEditing) {
                  await _supabase
                      .from('wansa_notes')
                      .update(payload)
                      .eq('id', note.id)
                      .eq('user_id', user.id);
                } else {
                  await _supabase.from('wansa_notes').insert({
                    'user_id': user.id,
                    ...payload,
                  });
                }

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
              } on PostgrestException catch (e) {
                if (dialogContext.mounted) {
                  setDialogState(() => _isSubmitting = false);
                }
                _showSnackBar('فشل حفظ الملاحظة: ${e.message}', isError: true);
              } catch (_) {
                if (dialogContext.mounted) {
                  setDialogState(() => _isSubmitting = false);
                }
                _showSnackBar('تعذر حفظ الملاحظة حالياً.', isError: true);
              }
            }

            return AlertDialog(
              title: Text(isEditing ? 'تعديل الملاحظة' : 'إضافة ملاحظة جديدة'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'العنوان',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'أدخل عنواناً للملاحظة';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: contentController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'المحتوى',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'أدخل نص الملاحظة';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: _isSubmitting ? null : submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'تحديث' : 'حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    contentController.dispose();

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result == true) {
      _showSnackBar(
        isEditing
            ? 'تم تحديث الملاحظة بنجاح.'
            : 'تمت إضافة الملاحظة إلى wansa_notes بنجاح.',
      );
      await _loadNotes();
    }
  }

  Future<void> _deleteNote(WansaNote note) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      _showSnackBar('سجّل الدخول أولاً لحذف الملاحظة.', isError: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('هل تريد حذف الملاحظة «${note.title}»؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _supabase
          .from('wansa_notes')
          .delete()
          .eq('id', note.id)
          .eq('user_id', user.id);

      _showSnackBar('تم حذف الملاحظة بنجاح.');
      await _loadNotes();
    } on PostgrestException catch (e) {
      _showSnackBar('فشل حذف الملاحظة: ${e.message}', isError: true);
    } catch (_) {
      _showSnackBar('حدث خطأ غير متوقع أثناء حذف الملاحظة.', isError: true);
    }
  }

  Future<void> _signOut() async {
    try {
      await _supabase.auth.signOut();
      _showSnackBar('تم تسجيل الخروج.');
    } on AuthException catch (e) {
      _showSnackBar('تعذر تسجيل الخروج: ${e.message}', isError: true);
    } catch (_) {
      _showSnackBar('حدث خطأ أثناء تسجيل الخروج.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ملاحظات ونسة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _isLoading ? null : _loadNotes,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNoteDialog(),
        icon: const Icon(Icons.add),
        label: const Text('إضافة ملاحظة'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _notes.isEmpty) {
      return _EmptyOrErrorState(
        icon: Icons.cloud_off_outlined,
        title: 'تعذر تحميل المحتوى',
        subtitle: _errorMessage!,
        actionLabel: 'إعادة المحاولة',
        onAction: _loadNotes,
      );
    }

    if (_notes.isEmpty) {
      return _EmptyOrErrorState(
        icon: Icons.note_add_outlined,
        title: 'لا توجد ملاحظات بعد',
        subtitle: 'ابدأ بإضافة أول ملاحظة لحفظها في wansa_notes.',
        actionLabel: 'إضافة ملاحظة',
        onAction: () => _openNoteDialog(),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotes,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: _notes.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final note = _notes[index];
          return Card(
            child: ListTile(
              title: Text(
                note.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(note.content),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'تعديل',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _openNoteDialog(note: note),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    icon: Icon(
                      Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () => _deleteNote(note),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyOrErrorState extends StatelessWidget {
  const _EmptyOrErrorState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
