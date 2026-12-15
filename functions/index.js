/**
 * Cloud Functions are optional on this project (Blaze plan required).
 *
 * Spark / no-Blaze path (current):
 *   - Report, block, guidelines, account deletion, and moderator actions
 *     run in the Flutter app and are enforced by firestore.rules.
 *
 * If you later upgrade to Blaze, you can restore privileged callables here.
 * See functions/README.md.
 */
const { initializeApp } = require('firebase-admin/app');

initializeApp();
