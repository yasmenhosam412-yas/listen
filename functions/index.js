/**
 * Firebase Cloud Functions are no longer used for episode broadcasts
 * (Blaze billing required). Delivery runs on Supabase Edge Functions:
 *
 *   supabase/functions/deliver-episode-broadcast
 *
 * See that folder's README for deploy steps.
 *
 * Keep this file so `firebase deploy --only functions` does not fail
 * if someone still has the functions config enabled.
 */
const { initializeApp } = require('firebase-admin/app');

initializeApp();

// Intentionally empty — no paid Cloud Function triggers.
