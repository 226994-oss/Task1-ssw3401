import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeedPage extends StatefulWidget {
  final User user;

  const FeedPage({super.key, required this.user});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final _collection = FirebaseFirestore.instance.collection('geo_logs');
  int _streamKey = 0;

  void _retryStream() {
    setState(() {
      _streamKey++;
    });
  }

  // Open a dialog to create a new record or edit an existing one.
  Future<void> _openRecordDialog({
    String? docId,
    Map<String, dynamic>? existingData,
  }) async {
    final isEditing = docId != null;
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(
      text: existingData?['title'] as String? ?? '',
    );
    final noteController = TextEditingController(
      text: existingData?['note'] as String? ?? '',
    );
    final locationController = TextEditingController(
      text: existingData?['location'] as String? ?? '',
    );
    String imageRef = existingData?['imageRef'] as String? ?? '';
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            // Pull the last GPS coordinate and photo path cached in Lab 1.
            Future<void> importCachedGps() async {
              final prefs = await SharedPreferences.getInstance();
              final lat = prefs.getDouble('cached_latitude');
              final lng = prefs.getDouble('cached_longitude');
              final path = prefs.getString('cached_image_path');

              if (lat != null && lng != null) {
                locationController.text =
                    '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
              }
              if (path != null && path.isNotEmpty) {
                setDialogState(() {
                  imageRef = path;
                });
              }

              if (lat == null && (path == null || path.isEmpty)) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('No cached GPS or photo found yet.'),
                  ),
                );
              }
            }

            Future<void> saveRecord() async {
              if (isSaving) return;
              if (!formKey.currentState!.validate()) return;

              setDialogState(() {
                isSaving = true;
              });

              final payload = <String, dynamic>{
                'title': titleController.text.trim(),
                'note': noteController.text.trim(),
                'location': locationController.text.trim(),
                'imageRef': imageRef,
                'uid': widget.user.uid,
                'userEmail': widget.user.email ?? '',
                'updatedAt': FieldValue.serverTimestamp(),
              };

              try {
                if (isEditing) {
                  await _collection
                      .doc(docId)
                      .update(payload)
                      .timeout(const Duration(seconds: 15));
                } else {
                  payload['createdAt'] = FieldValue.serverTimestamp();
                  await _collection
                      .add(payload)
                      .timeout(const Duration(seconds: 15));
                }

                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                _showSnack(isEditing ? 'Record updated.' : 'Record added.');
              } on TimeoutException {
                setDialogState(() {
                  isSaving = false;
                });
                _showSnack('Request timed out. Check your network connection.');
              } on FirebaseException catch (e) {
                setDialogState(() {
                  isSaving = false;
                });
                _showSnack(e.message ?? 'Firestore operation failed.');
              } catch (_) {
                setDialogState(() {
                  isSaving = false;
                });
                _showSnack('Could not save record. Please try again.');
              }
            }

            return AlertDialog(
              title: Text(isEditing ? 'Edit Record' : 'New Record'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: titleController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Title is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteController,
                        enabled: !isSaving,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Note',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: locationController,
                        enabled: !isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Location / GPS',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: isSaving ? null : importCachedGps,
                          icon: const Icon(Icons.my_location, size: 18),
                          label: const Text('Use last cached GPS & photo'),
                        ),
                      ),
                      if (imageRef.isNotEmpty)
                        Text(
                          'Photo ref: ${imageRef.split(Platform.pathSeparator).last}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : saveRecord,
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Update' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    noteController.dispose();
    locationController.dispose();
  }

  Future<void> _confirmDelete(String docId, String title) async {
    bool isDeleting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> deleteDoc() async {
              if (isDeleting) return;
              setDialogState(() {
                isDeleting = true;
              });

              try {
                await _collection
                    .doc(docId)
                    .delete()
                    .timeout(const Duration(seconds: 15));
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                _showSnack('Record deleted.');
              } on TimeoutException {
                setDialogState(() {
                  isDeleting = false;
                });
                _showSnack('Delete timed out. Check your network.');
              } on FirebaseException catch (e) {
                setDialogState(() {
                  isDeleting = false;
                });
                _showSnack(e.message ?? 'Failed to delete record.');
              } catch (_) {
                setDialogState(() {
                  isDeleting = false;
                });
                _showSnack('Failed to delete record.');
              }
            }

            return AlertDialog(
              title: const Text('Delete Record'),
              content: Text('Delete "$title"?'),
              actions: [
                TextButton(
                  onPressed: isDeleting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isDeleting ? null : deleteDoc,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                  ),
                  child: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatDate(Timestamp? ts) {
    if (ts == null) return 'Syncing...';
    final dt = ts.toDate();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Signed-in account summary banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.teal.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.user.email ?? 'Signed in user',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'UID: ${widget.user.uid}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              key: ValueKey(_streamKey),
              stream: _collection
                  .where('uid', isEqualTo: widget.user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Loading records...'),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.cloud_off,
                            size: 42,
                            color: Colors.redAccent,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Failed to load records.\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _retryStream,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final docs = [...(snapshot.data?.docs ?? [])];
                // Sort newest first locally so no composite Firestore index is needed.
                docs.sort((a, b) {
                  final tsA = a.data()['createdAt'] as Timestamp?;
                  final tsB = b.data()['createdAt'] as Timestamp?;
                  if (tsA == null && tsB == null) return 0;
                  if (tsA == null) return -1;
                  if (tsB == null) return 1;
                  return tsB.compareTo(tsA);
                });

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('No records yet. Tap + to add one.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final title = data['title'] as String? ?? 'Untitled';
                    final note = data['note'] as String? ?? '';
                    final location = data['location'] as String? ?? '';
                    final imageRef = data['imageRef'] as String? ?? '';
                    final createdAt = data['createdAt'] as Timestamp?;
                    final hasLocalImage =
                        imageRef.isNotEmpty && File(imageRef).existsSync();

                    return Card(
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () => _openRecordDialog(
                                    docId: doc.id,
                                    existingData: data,
                                  ),
                                  icon: const Icon(Icons.edit_outlined),
                                  visualDensity: VisualDensity.compact,
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () =>
                                      _confirmDelete(doc.id, title),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.redAccent,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                            if (note.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(note),
                            ],
                            if (location.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      location,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (hasLocalImage) ...[
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(imageRef),
                                  height: 140,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ] else if (imageRef.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Ref: ${imageRef.split(Platform.pathSeparator).last}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              _formatDate(createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRecordDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Record'),
      ),
    );
  }
}
