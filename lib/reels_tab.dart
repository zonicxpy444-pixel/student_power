import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReelsTab extends StatelessWidget {
  const ReelsTab({super.key});

  int _calculatePointsFromLikes(int likeCount) {
    final fullTens = likeCount ~/ 10;
    final remainder = likeCount % 10;
    return (fullTens * 45) + (remainder * 5);
  }

  void _showAddReelDialog(BuildContext context) {
    final titleController = TextEditingController();
    final videoUrlController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Post New Reel (+5 pts)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                hintText: 'Reel Caption / Title...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: videoUrlController,
              decoration: const InputDecoration(
                hintText: 'YouTube Shorts / Instagram / Video Link',
                prefixIcon: Icon(Icons.video_library),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final title = titleController.text.trim();
                  final url = videoUrlController.text.trim();
                  if (title.isEmpty && url.isEmpty) return;

                  final user = FirebaseAuth.instance.currentUser!;
                  final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                  final authorName = (userDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Creator').toString();

                  await FirebaseFirestore.instance.collection('reels').add({
                    'title': title.isEmpty ? 'Community Reel' : title,
                    'videoUrl': url,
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
                      const SnackBar(content: Text('Reel posted! You earned +5 Points!')),
                    );
                  }
                },
                icon: const Icon(Icons.publish),
                label: const Text('Upload Reel (+5 pts)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleReelLike(String docId, String authorUid, List likes) async {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    if (myUid == null) return;
    final reelRef = FirebaseFirestore.instance.collection('reels').doc(docId);

    final oldCount = likes.length;
    final oldEarned = _calculatePointsFromLikes(oldCount);

    if (likes.contains(myUid)) {
      final newEarned = _calculatePointsFromLikes(oldCount - 1);
      final diff = newEarned - oldEarned;
      await reelRef.update({'likes': FieldValue.arrayRemove([myUid])});
      if (authorUid.isNotEmpty && authorUid != myUid && diff != 0) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'points': FieldValue.increment(diff),
        });
      }
    } else {
      final newEarned = _calculatePointsFromLikes(oldCount + 1);
      final diff = newEarned - oldEarned;
      await reelRef.update({'likes': FieldValue.arrayUnion([myUid])});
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
      backgroundColor: Colors.black,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddReelDialog(context),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.video_call),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reels')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }
          final reels = snapshot.data!.docs;
          if (reels.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.slow_motion_video, size: 70, color: Colors.white54),
                  const SizedBox(height: 12),
                  const Text('No Reels yet! Swipe feed starts here.',
                      style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddReelDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Reel (+5 pts)'),
                  ),
                ],
              ),
            );
          }

          return PageView.builder(
            scrollDirection: Axis.vertical,
            itemCount: reels.length,
            itemBuilder: (context, index) {
              final doc = reels[index];
              final data = doc.data() as Map<String, dynamic>;
              final likes = List.from(data['likes'] ?? []);
              final isLiked = likes.contains(currentUid);
              final authorUid = (data['uid'] ?? '').toString();
              final videoUrl = (data['videoUrl'] ?? '').toString();
              final earnedPts = _calculatePointsFromLikes(likes.length);

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.deepPurple.shade900,
                      Colors.black,
                      Colors.indigo.shade900,
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(20),
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.play_circle_outline, size: 84, color: Colors.white70),
                          const SizedBox(height: 14),
                          Text(
                            data['title'] ?? 'Community Reel',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (videoUrl.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  SelectableText(
                                    videoUrl,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 13),
                                  ),
                                  const SizedBox(height: 6),
                                  TextButton.icon(
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: videoUrl));
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Video link copied!')),
                                      );
                                    },
                                    icon: const Icon(Icons.copy, color: Colors.white, size: 16),
                                    label: const Text('Copy Video Link', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 20),
                          const Text('↑ Swipe up for next reel ↑',
                              style: TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ),
                    // Bottom Creator Info
                    Positioned(
                      left: 0,
                      bottom: 20,
                      right: 70,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 16,
                                backgroundColor: Colors.deepPurple,
                                child: Icon(Icons.person, color: Colors.white, size: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '@${data['user'] ?? 'creator'}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Creator Earned: +$earnedPts pts (5/like • 10=45)',
                            style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    // Right Side Like Button
                    Positioned(
                      right: 0,
                      bottom: 40,
                      child: Column(
                        children: [
                          IconButton(
                            iconSize: 38,
                            onPressed: () => _toggleReelLike(doc.id, authorUid, likes),
                            icon: Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              color: isLiked ? Colors.redAccent : Colors.white,
                            ),
                          ),
                          Text(
                            '${likes.length}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
