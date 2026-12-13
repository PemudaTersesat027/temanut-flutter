import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:temanut_flutter/core/utils/formatters.dart';
import 'package:temanut_flutter/features/feed/application/feed_controller.dart';
import 'package:temanut_flutter/features/feed/application/rail_controller.dart';
import 'package:temanut_flutter/features/feed/data/feed_repository.dart';
import 'package:temanut_flutter/features/feed/domain/group_summary.dart';
import 'package:temanut_flutter/features/feed/domain/post.dart';
import 'package:temanut_flutter/features/feed/domain/suggested_account.dart';
import 'package:temanut_flutter/features/auth/domain/app_user.dart';
import 'package:temanut_flutter/features/feed/presentation/widgets/welcome_line.dart';

void main() {
  group('Formatters', () {
    test('builds initials from the first two words', () {
      expect(Formatters.initials('Rani Putri'), 'RP');
      expect(Formatters.initials('  budi  '), 'B');
      expect(Formatters.initials(''), '?');
    });

    test('normalises handles', () {
      expect(Formatters.handle('@rani'), '@rani');
      expect(Formatters.handle('rani'), '@rani');
      expect(Formatters.handle('   '), '');
      expect(Formatters.withoutAt('@@rani'), 'rani');
    });
  });

  group('Post.fromJson', () {
    test('parses author, counters, flags and image attachments', () {
      final post = Post.fromJson({
        'id': 'pst-1',
        'title': 'Jadwal belajar',
        'body': 'Kita mulai malam ini.',
        'category': 'question',
        'likes_count': 12,
        'comments_count': 3,
        'shares_count': 1,
        'viewer_has_liked': true,
        'viewer_has_saved': false,
        'created_at': '2026-12-10T10:00:00Z',
        'author': {
          'id': 'usr-1',
          'name': 'Rani Putri',
          'username': '@rani',
          'study_program': 'Manajemen',
          'account_type': 'student',
        },
        'attachments': [
          {
            'id': 'att-1',
            'name': 'catatan.png',
            'mime_type': 'image/png',
            'url': '/api/v1/uploads/att-1/file',
          },
          {
            'id': 'att-2',
            'name': 'materi.pdf',
            'mime_type': 'application/pdf',
            'url': '/api/v1/uploads/att-2/file',
          },
        ],
      });

      expect(post.id, 'pst-1');
      expect(post.categoryLabel, 'Diskusi');
      expect(post.likes, 12);
      expect(post.viewerHasLiked, isTrue);
      expect(post.author.name, 'Rani Putri');
      expect(post.author.handle, '@rani');
      expect(post.imageAttachments, hasLength(1));
      expect(post.imageAttachments.single.name, 'catatan.png');
    });

    test('reads the live API bookmark flag from viewer_has_bookmarked', () {
      final post = Post.fromJson({
        'id': 'pst-3',
        'viewer_has_bookmarked': true,
        'author': {'id': 'usr-3', 'name': 'Sari'},
      });

      expect(post.viewerHasSaved, isTrue);
    });
  });

  group('FeedState', () {
    test('falls back to the server flags when no local override exists', () {
      final post = Post.fromJson({
        'id': 'pst-2',
        'viewer_has_liked': true,
        'viewer_has_saved': false,
        'author': {'id': 'usr-2', 'name': 'Budi'},
      });

      const state = FeedState(
        filter: FeedFilter.forYou,
        posts: [],
        status: FeedStatus.ready,
        likedPosts: {},
        savedPosts: {},
        counts: {},
      );

      expect(state.isLiked(post), isTrue);
      expect(state.isSaved(post), isFalse);
      expect(state.countsFor(post).likes, 0);
    });
  });

  group('RailState', () {
    const user = AppUser(
      id: 'usr-9',
      name: 'Rani',
      username: '@rani',
      avatarUrl: '',
      coverUrl: '',
      bio: '',
      program: '',
      cohort: '',
      location: '',
      accountType: 'student',
      followersCount: 0,
      followingCount: 0,
      postsCount: 0,
      isFollowing: true,
    );
    const account = SuggestedAccount(user: user, reason: '');
    const group = GroupSummary(
      id: 'grp-1',
      name: 'Belajar Bareng',
      description: '',
      categoryLabel: 'Umum',
      privacy: 'public',
      coverUrl: '',
      avatarUrl: '',
      memberCount: 3,
      membersLabel: '3',
      isMember: true,
      role: 'member',
    );

    test('lets an explicit unfollow beat the server flag', () {
      const serverState = RailState();
      expect(serverState.isFollowing(account), isTrue);

      const unfollowed = RailState(following: {'usr-9': false});
      expect(unfollowed.isFollowing(account), isFalse);

      const refollowed = RailState(following: {'usr-9': true});
      expect(refollowed.isFollowing(account), isTrue);
    });

    test('lets an explicit leave beat the server flag', () {
      const serverState = RailState();
      expect(serverState.isJoined(group), isTrue);

      const left = RailState(joined: {'grp-1': false});
      expect(left.isJoined(group), isFalse);
    });
  });

  testWidgets('WelcomeLine greets the signed-in member', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WelcomeLine(name: 'Rani Putri'),
        ),
      ),
    );

    expect(find.textContaining('Ruangmu,'), findsOneWidget);
    expect(find.textContaining('Rani Putri.'), findsOneWidget);
    expect(find.text('BERANDA TEMANUT'), findsOneWidget);
  });
}
