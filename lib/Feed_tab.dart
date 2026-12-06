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
    String postType = 'News / Post';
    String? pickedLocalPath;
    String? pickedFileName;
    bool isVideoFile = false;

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Create Post / Share Media',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: postType,
                  dropdownColor: const Color(0xFF1E1E2E),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'News / Post', child: Text('📰 News / Community Post')),
                    DropdownMenuItem(value: 'Video Post', child: Text('🎬 Video Post')),
                    DropdownMenuItem(value: 'Large File (2GB+)', child: Text('📦 Large File (2GB+ Ready)')),
                  ],
                  onChanged: (val) => setModalState(() => postType = val ?? 'News / Post'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textController,
                  maxLines: 3,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Write news, update, or caption...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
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
                        icon: const Icon(Icons.video_library, color: Colors.purpleAccent),
                        label: const Text('Pick Video', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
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
                        icon: const Icon(Icons.attach_file, color: Colors.cyanAccent),
                        label: const Text('Pick 2GB+ File', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
                if (pickedFileName != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(isVideoFile ? Icons.movie : Icons.insert_drive_file, color: Colors.amberAccent),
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
                const SizedBox(height: 10),
                TextField(
                  controller: linkController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Direct MP4 Video / Cloud Link (Optional)',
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
                        'createdAt': FieldValue.serverTimestamp(),
                      });

                      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
                        'points': FieldValue.increment(5),
                        'postsCount': FieldValue.increment(1),
                      });

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Published successfully!')),
                        );
                      }
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Publish Now'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.deepPurpleAccent,
        foregroundColor: Colors.white,
        onPressed: () => _showCreatePostDialog(context),
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Create'),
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
              child: Text('No posts yet. Tap + Create to share news, videos, or files!'),
            );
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
              final localPath = (data['localPath'] ?? '').toString();
              final fileName = (data['fileName'] ?? '').toString();
              final fileSize = (data['fileSize'] ?? '').toString();
              final isVideo = data['isVideo'] == true;
              final category = (data['category'] ?? 'News / Post').toString();
              final authorUid = (data['uid'] ?? '').toString();

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.deepPurpleAccent,
                            child: Text(
                              (data['user'] ?? 'M').toString()[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['user'] ?? 'Member',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15)),
                                Text(category, style: const TextStyle(fontSize: 11, color: Colors.cyanAccent)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if ((data['text'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(data['text'], style: const TextStyle(fontSize: 15, color: Colors.white)),
                      ],
                      if (isVideo && (localPath.isNotEmpty || fileLink.isNotEmpty)) ...[
                        const SizedBox(height: 12),
                        InlineVideoPlayerWidget(
                          localPath: localPath,
                          networkUrl: fileLink,
                        ),
                      ] else if (fileLink.isNotEmpty || fileName.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.folder_zip, color: Colors.amberAccent, size: 28),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fileName.isNotEmpty ? fileName : 'Shared Cloud File',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    if (fileSize.isNotEmpty)
                                      Text('Size: $fileSize',
                                          style: const TextStyle(fontSize: 11, color: Colors.cyanAccent)),
                                    if (fileLink.isNotEmpty)
                                      Text(fileLink,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11, color: Colors.white60)),
                                  ],
                                ),
                              ),
                              if (fileLink.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.copy, color: Colors.white70, size: 20),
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
                      const Divider(color: Colors.white12, height: 22),
                      InkWell(
                        onTap: () => _toggleLike(doc.id, authorUid, likes),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isLiked ? Icons.favorite : Icons.favorite_border,
                              color: isLiked ? Colors.pinkAccent : Colors.white70,
                            ),
                            const SizedBox(width: 6),
                            Text('${likes.length}', style: const TextStyle(color: Colors.white)),
                          ],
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
        decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10)),
        child: SelectableText(
          widget.networkUrl.isNotEmpty ? widget.networkUrl : 'Video saved on device',
          style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 12),
        ),
      );
    }
    if (!_initialized || _controller == null) {
      return Container(
        height: 180,
        decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(12)),
        child: const Center(child: CircularProgressIndicator()),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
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
