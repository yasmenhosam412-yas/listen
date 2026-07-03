const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

function stringifyData(data) {
  const out = {};
  if (!data || typeof data !== 'object') return out;
  for (const [key, value] of Object.entries(data)) {
    out[key] = value == null ? '' : String(value);
  }
  return out;
}

exports.deliverNotificationBroadcast = onDocumentCreated(
  'notification_broadcasts/{broadcastId}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const payload = snap.data();
    if (!payload || payload.status !== 'pending') return;

    const topic = payload.topic;
    if (!topic) {
      await snap.ref.update({
        status: 'failed',
        error: 'missing topic',
        failedAt: FieldValue.serverTimestamp(),
      });
      return;
    }

    try {
      await getMessaging().send({
        topic,
        notification: {
          title: payload.title || 'Notification',
          body: payload.body || '',
        },
        data: stringifyData(payload.data),
      });

      await snap.ref.update({
        status: 'sent',
        sentAt: FieldValue.serverTimestamp(),
      });
    } catch (error) {
      await snap.ref.update({
        status: 'failed',
        error: String(error),
        failedAt: FieldValue.serverTimestamp(),
      });
      throw error;
    }
  },
);
