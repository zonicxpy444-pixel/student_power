import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class FeedTab extends StatelessWidget {
  const FeedTab({super.key});

  void _showCreatePostDialog(BuildContext context) {
    final textController = TextEditingController();
    final linkController = TextEditingController();
    final fileSizeController = TextEditingController();
    String postType = 'Community Update';
    String? pickedLocalPath;
    String? pickedFileName;
    bool isVideoFile = false;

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('New Post', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: postType,
                  dropdownColor: const Color(0xFF1C1C2E),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Topic',
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Community Update', child: Text('📰 News & Update')),
                    DropdownMenuItem(value: 'Video Post', child: Text('🎬 Video')),
                    DropdownMenuItem(value: 'Large File (2GB+)', child: Text('📦 Large File (2GB+)')),
                  ],
                  onChanged: (val) => setModalState(() => postType = val ?? 'Community Update'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: textController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Share something with the community...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.08),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final picker = ImagePicker();
                          final vid = await picker.pickVideo(source: ImageSource.gallery);
                          if (vid != null) {
                            final bytes = await File(vid.path).length();
                            final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
                            setModalState(() {
                              pickedLocalPath = vid.path;
                              pickedFileName = vid.name;
                              isVideoFile = true;
                              postType = 'Video Post';
                              fileSizeController.text = '$mb MB';
                            });
                          }
                        },
                        icon: const Icon(Icons.video_library, color: Colors.pinkAccent, size: 18),
                        label: const Text('Video'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.08),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final res = await FilePicker.platform.pickFiles(withReadStream: true);
                          if (res != null && res.files.isNotEmpty) {
                            final f = res.files.first;
                            final gb = f.size / (1024 * 1024 * 1024);
                            final sizeStr = gb >= 1
                                ? '${gb.toStringAsFixed(2)} GB'
                                : '${(f.size / (1024 * 1024)).toStringAsFixed(1)} MB';
                            setModalState(() {
                              pickedLocalPath = f.path;
                              pickedFileName = f.name;
                              isVideoFile = f.extension?.toLowerCase() == 'mp4';
                              postType = 'Large File (2GB+)';
                              fileSizeController.text = sizeStr;
                            });
                          }
                        },
                        icon: const Icon(Icons.attach_file, color: Colors.cyanAccent, size: 18),
                        label: const Text('2GB+ File'),
                      ),
                    ),
                  ],
                ),
                if (pickedFileName != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.deepPurpleAccent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(isVideoFile ? Icons.movie : Icons.insert_drive_file, color: Colors.amberAccent, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$pickedFileName (${fileSizeController.text})',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: linkController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Cloud / MP4 Link (Optional)',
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
                      backgroundColor: Colors.deepPurpleAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      final text = textController.text.trim();
                      final link = linkController.text.trim();
                      final size = fileSizeController.text.trim();
                      if (text.isEmpty && link.isEmpty && pickedLocalPath == null) return;

                      final user = FirebaseAuth.instance.currentUser!;
                      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                      final authorName = (userDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Member').toString();

                      await FirebaseFirestore.instance.collection('notes').add({
                        'category': postType,
                        'text': text,
                        'fileLink': link,
                        'localPath': pickedLocalPath ?? '',
                        'fileName': pickedFileName ?? '',
                        'isVideo': isVideoFile || link.toLowerCase().endsWith('.mp4'),
                        'fileSize': size,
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
                    child: const Text('Publish Post', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCommentsSheet(BuildContext context, String collectionName, String docId) {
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
          height: MediaQuery.of(ctx).size.height * 0.65,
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
                child: Text('Comments', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              const Divider(color: Colors.white12, height: 1),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection(collectionName)
                      .doc(docId)
                      .collection('comments')
                      .orderBy('createdAt', descending: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final comments = snapshot.data!.docs;
                    if (comments.isEmpty) {
                      return const Center(
                        child: Text('No comments yet. Be the first!', style: TextStyle(color: Colors.white54)),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: comments.length,
                      itemBuilder: (context, idx) {
                        final cDoc = comments[idx];
                        final cData = cDoc.data() as Map<String, dynamic>;
                        final isMyComment = cData['uid'] == currentUid;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: Colors.deepPurpleAccent,
                                child: Text(
                                  (cData['user'] ?? 'U').toString()[0].toUpperCase(),
                                  style: const TextStyle(fontSize: 12, color: Colors.white),
                                ),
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
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.cyanAccent)),
                                      const SizedBox(height: 2),
                                      Text(cData['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ),
                              if (isMyComment)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.white38),
                                  onPressed: () async {
                                    await cDoc.reference.delete();
                                    await FirebaseFirestore.instance.collection(collectionName).doc(docId).update({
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
                decoration: const BoxDecoration(
                  color: Color(0xFF0E0E17),
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Write a comment...',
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
                      backgroundColor: Colors.deepPurpleAccent,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 18),
                        onPressed: () async {
                          final txt = commentController.text.trim();
                          if (txt.isEmpty) return;
                          final user = FirebaseAuth.instance.currentUser!;
                          final uDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                          final uName = (uDoc.data()?['name'] ?? user.email?.split('@')[0] ?? 'Member').toString();

                          await FirebaseFirestore.instance
                              .collection(collectionName)
                              .doc(docId)
                              .collection('comments')
                              .add({
                            'uid': user.uid,
                            'user': uName,
                            'text': txt,
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                          await FirebaseFirestore.instance.collection(collectionName).doc(docId).update({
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

  Future<void> _confirmDeletePost(BuildContext context, String docId, String authorUid) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Delete Post?', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to delete your post?', style: TextStyle(color: Colors.white70)),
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
      await FirebaseFirestore.instance.collection('notes').doc(docId).delete();
      if (authorUid.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'postsCount': FieldValue.increment(-1),
        });
      }
    }
  }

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
      final newEarned = _calculatePointsFromLikes(oldCount - 1);
      final diff = newEarned - oldEarned;
      await postRef.update({'likes': FieldValue.arrayRemove([myUid])});
      if (authorUid.isNotEmpty && authorUid != myUid && diff != 0) {
        await FirebaseFirestore.instance.collection('users').doc(authorUid).update({
          'points': FieldValue.increment(diff),
        });
      }
    } else {
      final newEarned = _calculatePointsFromLikes(oldCount + 1);
      final diff = newEarned - oldEarned;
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurpleAccent,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        onPressed: () => _showCreatePostDialog(context),
        child: const Icon(Icons.add, size: 28),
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
            return const Center(
              child: Text('No posts yet. Tap + to share!', style: TextStyle(color: Colors.white54)),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 90, top: 6),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final likes = List.from(data['likes'] ?? []);
              final isLiked = likes.contains(currentUid);
              final commentsCount = data['commentsCount'] ?? 0;
              final fileLink = (data['fileLink'] ?? '').toString();
              final localPath = (data['localPath'] ?? '').toString();
              final fileName = (data['fileName'] ?? '').toString();
              final fileSize = (data['fileSize'] ?? '').toString();
              final isVideo = data['isVideo'] == true;
              final category = (data['category'] ?? 'Community Update').toString();
              final authorUid = (data['uid'] ?? '').toString();
              final isMyPost = authorUid == currentUid;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [Colors.pinkAccent, Colors.deepPurpleAccent]),
                          ),
                          child: CircleAvatar(
                            radius: 19,
                            backgroundColor: const Color(0xFF141420),
                            child: Text(
                              (data['user'] ?? 'M').toString()[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(data['user'] ?? 'Member',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15)),
                              Text(category, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                            ],
                          ),
                        ),
                        if (isMyPost)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.white54, size: 20),
                            tooltip: 'Delete Post',
                            onPressed: () => _confirmDeletePost(context, doc.id, authorUid),
                          ),
                      ],
                    ),
                    if ((data['text'] ?? '').toString().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(data['text'], style: const TextStyle(fontSize: 15, color: Colors.white, height: 1.35)),
                    ],
                    if (isVideo && (localPath.isNotEmpty || fileLink.isNotEmpty)) ...[
                      const SizedBox(height: 12),
                      InlineVideoPlayerWidget(localPath: localPath, networkUrl: fileLink),
                    ] else if (fileLink.isNotEmpty || fileName.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.folder_zip_rounded, color: Colors.amberAccent, size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fileName.isNotEmpty ? fileName : 'Attached File',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                  if (fileSize.isNotEmpty)
                                    Text(fileSize, style: const TextStyle(fontSize: 11, color: Colors.cyanAccent)),
                                  if (fileLink.isNotEmpty)
                                    Text(fileLink,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11, color: Colors.white54)),
                                ],
                              ),
                            ),
                            if (fileLink.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.copy, color: Colors.white70, size: 19),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: fileLink));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Link copied!')),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _toggleLike(doc.id, authorUid, likes),
                          child: Row(
                            children: [
                              Icon(
                                isLiked ? Icons.favorite : Icons.favorite_border,
                                color: isLiked ? Colors.pinkAccent : Colors.white70,
                                size: 22,
                              ),
                              const SizedBox(width: 6),
                              Text('${likes.length}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        InkWell(
                          onTap: () => _showCommentsSheet(context, 'notes', doc.id),
                          child: Row(
                            children: [
                              const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white70, size: 21),
                              const SizedBox(width: 6),
                              Text('$commentsCount', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            ],
                          ),
                        ),
                      ],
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

class InlineVideoPlayerWidget extends StatefulWidget {
  final String localPath;
  final String networkUrl;

  const InlineVideoPlayerWidget({super.key, required this.localPath, required this.networkUrl});

  @override
  State<InlineVideoPlayerWidget> createState() => _InlineVideoPlayerWidgetState();
}

class _InlineVideoPlayerWidgetState extends State<InlineVideoPlayerWidget> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      if (widget.localPath.isNotEmpty && File(widget.localPath).existsSync()) {
        _controller = VideoPlayerController.file(File(widget.localPath));
      } else if (widget.networkUrl.isNotEmpty) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.networkUrl));
      }
      if (_controller != null) {
        await _controller!.initialize();
        _controller!.setLooping(true);
        if (mounted) setState(() => _initialized = true);
      }
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(14)),
        child: SelectableText(
          widget.networkUrl.isNotEmpty ? widget.networkUrl : 'Video on device',
          style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 12),
        ),
      );
    }
    if (!_initialized || _controller == null) {
      return Container(
        height: 200,
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(16)),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
          IconButton(
            iconSize: 54,
            color: Colors.white.withOpacity(0.85),
            icon: Icon(_controller!.value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
            onPressed: () {
              setState(() {
                _controller!.value.isPlaying ? _controller!.pause() : _controller!.play();
              });
            },
          ),
        ],
      ),
    );
  }
}
