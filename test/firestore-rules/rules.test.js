/**
 * Firestore security rules tests (Firebase Emulator).
 * Run from repo root:
 *   cd test/firestore-rules && npm install
 *   npm test
 */
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';

const __dirname = dirname(fileURLToPath(import.meta.url));
const rules = readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8');

let testEnv;

test.before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'liste-2556d',
    firestore: { rules, host: '127.0.0.1', port: 8080 },
  });
});

test.after(async () => {
  await testEnv?.cleanup();
});

test.beforeEach(async () => {
  await testEnv.clearFirestore();
});

async function seed(dataFn) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await dataFn(db);
  });
}

test('unauthenticated user cannot create a report', async () => {
  const db = testEnv.unauthenticatedContext().firestore();
  await assertFails(
    db.doc('reports/anon_podcast_owner1').set({
      reporterId: 'anon',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'owner1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    }),
  );
});

test('forged podcast ownership on report is rejected', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('reporter1').firestore();
  await assertFails(
    db.doc('reports/reporter1_podcast_owner1').set({
      reporterId: 'reporter1',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'someone_else',
      podcastId: 'owner1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    }),
  );
});

test('authenticated user can submit a valid podcast report', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('reporter1').firestore();
  await assertSucceeds(
    db.doc('reports/reporter1_podcast_owner1').set({
      reporterId: 'reporter1',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'owner1',
      podcastId: 'owner1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    }),
  );
});

test('duplicate active report create is rejected', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({ podcastName: 'A' });
    await db.doc('reports/reporter1_podcast_owner1').set({
      reporterId: 'reporter1',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'owner1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    });
  });
  const db = testEnv.authenticatedContext('reporter1').firestore();
  await assertFails(
    db.doc('reports/reporter1_podcast_owner1').set({
      reporterId: 'reporter1',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'owner1',
      reason: 'hate_speech',
      status: 'active',
      details: 'again',
    }),
  );
});

test('user cannot modify another users block list', async () => {
  const db = testEnv.authenticatedContext('attacker').firestore();
  await assertFails(
    db.doc('users/victim/blockedUsers/someone').set({
      blockedUserId: 'someone',
    }),
  );
});

test('owner can create own block record', async () => {
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertSucceeds(
    db.doc('users/user_a/blockedUsers/user_b').set({
      blockedUserId: 'user_b',
      createdAt: new Date(),
    }),
  );
});

test('wildcard cannot update blockedUsers (updates denied)', async () => {
  await seed(async (db) => {
    await db.doc('users/user_a/blockedUsers/user_b').set({
      blockedUserId: 'user_b',
    });
  });
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertFails(
    db.doc('users/user_a/blockedUsers/user_b').update({
      blockedUserId: 'user_c',
    }),
  );
});

test('owner cannot modify moderationStatus', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertFails(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'removed',
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1').update({
      podcastName: 'Renamed',
      moderationStatus: 'removed',
    }),
  );
  // Content-only update still allowed for owners of published podcasts.
  await assertSucceeds(
    db.doc('podcasts/owner1').update({
      podcastName: 'Renamed OK',
    }),
  );
});

test('non-moderator cannot remove podcast via moderation fields', async () => {
  await seed(async (db) => {
    await db.doc('users/user_a').set({ username: 'a' });
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertFails(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'removed',
      moderationUpdatedBy: 'user_a',
    }),
  );
});

test('moderator can remove podcast', async () => {
  await seed(async (db) => {
    await db.doc('users/mod1').set({ role: 'moderator', username: 'mod' });
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('mod1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'removed',
      moderationUpdatedAt: new Date(),
      moderationUpdatedBy: 'mod1',
      previousModerationStatus: 'published',
    }),
  );
});

