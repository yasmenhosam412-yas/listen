# Rawi website update — review before launch

## Included
- Original bilingual landing page and shared-episode player, with new navigation and pricing preview.
- Separate bilingual pages: Pricing, About, Contact, Privacy Policy, Refund & Cancellation Policy, and Digital Service Delivery Policy.
- Shared stylesheet and Firebase Hosting configuration.

## Business details used
- Rawi Podcast
- Support: yasmenhosam412@gmail.com
- Phone: +20 102 419 3022
- Location: Mansoura, Dakahlia, Egypt
- Free plan: 0 EGP
- Proposed Premium plan: 49 EGP per month
- Premium features: offline downloads, advanced playback, Creator Studio

## Important launch blockers
1. **Paymob is not integrated in these static files.** The Premium CTA currently opens the Google Play listing; it does not initiate payment. Do not tell customers they can pay until a secure server-side Paymob integration is complete and tested.
2. **The app must enforce Premium entitlements.** Hide/gate offline downloads, advanced playback and Creator Studio according to the active subscription on the backend/app. A website price card alone does not create a working subscription.
3. **Confirm subscription renewal rules and cancellation flow.** The policies intentionally say checkout must disclose the exact renewal/cancellation method. Update them to match the final Paymob implementation before accepting money.
4. **Verify privacy disclosures against the real app.** Check Firebase/Supabase, authentication, analytics, crash reporting, storage, media, and payment SDKs; list the actual processors and data categories. The privacy page flags this as a required review.
5. **Copy the existing `assets/` folder from your current website project**, including `assets/icons/logo.png` and any other assets referenced by the site, into this package before deployment. The pasted HTML source did not include binary assets.
6. Test every page in English and Arabic, mobile layout, Google Play link, and direct URL loading in an incognito window.

## Deploy to Firebase Hosting
From this folder, after copying your existing assets:
```bash
firebase login
firebase use YOUR_FIREBASE_PROJECT_ID
firebase deploy --only hosting
```

This package is a website/code update for review, not a completed Paymob merchant integration or legal opinion.
