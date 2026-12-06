import { onSchedule } from 'firebase-functions/v2/scheduler';
import { firestore } from '../admin';

const articles = firestore.collection('articles');

/**
 * Moves scheduled articles to `published` when their publishedAt time passes.
 */
export const publishScheduledArticles = onSchedule('every 15 minutes', async () => {
  const now = Date.now();
  const scheduled = await articles
    .where('status', '==', 'scheduled')
    .where('publishedAt', '<=', now)
    .get();

  const batch = firestore.batch();
  scheduled.docs.forEach((doc) => {
    batch.update(doc.ref, { status: 'published', updatedAt: now });
  });
  await batch.commit();
});