test('signed-in list returns channels even when one is removed', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'Visible',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner2').set({
      podcastName: 'Legacy',
    });
    await db.doc('podcasts/owner3').set({
      podcastName: 'Hidden',
      moderationStatus: 'removed',
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  const snap = await assertSucceeds(db.collection('podcasts').get());
  const ids = snap.docs.map((doc) => doc.id).sort();
  assert.deepEqual(ids, ['owner1', 'owner2', 'owner3']);
  await assertFails(db.doc('podcasts/owner3').get());
  await assertSucceeds(db.doc('podcasts/owner1').get());
  await assertSucceeds(db.doc('podcasts/owner2').get());
});

test('public cannot read episodes of removed podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'removed',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Hidden',
      userId: 'owner1',
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertFails(db.doc('podcasts/owner1/episodes_published/ep1').get());
  await assertFails(db.doc('podcasts/owner1').get());
});

test('owner can still read own removed podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'removed',
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(db.doc('podcasts/owner1').get());
});

test('reporter cannot change report status themselves', async () => {
  await seed(async (db) => {
    await db.doc('reports/reporter1_user_target1').set({
      reporterId: 'reporter1',
      targetType: 'user',
      targetId: 'target1',
      targetUserId: 'target1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    });
  });
  const db = testEnv.authenticatedContext('reporter1').firestore();
  await assertFails(
    db.doc('reports/reporter1_user_target1').update({
      status: 'dismissed',
    }),
  );
});

test('episode wildcard OR bypass is closed for removed podcasts', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'removed',
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/new_ep').set({
      title: 'Should not publish',
      userId: 'owner1',
    }),
  );
});

test('podcast owner can delete another users interaction under own podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
    });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .set({
        liked: true,
        userId: 'listener1',
      });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .delete(),
  );
});

test('user cannot delete interaction under someone else podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
    });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .set({
        liked: true,
        userId: 'listener1',
      });
  });
  const db = testEnv.authenticatedContext('attacker').firestore();
  await assertFails(
    db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .delete(),
  );
});

test('podcast owner can delete reviews and ratings under own podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
    });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/reviews/listener1')
      .set({
        userId: 'listener1',
        comment: 'hi',
        rating: 5,
      });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/ratings/listener1')
      .set({
        userId: 'listener1',
        rating: 4,
      });
    await db.doc('podcasts/owner1/ratings/listener1').set({
      userId: 'listener1',
      rating: 5,
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1/episodes_published/ep1/reviews/listener1').delete(),
  );
  await assertSucceeds(
    db.doc('podcasts/owner1/episodes_published/ep1/ratings/listener1').delete(),
  );
  await assertSucceeds(db.doc('podcasts/owner1/ratings/listener1').delete());
});

test('podcast owner cannot update another users interaction', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
    });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .set({
        liked: true,
        userId: 'listener1',
      });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertFails(
    db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .update({ liked: false }),
  );
});

test('account-deletion delete rules do not weaken report create', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('reporter1').firestore();
  await assertSucceeds(
    db.doc('reports/reporter1_podcast_owner1').set({
      reporterId: 'reporter1',
      targetType: 'podcast',
      targetId: 'owner1',
      targetUserId: 'owner1',
      podcastId: 'owner1',
      reason: 'spam_or_misleading',
      status: 'active',
      details: '',
    }),
  );
});

test('account-deletion delete rules do not weaken block create', async () => {
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertSucceeds(
    db.doc('users/user_a/blockedUsers/user_c').set({
      blockedUserId: 'user_c',
      createdAt: new Date(),
    }),
  );
});

test('moderator can still remove podcast after deletion rule split', async () => {
  await seed(async (db) => {
    await db.doc('users/mod1').set({ role: 'moderator', username: 'mod' });
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('mod1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'removed',
      moderationUpdatedAt: new Date(),
      moderationUpdatedBy: 'mod1',
      previousModerationStatus: 'published',
    }),
  );
});

test('listener can write own interaction under published podcast', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
      mediaUrl: 'https://example.com/a.mp3',
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertSucceeds(
    db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .set({
        viewed: true,
        liked: true,
        completed: true,
        userId: 'listener1',
      }),
  );
});

