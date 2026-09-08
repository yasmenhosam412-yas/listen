# Paymob Premium

Creates a Paymob Intention, confirms a paid transaction, and restores
Premium from Firestore. The Paymob **secret key stays in Supabase Secrets**.

```
Flutter  →  paymob-premium (create)
         →  Unified Checkout WebView
Paymob   →  paymob-webhook (HMAC)
Flutter  →  paymob-premium (confirm / restore)
```

Deploy with `--no-verify-jwt` because the app authenticates with Firebase
ID tokens. The function verifies the token itself.

## Secrets

```powershell
npx supabase secrets set PAYMOB_SECRET_KEY=egy_sk_... --project-ref mgvsneoaiwwytwzpjjba
npx supabase secrets set PAYMOB_PUBLIC_KEY=egy_pk_... --project-ref mgvsneoaiwwytwzpjjba
npx supabase secrets set PAYMOB_HMAC_SECRET=your_hmac --project-ref mgvsneoaiwwytwzpjjba
```

Checkout is **card-only**. Mobile wallets are not offered.

Optional card integration ID (otherwise the function sends `card`):

```powershell
npx supabase secrets set PAYMOB_CARD_INTEGRATION_ID=5894529 --project-ref mgvsneoaiwwytwzpjjba
```

`FIREBASE_SERVICE_ACCOUNT_JSON` and `FIREBASE_WEB_API_KEY` are already
required by the other Edge Functions.

Optional:

```powershell
npx supabase secrets set PAYMOB_API_BASE=https://accept.paymob.com --project-ref mgvsneoaiwwytwzpjjba
npx supabase secrets set PAYMOB_CURRENCY=EGP --project-ref mgvsneoaiwwytwzpjjba
npx supabase secrets set PAYMOB_API_KEY=your_accept_api_key --project-ref mgvsneoaiwwytwzpjjba
```

`PAYMOB_API_KEY` is the Accept dashboard API key (`POST /api/auth/tokens`).
It is only used as a backup lookup while payment is still pending. Premium
is granted by `paymob-webhook` after Paymob confirms the transaction.

## Deploy

```powershell
npx supabase functions deploy paymob-premium --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
npx supabase functions deploy paymob-webhook --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
```

In the Paymob dashboard, set the processed-transaction callback to:

`https://mgvsneoaiwwytwzpjjba.supabase.co/functions/v1/paymob-webhook`

Amounts: monthly **49 EGP** (`4900` cents), yearly **299 EGP** (`29900` cents).
