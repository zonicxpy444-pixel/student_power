import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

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
    String? pickedVideoPath;
    String? pickedVideoName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161622),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
              const Text('Upload New Reel',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Reel Caption...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final picker = ImagePicker();
                    final vid = await picker.pickVideo(source: ImageSource.gallery);
                    if (vid != null) {
                      setModalState(() {
                        pickedVideoPath = vid.path;
                        pickedVideoName = vid.name;
                      });
                    }
                  },
                  icon: const Icon(Icons.video_library, color: Colors.pinkAccent),
                  label: Text(
                    pickedVideoName ?? 'Select Video from Gallery',
                    style: const TextStyle(color: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: videoUrlController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Or paste direct MP4 video link',
                  prefixIcon: Icon(Icons.link),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final url = videoUrlController.text.trim();
                    if (url.isEmpty && pickedVideoPath == null) return;

                    final user = FirebaseAuth.instance.currentUser!;
                    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                    final authorName = (userDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Creator').toString();

                    await FirebaseFirestore.instance.collection('reels').add({
                      'title': title.isEmpty ? 'Community Reel' : title,
                      'videoUrl': url,
                      'localPath': pickedVideoPath ?? '',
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
                        const SnackBar(content: Text('Reel uploaded!')),
                      );
                    }
                  },
                  icon: const Icon(Icons.publish),
                  label: const Text('Post Reel'),
                ),
              ),
            ],
          ),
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
        backgroundColor: Colors.pinkAccent,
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
                  const Text('No Reels yet!', style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddReelDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Reel'),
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
              final localPath = (data['localPath'] ?? '').toString();

              return FullScreenReelItem(
                title: data['title'] ?? 'Community Reel',
                authorName: data['user'] ?? 'creator',
                localPath: localPath,
                videoUrl: videoUrl,
                likesCount: likes.length,
                isLiked: isLiked,
                onLikeTap: () => _toggleReelLike(doc.id, authorUid, likes),
              );
            },
          );
        },
      ),
    );
  }
}

class FullScreenReelItem extends StatefulWidget {
  final String title;
  final String authorName;
  final String localPath;
  final String videoUrl;
  final int likesCount;
  final bool isLiked;
  final VoidCallback onLikeTap;

  const FullScreenReelItem({
    super.key,
    required this.title,
    required this.authorName,
    required this.localPath,
    required this.videoUrl,
    required this.likesCount,
    required this.isLiked,
    required this.onLikeTap,
  });

  @override
  State<FullScreenReelItem> createState() => _FullScreenReelItemState();
}

class _FullScreenReelItemState extends State<FullScreenReelItem> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _loadReel();
  }

  Future<void> _loadReel() async {
    try {
      if (widget.localPath.isNotEmpty && File(widget.localPath).existsSync()) {
        _controller = VideoPlayerController.file(File(widget.localPath));
      } else if (widget.videoUrl.isNotEmpty) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      }
      if (_controller != null) {
        await _controller!.initialize();
        _controller!.setLooping(true);
        _controller!.play();
        if (mounted) setState(() => _ready = true);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (_controller != null && _ready) {
          setState(() {
            _controller!.value.isPlaying ? _controller!.pause() : _controller!.play();
          });
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1F1135), Colors.black, Color(0xFF0F172A)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          if (_ready && _controller != null)
            Center(
              child: AspectRatio(
                aspectRatio: _controller!.value.aspectRatio,
                child: VideoPlayer(_controller!),
              ),
            )
          else
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.pinkAccent),
                  SizedBox(height: 12),
                  Text('Loading video...', style: TextStyle(color: Colors.white60)),
                ],
              ),
            ),
          if (_ready && _controller != null && !_controller!.value.isPlaying)
            const Center(
              child: Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white70),
            ),
          Positioned(
            left: 16,
            bottom: 26,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.deepPurpleAccent,
                      child: Icon(Icons.person, color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '@${widget.authorName}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.title,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 45,
            child: Column(
              children: [
                IconButton(
                  iconSize: 38,
                  onPressed: widget.onLikeTap,
                  icon: Icon(
                    widget.isLiked ? Icons.favorite : Icons.favorite_border,
                    color: widget.isLiked ? Colors.pinkAccent : Colors.white,
                  ),
                ),
                Text(
                  '${widget.likesCount}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