test('listener cannot update episode title mediaUrl or moderationStatus', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
      mediaUrl: 'https://example.com/a.mp3',
      moderationStatus: 'published',
      stats: { likes_count: 0 },
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1').update({
      title: 'Hacked',
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1').update({
      mediaUrl: 'https://evil.example/x.mp3',
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1').update({
      moderationStatus: 'removed',
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1').update({
      stats: { likes_count: 999 },
    }),
  );
});

test('listener cannot forge channel owner fields or rating aggregates', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
      rating_sum: 10,
      rating_count: 2,
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertFails(
    db.doc('podcasts/owner1').update({
      podcastName: 'Stolen',
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1').update({
      rating_sum: 999,
      rating_count: 1,
    }),
  );
  await assertSucceeds(
    db.doc('podcasts/owner1/ratings/listener1').set({
      rating: 4,
      userId: 'listener1',
      ratingDelta: 4,
      ratingCountDelta: 1,
    }),
  );
});

test('listener cannot interact when podcast is removed', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'removed',
    });
    await db.doc('podcasts/owner1/episodes_published/ep1').set({
      title: 'Ep',
      userId: 'owner1',
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertFails(
    db
      .doc('podcasts/owner1/episodes_published/ep1/interactions/listener1')
      .set({ viewed: true, userId: 'listener1' }),
  );
});

test('owner can backfill missing moderationStatus to published', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'Legacy Channel',
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'published',
    }),
  );
});

test('listener can write statistics aggregate but not other docs', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'A',
      moderationStatus: 'published',
    });
  });
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1/episodes_published/ep1/statistics/aggregate').set({
      listeners_count: 1,
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1/statistics/other').set({
      listeners_count: 1,
    }),
  );
  await assertFails(
    db.doc('podcasts/owner1/episodes_published/ep1/statistics/aggregate').delete(),
  );
});

test('podcast owner can delete statistics during account cleanup', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({ podcastName: 'A' });
    await db
      .doc('podcasts/owner1/episodes_published/ep1/statistics/aggregate')
      .set({ listeners_count: 1 });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    db.doc('podcasts/owner1/episodes_published/ep1/statistics/aggregate').delete(),
  );
});

test('signed-in user can create another users notice but cannot delete it', async () => {
  const sender = testEnv.authenticatedContext('sender1').firestore();
  await assertSucceeds(
    sender.doc('user_notices/recipient1/items/n1').set({
      title: 'Hello',
      body: 'Body',
      kind: 'club_invite',
      data: { clubId: 'c1' },
      createdAt: new Date(),
    }),
  );
  await assertFails(sender.doc('user_notices/recipient1/items/n1').delete());
  const owner = testEnv.authenticatedContext('recipient1').firestore();
  await assertSucceeds(owner.doc('user_notices/recipient1/items/n1').delete());
});

test('ad click counter can be updated but not deleted', async () => {
  const db = testEnv.authenticatedContext('listener1').firestore();
  await assertSucceeds(
    db.doc('ad_clicks/playo').set({
      name: 'PLAYO',
      clicks: 1,
      updatedAt: new Date(),
    }),
  );
  await assertSucceeds(
    db.doc('ad_clicks/playo').update({
      clicks: 2,
      updatedAt: new Date(),
    }),
  );
  await assertFails(db.doc('ad_clicks/playo').delete());
  await assertFails(
    db.doc('ad_clicks/unknown').set({
      name: 'X',
      clicks: 1,
      updatedAt: new Date(),
    }),
  );
});

test('leaderboard write is limited to the signed-in user', async () => {
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertSucceeds(
    db.doc('listening_leaderboard/user_a').set({
      uid: 'user_a',
      username: 'A',
      coachPoints: 1,
    }),
  );
  await assertFails(
    db.doc('listening_leaderboard/user_b').set({
      uid: 'user_b',
      username: 'B',
      coachPoints: 99,
    }),
  );
});

