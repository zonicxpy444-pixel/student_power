import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FeedTab extends StatelessWidget {
  const FeedTab({super.key});

  void _showCreatePostDialog(BuildContext context) {
    final textController = TextEditingController();
    final linkController = TextEditingController();
    final fileSizeController = TextEditingController();
    String postType = 'News / Post';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Create Post / Share 2GB+ File (+5 pts)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: postType,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'News / Post', child: Text('📰 News / Community Post')),
                    DropdownMenuItem(value: 'Large File (2GB+)', child: Text('📦 Large File Transfer (2GB+ Cloud Link)')),
                    DropdownMenuItem(value: 'Study / Tech', child: Text('📚 Study Material / Update')),
                  ],
                  onChanged: (val) => setModalState(() => postType = val ?? 'News / Post'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Write news, update, or file description...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: linkController,
                  decoration: const InputDecoration(
                    hintText: 'File / Cloud Link (Drive, R2, Mega - 2GB+ supported)',
                    prefixIcon: Icon(Icons.cloud_upload),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fileSizeController,
                  decoration: const InputDecoration(
                    hintText: 'File Size (e.g. 2.5 GB, 4 GB - Optional)',
                    prefixIcon: Icon(Icons.sd_storage),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final text = textController.text.trim();
                      final link = linkController.text.trim();
                      final size = fileSizeController.text.trim();
                      if (text.isEmpty && link.isEmpty) return;

                      final user = FirebaseAuth.instance.currentUser!;
                      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                      final authorName = (userDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Member').toString();

                      await FirebaseFirestore.instance.collection('notes').add({
                        'category': postType,
                        'text': text,
                        'fileLink': link,
                        'fileSize': size,
                        'user': authorName,
                        'uid': user.uid,
                        'likes': [],
                        'createdAt': FieldValue.serverTimestamp(),
                      });

                      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                        'points': FieldValue.increment(5),
                        'postsCount': FieldValue.increment(1),
                      });

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Published! You earned +5 Points!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Publish Now (+5 pts)'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Exact calculation: 1-9 likes = 5 pts each, 10th like caps each 10-like block at 45 pts
  int _calculatePointsFromLikes(int likeCount) {
    final fullTens = likeCount ~/ 10;
    final remainder = likeCount % 10;
    return (fullTens * 45) + (remainder * 5);
  }

  Future<void> _toggleLike(String docId, String authorUid, List likes) async {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    if (myUid == null) return;
    final postRef = FirebaseFirestore.instance.collection('notes').doc(docId);

    final oldCount = likes.length;
    final oldEarned = _calculatePointsFromLikes(oldCount);

    if (likes.contains(myUid)) {
      final newCount = oldCount - 1;
      final newEarned = _calculatePointsFromLikes(newCount);
      final diff = newEarned - oldEarned;

      await postRef.update({'likes': FieldValue.arrayRemove([myUid])});
      if (authorUid.isNotEmpty && authorUid != myUid && diff != 0) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'points': FieldValue.increment(diff),
        });
      }
    } else {
      final newCount = oldCount + 1;
      final newEarned = _calculatePointsFromLikes(newCount);
      final diff = newEarned - oldEarned; // +5 for 1-9, 0 on 10th like (45 cap!)

      await postRef.update({'likes': FieldValue.arrayUnion([myUid])});
      await FirebaseFirestore.instance.collection('users').doc(myUid).update({
        'likesGiven': FieldValue.increment(1),
      });
      if (authorUid.isNotEmpty && authorUid != myUid && diff != 0) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'points': FieldValue.increment(diff),
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreatePostDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Post / File'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notes')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No news or posts yet. Tap + Post / File!'));
          }

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 85, top: 8),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final likes = List.from(data['likes'] ?? []);
              final isLiked = likes.contains(currentUid);
              final fileLink = (data['fileLink'] ?? '').toString();
              final fileSize = (data['fileSize'] ?? '').toString();
              final category = (data['category'] ?? 'News / Post').toString();
              final authorUid = (data['uid'] ?? '').toString();
              final earnedPts = _calculatePointsFromLikes(likes.length);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade100,
                            child: Text(
                              (data['user'] ?? 'M').toString()[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['user'] ?? 'Member', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(category, style: TextStyle(fontSize: 11, color: Colors.deepPurple.shade700)),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text('+$earnedPts pts', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            backgroundColor: Colors.amber.shade100,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      if ((data['text'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(data['text'], style: const TextStyle(fontSize: 15)),
                      ],
                      if (fileLink.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.deepPurple.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.folder_zip, color: Colors.deepPurple),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      fileSize.isNotEmpty ? 'Attached File ($fileSize)' : 'Attached Cloud File (2GB+ Ready)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 20),
                                    tooltip: 'Copy Link',
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: fileLink));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('File link copied! Open in browser to download.')),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              SelectableText(
                                fileLink,
                                style: const TextStyle(fontSize: 12, color: Colors.blueAccent),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () => _toggleLike(doc.id, authorUid, likes),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? Colors.red : Colors.grey.shade700,
                                ),
                                const SizedBox(width: 6),
                                Text('${likes.length} Likes'),
                              ],
                            ),
                          ),
                          Text(
                            '5 pts/like • 10 likes = 45 pts',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
