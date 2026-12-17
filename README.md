# BhandaarX

[![CI](https://github.com/pujanrasaili/bhandaar-x/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/pujanrasaili/bhandaar-x/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

BhandaarX is a mobile inventory and business management
application designed for small and medium retail and wholesale
businesses in Nepal.

The application provides a digital register for managing products,
stock movements, sales, purchases, suppliers and payments, with
separate Admin and Staff access permissions.

## Project background

Developed for CIS099-2 Mobile Application Development,
Assessment 2, University of Bedfordshire.

**Developers:** Pujan Rasaili and Nimesh Karki.

## Features

- Secure authentication with Admin and Staff roles.
- Product creation, editing, archiving and search.
- Product images through Cloudinary signed uploads.
- Low-stock and out-of-stock indicators.
- Sales recording and transaction history.
- Purchase and supplier management.
- Supplier balance and payment tracking.
- Duplicate transaction prevention.
- Stock movement history with before and after quantities.
- Admin dashboard with sales, estimated profit and low-stock information.
- Server-side access control and cross-shop data isolation.

## Technology stack

| Layer | Technology |
|---|---|
| Mobile application | Flutter and Dart |
| Backend API | Node.js and Express.js |
| Database | PostgreSQL |
| ORM | Prisma |
| Image storage | Cloudinary |
| Authentication | JWT and bcrypt |
| Continuous integration | GitHub Actions |
| Security scanning | CodeQL and Dependabot |

## Repository structure

```text
bhandaar-x/
├── .github/       # CI workflows and contribution templates
├── backend/       # Express API, Prisma migrations and scripts
├── mobile/        # Flutter Android application
├── docs/          # Architecture, API and evaluation documentation
├── LICENSE
├── README.md
├── CONTRIBUTING.md
├── CODE_OF_CONDUCT.md
└── SECURITY.md
```

## Getting started

### Prerequisites

- Node.js 22 or a compatible LTS version
- PostgreSQL (tested with version 18)
- Flutter SDK (CI uses version 3.47.2)
- Android emulator or physical Android device
- Cloudinary account (optional, for product image uploads)

### Backend setup

From the repository root, open PowerShell:

```powershell
cd backend

if (-not (Test-Path .env)) {
    Copy-Item .env.example .env
}
```

Configure `DATABASE_URL` and `JWT_SECRET` in `.env`.

Generate a strong JWT secret:

```powershell
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Create a development database using pgAdmin or PostgreSQL CLI:

```sql
CREATE DATABASE bhandaarx;
```

Install dependencies, apply migrations and seed development data:

```powershell
npm ci
npm run migrate
npx --no-install prisma db seed
npm run demo
npm run dev
```

The API listens on port `5000` by default.

Health endpoint:

```text
http://localhost:5000/api/health
```

For image uploads, configure the following server-side environment
variables using your Cloudinary credentials:

- `CLOUDINARY_CLOUD_NAME`
- `CLOUDINARY_API_KEY`
- `CLOUDINARY_API_SECRET`

Never commit the `.env` file or secret credentials.

### Mobile setup

From the repository root:

```powershell
cd mobile
flutter pub get
```

For an Android emulator:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
```

For a physical Android device, use your development computer's
local network IP address instead of `10.0.2.2`.

Run the backend first and ensure that the device can reach it.

The server address can also be changed by long-pressing the
BhandaarX title on the sign-in screen.

### Demo accounts

The development seed provides Admin and Staff demo accounts.

Default credentials are documented in the development seed script.
Override them using `SEED_ADMIN_PASSWORD` and
`SEED_STAFF_PASSWORD` when seeding new accounts.

Demo credentials must not be used in production.

## Testing and continuous integration

GitHub Actions runs automated checks on pull requests and
pushes to the main branch.

### Automated test coverage

| Test suite | Checks |
|---|---:|
| Backend API smoke checks | 29 |
| Cross-tenant isolation checks | 9 |
| Flutter tests | 31 |
| Total | 69 |

The backend CI pipeline uses a temporary PostgreSQL service,
applies database migrations, seeds test data and executes API tests.

It also validates the Prisma schema, checks JavaScript syntax
and audits npm dependencies.

The mobile pipeline runs Flutter static analysis and automated tests.

### Running backend tests locally

Use a dedicated test database and start the API against that database.
Seed the required test users, products and suppliers first.

Ensure `API_URL` points to the test API and `DATABASE_URL`
points to the same isolated test database. If custom seed
passwords were used, set `ADMIN_PASSWORD` and
`STAFF_PASSWORD` before running the tests.

From `backend/`:

```powershell
npm run smoke
npm run isolation
```

These scripts perform actual API requests and database operations.
Do not run them against a production database.

Additional concurrency verification scripts:

```powershell
node scripts/concurrency-test.js
node scripts/payment-concurrency-test.js
```

### Running Flutter tests locally

From `mobile/`:

```powershell
flutter analyze --no-fatal-infos
flutter test
```

### Demo data utilities

The following commands are intended for disposable development
or demonstration environments only:

- `npm run fresh` — resets the demo shop's data and reseeds it.
- `npm run demo-ready` — resets demo data and adds sample sales
  history for the dashboard.

**Warning:** Both commands can delete existing demo shop data.
Do not execute them against a database containing important
business records.

## Security

- Password hashing with bcrypt.
- Signed JWT-based authentication.
- Server-side role-based access control.
- Input validation and login rate limiting.
- SHA-256 Cloudinary upload signatures.
- Automated dependency auditing and CodeQL scanning.
- Cross-tenant isolation verification.
- Protected main branch with required CI checks and code review.

The development environment uses local HTTP. Production deployment
requires HTTPS, secure configuration, strong credentials and
additional deployment-specific security review.

See [SECURITY.md](SECURITY.md) for vulnerability reporting.

## Known limitations and future work

- Offline operation and synchronisation.
- Barcode scanning.
- Product returns.
- Multi-shop management screens.
- Staff account management interface.
- iOS support.
- Production deployment and monitoring.

## Documentation

- [API contract](docs/api-contract.md)
- [Architecture](docs/architecture.md)
- [Evaluation](docs/evaluation/)
- [Contributing guidelines](CONTRIBUTING.md)
- [Code of conduct](CODE_OF_CONDUCT.md)
- [Security policy](SECURITY.md)

The usability evaluation can be analysed from the repository root:

```powershell
node docs/evaluation/analyze.js
```

## License

BhandaarX is licensed under the [MIT License](LICENSE).

Copyright (c) 2026 Pujan Rasaili and Nimesh Karki.