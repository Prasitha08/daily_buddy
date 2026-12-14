import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  static const Color skyBlue = Color(0xFFAEE3F8);
  static const Color primaryBlue = Color(0xFF5B8DEF);
  static const Color background = Color(0xFFF5F8FF);

  final uid = FirebaseAuth.instance.currentUser!.uid;
  final notesRef = FirebaseFirestore.instance
      .collection('users')
      .doc(FirebaseAuth.instance.currentUser!.uid)
      .collection('notes');

  void _openNoteDialog({DocumentSnapshot? note}) {
    final titleController = TextEditingController(
      text: note?.get('title') ?? '',
    );
    final contentController = TextEditingController(
      text: note?.get('content') ?? '',
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(note == null ? 'New Note 📝' : 'Edit Note ✨'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Title',
                  prefixIcon: const Icon(Icons.title_rounded),
                  filled: true,
                  fillColor: background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: contentController,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Write your note...',
                  alignLabelWithHint: true,
                  prefixIcon: const Icon(Icons.notes_rounded),
                  filled: true,
                  fillColor: background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final title = titleController.text.trim();
              final content = contentController.text.trim();

              if (title.isEmpty && content.isEmpty) return;

              final data = {
                'title': title.isEmpty ? 'Untitled Note' : title,
                'content': content,
                'updatedAt': FieldValue.serverTimestamp(),
              };

              if (note == null) {
                await notesRef.add({
                  ...data,
                  'createdAt': FieldValue.serverTimestamp(),
                });
              } else {
                await notesRef.doc(note.id).update(data);
              }

              if (mounted) Navigator.pop(dialogContext);
            },
            child: Text(note == null ? 'Save' : 'Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteNote(String noteId) async {
    await notesRef.doc(noteId).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: skyBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Row(
          children: [
            Icon(Icons.sticky_note_2_rounded, color: Colors.black),
            SizedBox(width: 10),
            Text(
              'My Notes',
              style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: notesRef.orderBy('updatedAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load notes.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notes = snapshot.data?.docs ?? [];
          if (notes.isEmpty) {
            return const Center(
              child: Text(
                'No notes yet 📝\nTap + to create your first note',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              final title = note.get('title') as String? ?? 'Untitled Note';
              final content = note.get('content') as String? ?? '';

              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openNoteDialog(note: note),
                            icon: const Icon(Icons.edit_rounded, color: primaryBlue),
                          ),
                          IconButton(
                            onPressed: () => _deleteNote(note.id),
                            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(content, style: const TextStyle(height: 1.4)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNoteDialog,
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Note'),
      ),
    );
  }
}
