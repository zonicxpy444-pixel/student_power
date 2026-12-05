import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ==================== TASKS & +70 PTS REFERRAL TAB ====================
class TasksTab extends StatelessWidget {
  const TasksTab({super.key});

  Future<void> _claimReward(BuildContext context, String uid, String taskId, int rewardPts) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'points': FieldValue.increment(rewardPts),
      'claimedTasks': FieldValue.arrayUnion([taskId]),
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reward Claimed! +$rewardPts Points added!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final userData = (snapshot.data!.data() as Map<String, dynamic>?) ?? {};
        final refCode = userData['referralCode'] ?? 'SP00000';
        final postsCount = userData['postsCount'] ?? 0;
        final likesGiven = userData['likesGiven'] ?? 0;
        final referralsCount = userData['referralsCount'] ?? 0;
        final claimed = List<String>.from(userData['claimedTasks'] ?? []);

        final List> missions = [
          {
            'id': 'first_post',
            'title': 'Publish Your First Post / Reel',
            'desc': 'Share 1 post, news, or reel in the community',
            'pts': 15,
            'progress': postsCount >= 1 ? 1 : 0,
            'target': 1,
          },
          {
            'id': 'five_posts',
            'title': 'Active Creator (5 Posts)',
            'desc': 'Create 5 posts or reels ($postsCount/5)',
            'pts': 40,
            'progress': postsCount > 5 ? 5 : postsCount,
            'target': 5,
          },
          {
            'id': 'support_5',
            'title': 'Community Supporter',
            'desc': 'Like 5 posts or reels from members ($likesGiven/5)',
            'pts': 15,
            'progress': likesGiven > 5 ? 5 : likesGiven,
            'target': 5,
          },
          {
            'id': 'refer_1',
            'title': 'First Referral Bonus',
            'desc': 'Invite 1 friend with your referral code ($referralsCount/1)',
            'pts': 70,
            'progress': referralsCount >= 1 ? 1 : 0,
            'target': 1,
          },
        ];

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              color: Colors.deepPurple.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.card_giftcard, color: Colors.deepPurple),
                        SizedBox(width: 8),
                        Text('Refer & Earn +70 Points!',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.deepPurple)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text('Share your code. When a friend joins with it, you get +70 pts & they get +20 pts!'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.deepPurple),
                            ),
                            child: Text(
                              refCode,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: refCode));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Referral code copied!')),
                            );
                          },
                          icon: const Icon(Icons.copy),
                          label: const Text('Copy'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text('App Official Missions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...missions.map((m) {
              final isClaimed = claimed.contains(m['id']);
              final isCompleted = (m['progress'] as int) >= (m['target'] as int);

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isClaimed ? Colors.green.shade100 : Colors.deepPurple.shade100,
                    child: Icon(
                      isClaimed ? Icons.check_circle : Icons.bolt,
                      color: isClaimed ? Colors.green : Colors.deepPurple,
                    ),
                  ),
                  title: Text(m['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(m['desc']),
                  trailing: isClaimed
                      ? const Chip(label: Text('Claimed'))
                      : ElevatedButton(
                          onPressed: isCompleted ? () => _claimReward(context, uid, m['id'], m['pts']) : null,
                          child: Text('+${m['pts']} pts'),
                        ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

// ==================== LIVE LEADERBOARD TAB ====================
class LeaderboardTab extends StatelessWidget {
  const LeaderboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .orderBy('points', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final users = snapshot.data!.docs;
        if (users.isEmpty) return const Center(child: Text('No members ranked yet.'));

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final data = users[index].data() as Map<String, dynamic>;
            final rank = index + 1;
            Color badgeColor = Colors.deepPurple;
            if (rank == 1) badgeColor = Colors.amber.shade700;
            if (rank == 2) badgeColor = Colors.grey.shade600;
            if (rank == 3) badgeColor = Colors.brown.shade500;

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: badgeColor,
                  foregroundColor: Colors.white,
                  child: Text('#$rank', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                title: Text(data['name'] ?? 'Member', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Posts: ${data['postsCount'] ?? 0} • Referrals: ${data['referralsCount'] ?? 0}'),
                trailing: Chip(
                  label: Text('${data['points'] ?? 0} pts', style: const TextStyle(fontWeight: FontWeight.bold)),
                  backgroundColor: Colors.amber.shade100,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
