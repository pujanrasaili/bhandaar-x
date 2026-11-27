# API contract

Errors always have the shape `{ "error": "message" }`.

## POST /api/auth/login
Request: `{ "username": "admin", "password": "..." }`
- 200: `{ "token": "<jwt>", "user": { "id", "shopId", "username", "fullName", "role": "ADMIN" | "STAFF" } }`
- 400: `{ "error": "Validation failed", "details": [{ "field", "message" }] }`
- 401: `{ "error": "Invalid username or password" }`
- 429: `{ "error": "Too many login attempts. Please try again in 15 minutes." }`

## GET /api/auth/me
Header: `Authorization: Bearer <token>`
- 200: `{ "user": { ... } }`
- 401: `{ "error": "..." }`

## GET /api/auth/admin-check
Temporary route for testing role access. Admin only.
- 200: `{ "message": "Admin access granted" }`
- 401 / 403: `{ "error": "..." }`
