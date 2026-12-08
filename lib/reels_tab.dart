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
      backgroundColor: const Color(0xFF13131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New Reel', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Write a caption...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.08),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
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
                    pickedVideoName ?? 'Choose Video from Gallery',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: videoUrlController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Or paste direct MP4 link',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.link, color: Colors.white54),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pinkAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                      'commentsCount': 0,
                      'createdAt': FieldValue.serverTimestamp(),
                    });

                    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                      'points': FieldValue.increment(5),
                      'postsCount': FieldValue.increment(1),
                    });

                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Post Reel', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReelComments(BuildContext context, String docId) {
    final commentController = TextEditingController();
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13131F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.6,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Reel Comments', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              const Divider(color: Colors.white12, height: 1),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('reels')
                      .doc(docId)
                      .collection('comments')
                      .orderBy('createdAt', descending: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final comments = snapshot.data!.docs;
                    if (comments.isEmpty) {
                      return const Center(
                        child: Text('No comments yet. Say something!', style: TextStyle(color: Colors.white54)),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: comments.length,
                      itemBuilder: (context, idx) {
                        final cDoc = comments[idx];
                        final cData = cDoc.data() as Map<String, dynamic>;
                        final isMine = cData['uid'] == currentUid;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: Colors.pinkAccent,
                                child: Text((cData['user'] ?? 'U').toString()[0].toUpperCase(),
                                    style: const TextStyle(fontSize: 11, color: Colors.white)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.06),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(cData['user'] ?? 'Member',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.pinkAccent)),
                                      Text(cData['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ),
                              if (isMine)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.white38),
                                  onPressed: () async {
                                    await cDoc.reference.delete();
                                    await FirebaseFirestore.instance.collection('reels').doc(docId).update({
                                      'commentsCount': FieldValue.increment(-1),
                                    });
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: const Color(0xFF0E0E17),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Add a comment...',
                          hintStyle: const TextStyle(color: Colors.white38),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.07),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: Colors.pinkAccent,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 18),
                        onPressed: () async {
                          final txt = commentController.text.trim();
                          if (txt.isEmpty) return;
                          final user = FirebaseAuth.instance.currentUser!;
                          final uDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                          final uName = (uDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Member').toString();

                          await FirebaseFirestore.instance.collection('reels').doc(docId).collection('comments').add({
                            'uid': user.uid,
                            'user': uName,
                            'text': txt,
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                          await FirebaseFirestore.instance.collection('reels').doc(docId).update({
                            'commentsCount': FieldValue.increment(1),
                          });
                          commentController.clear();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteReel(BuildContext context, String docId, String authorUid) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Delete Reel?', style: TextStyle(color: Colors.white)),
        content: const Text('Remove this reel permanently?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('reels').doc(docId).delete();
      if (authorUid.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'postsCount': FieldValue.increment(-1),
        });
      }
    }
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
        shape: const CircleBorder(),
        child: const Icon(Icons.video_call, size: 28),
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
                  const Icon(Icons.slow_motion_video, size: 70, color: Colors.white38),
                  const SizedBox(height: 12),
                  const Text('No Reels yet!', style: TextStyle(color: Colors.white60, fontSize: 16)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent, foregroundColor: Colors.white),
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
              final commentsCount = data['commentsCount'] ?? 0;
              final authorUid = (data['uid'] ?? '').toString();
              final videoUrl = (data['videoUrl'] ?? '').toString();
              final localPath = (data['localPath'] ?? '').toString();
              final isMyReel = authorUid == currentUid;

              return FullScreenReelItem(
                title: data['title'] ?? 'Community Reel',
                authorName: data['user'] ?? 'creator',
                localPath: localPath,
                videoUrl: videoUrl,
                likesCount: likes.length,
                commentsCount: commentsCount,
                isLiked: isLiked,
                isMyReel: isMyReel,
                onLikeTap: () => _toggleReelLike(doc.id, authorUid, likes),
                onCommentTap: () => _showReelComments(context, doc.id),
                onDeleteTap: () => _deleteReel(context, doc.id, authorUid),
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
  final int commentsCount;
  final bool isLiked;
  final bool isMyReel;
  final VoidCallback onLikeTap;
  final VoidCallback onCommentTap;
  final VoidCallback onDeleteTap;

  const FullScreenReelItem({
    super.key,
    required this.title,
    required this.authorName,
    required this.localPath,
    required this.videoUrl,
    required this.likesCount,
    required this.commentsCount,
    required this.isLiked,
    required this.isMyReel,
    required this.onLikeTap,
    required this.onCommentTap,
    required this.onDeleteTap,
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
          Container(color: Colors.black),
          if (_ready && _controller != null)
            Center(
              child: AspectRatio(
                aspectRatio: _controller!.value.aspectRatio,
                child: VideoPlayer(_controller!),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.pinkAccent)),
          if (_ready && _controller != null && !_controller!.value.isPlaying)
            const Center(child: Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white70)),
          Positioned(
            left: 16,
            bottom: 28,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.pinkAccent,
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
                Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 15)),
              ],
            ),
          ),
          Positioned(
            right: 12,
            bottom: 55,
            child: Column(
              children: [
                IconButton(
                  iconSize: 34,
                  onPressed: widget.onLikeTap,
                  icon: Icon(
                    widget.isLiked ? Icons.favorite : Icons.favorite_border,
                    color: widget.isLiked ? Colors.pinkAccent : Colors.white,
                  ),
                ),
                Text('${widget.likesCount}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(height: 14),
                IconButton(
                  iconSize: 32,
                  onPressed: widget.onCommentTap,
                  icon: const Icon(Icons.chat_bubble_rounded, color: Colors.white),
                ),
                Text('${widget.commentsCount}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                if (widget.isMyReel) ...[
                  const SizedBox(height: 14),
                  IconButton(
                    iconSize: 30,
                    onPressed: widget.onDeleteTap,
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
