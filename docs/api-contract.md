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

## Sales (`/api/sales`)

All `/api/sales` endpoints require `Authorization: Bearer <token>`.

### `POST /api/sales` (Admin & Staff)
Records an atomic sale, deducts product stock conditionally, snapshots `unitCost` on `SaleItem`, and writes `OUT` `StockMovement` rows.

**Request:**
```json
{
  "clientRequestId": "550e8400-e29b-41d4-a716-446655440000",
  "customer": "Ramesh Store",
  "items": [
    { "productId": "<uuid>", "quantity": 2 }
  ]
}
```
* `201 Created`: `{ "sale": { "id", "clientRequestId", "customer", "totalAmount", "soldBy", "createdAt", "items": [{ "productId", "name", "unit", "quantity", "unitPrice", "lineTotal" }] } }` (never includes `costPrice` or `unitCost`).
* `200 OK` (Duplicate `clientRequestId`): `{ "sale": { ... }, "duplicate": true }` — original sale returned with no extra stock deduction.
* `400 Bad Request`: Validation error, duplicate `productId` in `items`, product not found, or `"Not enough stock for <product>"` (entire transaction rolled back).

### `GET /api/sales` (Admin & Staff)
Lists paginated sales newest first (`?from=YYYY-MM-DD&to=YYYY-MM-DD&page=1&limit=50`). Admin sees all shop sales; Staff sees only their own sales.
* `200 OK`: `{ "items": [ ... ], "page": 1, "limit": 50, "total": 12 }`

### `GET /api/sales/:id` (Admin & Staff)
Fetches a single sale by ID (Staff can only fetch their own sales).
* `200 OK`: `{ "sale": { ... } }`
* `404 Not Found`: `{ "error": "Sale not found" }`

### `GET /api/sales/summary` (Admin Only)
Returns today's Nepal-timezone (`UTC+05:45`) sales and profit summary (`?date=YYYY-MM-DD` optional, defaults to today in Nepal).
* `200 OK`: `{ "date": "2026-12-01", "totalSales": 1500, "estimatedProfit": 350, "saleCount": 4, "itemsSold": 9, "lowStockCount": 2 }`
* `403 Forbidden`: If called by `STAFF`.

---

## Stock Movements (`/api/products/:id/movements`)

### `GET /api/products/:id/movements` (Admin Only)
Lists paginated stock audit movements (`IN`, `OUT`, `ADJUSTMENT`) for one active product, newest first (`?page=1&limit=50`).
* `200 OK`: `{ "items": [{ "id", "type", "quantity", "quantityBefore", "quantityAfter", "note", "saleId", "purchaseId", "by", "createdAt" }], "page": 1, "limit": 50, "total": 5 }`
* `403 Forbidden`: If called by `STAFF`.
* `404 Not Found`: `{ "error": "Product not found" }`

## Suppliers (`/api/suppliers`) — Admin Only

All `/api/suppliers` endpoints require `Authorization: Bearer <token>` with role `ADMIN` (`STAFF` receives `403`).

### `GET /api/suppliers`
Lists shop suppliers (`?search=<name>` optional) with computed `balance` (`SUM(totalAmount) - SUM(paidAmount) - SUM(payments)`).
* `200 OK`: `{ "items": [{ "id", "name", "phone", "address", "balance", "createdAt" }] }`

### `POST /api/suppliers`
Creates a supplier (`name` required, `phone` and `address` optional).
* `201 Created`: `{ "supplier": { "id", "name", "phone", "address", "balance": 0, "createdAt" } }`

### `GET /api/suppliers/:id`
Returns supplier profile with computed `balance` and combined `ledger` (`PURCHASE` and `PAYMENT` entries, newest first).
* `200 OK`: `{ "supplier": { ... }, "ledger": [{ "type", "id", "date", "amount", ... }] }`
* `404 Not Found`: `{ "error": "Supplier not found" }`

### `PATCH /api/suppliers/:id`
Updates supplier `name`, `phone`, or `address`.
* `200 OK`: `{ "supplier": { ... } }`

### `POST /api/suppliers/:id/payments`
Records an idempotent supplier payment (`clientRequestId`, `amount`, `method`: `CASH | BANK_TRANSFER | ESEWA | KHALTI | OTHER`, `note`). Locks the supplier row (`FOR UPDATE`) so concurrent payments cannot exceed `balance`.
* `201 Created`: `{ "payment": { "id", "supplierId", "amount", "method", "note", "createdAt" } }`
* `200 OK` (Duplicate `clientRequestId`): `{ "payment": { ... }, "duplicate": true }`
* `400 Bad Request`: If `amount > balance`.

---

## Purchases (`/api/purchases`) — Admin Only

All `/api/purchases` endpoints require `Authorization: Bearer <token>` with role `ADMIN` (`STAFF` receives `403`).

### `POST /api/purchases`
Records a stock-in purchase, increments product `stockQty`, updates `costPrice` to the latest `unitCost`, writes `IN` `StockMovement` rows, and is idempotent on `(shopId, clientRequestId)`.
* `201 Created`: `{ "purchase": { "id", "clientRequestId", "supplierId", "supplierName", "totalAmount", "paidAmount", "dueAmount", "recordedBy", "createdAt", "items": [...] } }`
* `200 OK` (Duplicate `clientRequestId`): `{ "purchase": { ... }, "duplicate": true }`
* `400 Bad Request`: Validation error, unknown product, or `paidAmount > totalAmount`.

### `GET /api/purchases`
Lists paginated purchases newest first (`?supplierId=<uuid>&page=1&limit=50`).
* `200 OK`: `{ "items": [ ... ], "page": 1, "limit": 50, "total": 5 }`

### `GET /api/purchases/:id`
Fetches a single purchase by ID.
* `200 OK`: `{ "purchase": { ... } }`
* `404 Not Found`: `{ "error": "Purchase not found" }`

## Staff Users (`/api/users`) — Admin Only

All `/api/users` endpoints require `Authorization: Bearer <token>` with role `ADMIN` (`STAFF` receives `403`).

### `GET /api/users`
Lists all users in the shop ordered by role and creation date.
* `200 OK`: `{ "items": [{ "id", "username", "fullName", "role", "isActive", "createdAt" }] }`

### `POST /api/users`
Creates a new `STAFF` account (`username` 3–30 lowercase alphanumeric/dot/dash/underscore, `fullName`, `password` 8–72 chars). Role is always locked to `STAFF`.
* `201 Created`: `{ "user": { "id", "username", "fullName", "role": "STAFF", "isActive": true, "createdAt" } }`
* `409 Conflict`: `{ "error": "That username is already taken" }`

### `PATCH /api/users/:id`
Updates `fullName` or `isActive`. Owner (`ADMIN`) accounts cannot be deactivated (`400`).
* `200 OK`: `{ "user": { ... } }`
* `400 Bad Request`: `{ "error": "Owner accounts cannot be deactivated" }`

### `POST /api/users/:id/reset-password`
Resets a user's password (`password` 8–72 chars).
* `204 No Content`

### `GET /api/sales/trend` (Admin only)
Returns daily sales totals (`total` in NPR and `saleCount`) for the last 7 Nepal calendar days (`UTC+05:45`), ordered oldest first and ending today.
