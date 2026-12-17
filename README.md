# BhandaarX

Digital register for small and medium retail and wholesale businesses in Nepal: record stock,
sales, purchases and suppliers, with owner (Admin) and staff roles. Flutter, Node.js, PostgreSQL.

Module: CIS099-2 Mobile Application Development, Assessment 2.  
Team: Pujan Rasaili (2528898), Nimesh Karki (2439463).

## What works
- Sign-in with Admin and Staff roles. Cost prices and supplier data are hidden from Staff by the API, not only by the screens.
- Products: add, edit, archive, search, low-stock and out-of-stock labels.
- Sales: stock check, duplicate-submit protection, sales history.
- Purchases, suppliers and payments: balance calculated from records, overpayment blocked, duplicate protection.
- Admin dashboard: today's sales, estimated profit, low-stock list.
- Stock history on every change (before and after quantities).

## Not built (future work)
- Product images (Cloudinary), offline mode, barcode scanning, returns, multi-shop screens, iOS.
- Staff account management UI (staff user endpoints exist in the API only; mobile screens cover Admin and Staff operational workflows).

## Repository layout
- `backend/` — Express API, Prisma schema and migrations, scripts
- `mobile/` — Flutter app (Android)
- `docs/` — API contract, architecture, survey, evaluation plan and data

## Run the backend
Needs Node.js (LTS) and PostgreSQL.

```bash
cd backend
npm ci
copy .env.example .env
```

Edit `.env`: set `DATABASE_URL`, and a `JWT_SECRET` of 32+ characters:

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Create the database, apply migrations, seed and start:

```bash
psql -U postgres -c "CREATE DATABASE bhandaarx;"
npm run migrate
npx prisma db seed
npm run demo
npm run dev
```

The API listens on port `5000`. Check `http://localhost:5000/api/health`.

## Run the mobile app
Needs the Flutter SDK and an Android device or emulator.

```bash
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://<laptop-ip>:5000/api
```

The emulator reaches your laptop at `http://10.0.2`. On a real phone the address can also
be changed without rebuilding: long-press the "BhandaarX" title on the sign-in screen.

## Demo accounts (development only)
`admin` / `admin123` and `staff` / `staff123`, unless `SEED_ADMIN_PASSWORD` and `SEED_STAFF_PASSWORD` are set.

## Tests
```bash
npm run smoke                         # 29 API checks (leaves test data: run npm run fresh after)
node scripts/concurrency-test.js      # last-unit race and duplicate sale
node scripts/payment-concurrency-test.js # two full payments at once
npm run fresh                         # WARNING: deletes the demo shop's data, then reseeds
flutter analyze                       # from mobile/
node docs/evaluation/analyze.js       # usability results
```

## Security notes and limits
- Passwords are hashed (bcrypt), sessions use signed JWTs, roles are enforced on every API route, input is validated, and login is rate-limited.
- The demo runs over plain HTTP on a local network. A real deployment needs HTTPS, strong seed passwords, and the hidden server-address setting removed.

## More
`docs/api-contract.md`, `docs/architecture.md`, `docs/evaluation/`.

### Additional Verification & Demo Scripts
- `npm run demo-ready` — Resets demo data and seeds 12 sample sales across the last 6 days for the dashboard trend chart.
- `npm run isolation` — Runs 9 automated cross-tenant isolation checks verifying one shop cannot read or modify another shop's data.

## License

BhandaarX is licensed under the [MIT License](LICENSE).

Copyright (c) 2026 Pujan Rasaili and Nimesh Karki.