test('cheer create must be authored by the signed-in user', async () => {
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertSucceeds(
    db.doc('listener_cheers/user_a_user_b_fire_2026-12-15').set({
      fromId: 'user_a',
      toId: 'user_b',
      kind: 'fire',
    }),
  );
  await assertFails(
    db.doc('listener_cheers/user_b_user_a_fire_2026-12-15').set({
      fromId: 'user_b',
      toId: 'user_a',
      kind: 'fire',
    }),
  );
});

test('broadcast write requires publisherUserId to be the caller', async () => {
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    db.doc('notification_broadcasts/channel_owner1').set({
      publisherUserId: 'owner1',
      status: 'pending',
      title: 'New',
    }),
  );
  const other = testEnv.authenticatedContext('listener1').firestore();
  await assertFails(
    other.doc('notification_broadcasts/channel_owner1').update({
      title: 'Hijacked',
      publisherUserId: 'listener1',
    }),
  );
});

test('challenge create is host-only and strangers cannot update', async () => {
  const host = testEnv.authenticatedContext('host1').firestore();
  await assertSucceeds(
    host.doc('listening_challenges/c1').set({
      hostId: 'host1',
      opponentId: 'opp1',
      participantIds: ['host1', 'opp1'],
      status: 'pending',
    }),
  );
  const stranger = testEnv.authenticatedContext('stranger').firestore();
  await assertFails(
    stranger.doc('listening_challenges/c1').update({ status: 'cancelled' }),
  );
  const opponent = testEnv.authenticatedContext('opp1').firestore();
  await assertSucceeds(
    opponent.doc('listening_challenges/c1').update({ status: 'active' }),
  );
});

test('club owner creates and deletes; stranger cannot edit the name', async () => {
  const owner = testEnv.authenticatedContext('owner1').firestore();
  await assertSucceeds(
    owner.doc('listening_clubs/club1').set({
      name: 'Night listeners',
      ownerId: 'owner1',
      memberIds: ['owner1'],
    }),
  );
  const stranger = testEnv.authenticatedContext('stranger').firestore();
  await assertFails(
    stranger.doc('listening_clubs/club1').update({ name: 'Taken' }),
  );
  await assertSucceeds(
    stranger.doc('listening_clubs/club1').update({
      memberIds: ['owner1', 'stranger'],
    }),
  );
  await assertFails(stranger.doc('listening_clubs/club1').delete());
  await assertSucceeds(owner.doc('listening_clubs/club1').delete());
});

test('daily head-to-head lock can be created but not overwritten', async () => {
  const db = testEnv.authenticatedContext('user_a').firestore();
  await assertSucceeds(
    db.doc('daily_head_to_head/user_b_2026-12-15').set({
      challengeId: 'c1',
      dayKey: '2026-12-15',
      createdAt: new Date(),
    }),
  );
  await assertFails(
    db.doc('daily_head_to_head/user_b_2026-12-15').update({
      challengeId: 'c2',
    }),
  );
});

test('every signed-in user can read home recommendations', async () => {
  await seed(async (db) => {
    await db.doc('app_config/home_recommendations').set({
      podcastIds: ['series-1'],
      episodeIds: ['episode-1'],
    });
  });
  const listener = testEnv.authenticatedContext('listener1').firestore();
  await assertSucceeds(listener.doc('app_config/home_recommendations').get());
  const anon = testEnv.unauthenticatedContext().firestore();
  await assertFails(anon.doc('app_config/home_recommendations').get());
  await assertFails(listener.doc('app_config/other').get());
});

test('owner cannot backfill moderationStatus to removed', async () => {
  await seed(async (db) => {
    await db.doc('podcasts/owner1').set({
      podcastName: 'Legacy Channel',
    });
  });
  const db = testEnv.authenticatedContext('owner1').firestore();
  await assertFails(
    db.doc('podcasts/owner1').update({
      moderationStatus: 'removed',
    }),
  );
});
