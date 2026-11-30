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

## GET /api/products
Header: `Authorization: Bearer <token>`
Query: `?search=<name-or-sku>&lowStock=true|false&page=1&limit=50`
- 200: `{ "items": [{ "id", "name", "sku", "unit", "sellingPrice", "stockQty", "lowStockAlert", "isLowStock", "isActive", "createdAt", "updatedAt", "costPrice?" }], "page": 1, "limit": 50, "total": 10 }` (`costPrice` is included for `ADMIN` only)
- 400: `{ "error": "Invalid query parameters" }`
- 401: `{ "error": "..." }`

## GET /api/products/:id
Header: `Authorization: Bearer <token>`
- 200: `{ "product": { ... } }` (`costPrice` included for `ADMIN` only)
- 404: `{ "error": "Product not found" }`

## POST /api/products
Header: `Authorization: Bearer <token>` (`ADMIN` only)
Request: `{ "name": "Sunflower Oil 1L", "sku?": "OIL-1L", "unit?": "pcs", "costPrice?": 180, "sellingPrice?": 220, "lowStockAlert?": 5, "openingStock?": 40 }`
- 201: `{ "product": { ... } }` (creates an initial `IN` `StockMovement` if `openingStock > 0`)
- 400: `{ "error": "Validation failed", "details": [...] }`
- 403: `{ "error": "Forbidden" }`
- 409: `{ "error": "A record with this value already exists" }`

## PATCH /api/products/:id
Header: `Authorization: Bearer <token>` (`ADMIN` only)
Request: Any subset of `{ "name", "sku", "unit", "costPrice", "sellingPrice", "lowStockAlert" }` (`stockQty` is ignored)
- 200: `{ "product": { ... } }`
- 400 / 403 / 404 / 409: `{ "error": "..." }`

## DELETE /api/products/:id
Header: `Authorization: Bearer <token>` (`ADMIN` only)
Soft-deletes the product (`isActive = false`).
- 204: No content
- 403 / 404: `{ "error": "..." }`
