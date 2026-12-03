# Architecture

## System overview
```mermaid
flowchart LR
    subgraph Phone["Android phone (Flutter app)"]
        UI["Screens and widgets"] --> SVC["Services and ApiClient"]
    end
    subgraph Server["Node.js and Express API"]
        MW["Middleware: rate limit, JWT check, role check, Zod validation"] --> CTRL["Controllers: business rules and transactions"]
        CTRL --> ORM["Prisma ORM"]
    end
    SVC -->|"JSON over HTTP, JWT in header"| MW
    ORM --> DB[("PostgreSQL")]
```

## Data model
```mermaid
erDiagram
    SHOP ||--o{ USER : employs
    SHOP ||--o{ PRODUCT : stocks
    SHOP ||--o{ SUPPLIER : buys_from
    SUPPLIER ||--o{ PURCHASE : supplies
    SUPPLIER ||--o{ SUPPLIER_PAYMENT : receives
    USER |o--o{ SALE : makes
    USER |o--o{ PURCHASE : records
    SALE ||--|{ SALE_ITEM : contains
    PURCHASE ||--|{ PURCHASE_ITEM : contains
    PRODUCT ||--o{ SALE_ITEM : sold_in
    PRODUCT ||--o{ PURCHASE_ITEM : bought_in
    PRODUCT ||--o{ STOCK_MOVEMENT : has_history
    SALE |o--o{ STOCK_MOVEMENT : causes
    PURCHASE |o--o{ STOCK_MOVEMENT : causes

    SHOP {
        string id PK
        string name
    }
    USER {
        string id PK
        string shopId FK
        string username
        string role "ADMIN or STAFF"
        boolean isActive
    }
    PRODUCT {
        string id PK
        string shopId FK
        string name
        string sku
        decimal costPrice
        decimal sellingPrice
        int stockQty
        int lowStockAlert
        boolean isActive
    }
    STOCK_MOVEMENT {
        string id PK
        string productId FK
        string type "IN, OUT or ADJUSTMENT"
        int quantity
        int quantityBefore
        int quantityAfter
        string saleId FK
        string purchaseId FK
    }
    SALE {
        string id PK
        string userId FK
        string clientRequestId "unique per shop"
        decimal totalAmount
    }
    SALE_ITEM {
        string id PK
        string saleId FK
        string productId FK
        int quantity
        decimal unitPrice
        decimal unitCost
    }
    PURCHASE {
        string id PK
        string supplierId FK
        string clientRequestId "unique per shop"
        decimal totalAmount
        decimal paidAmount
    }
    PURCHASE_ITEM {
        string id PK
        string purchaseId FK
        string productId FK
        int quantity
        decimal unitCost
    }
    SUPPLIER {
        string id PK
        string name
        string phone
    }
    SUPPLIER_PAYMENT {
        string id PK
        string supplierId FK
        string clientRequestId "unique per shop"
        decimal amount
        string method
    }
```

## Recording a sale
```mermaid
sequenceDiagram
    actor Staff
    participant App as Flutter app
    participant API as Express API
    participant DB as PostgreSQL
    Staff->>App: Tap Confirm sale
    App->>API: POST /api/sales with clientRequestId, items and JWT
    API->>API: Verify JWT, check role, validate input
    API->>DB: Look up clientRequestId
    alt Already recorded
        DB-->>API: Existing sale
        API-->>App: 200 duplicate, original sale returned
    else New sale
        API->>DB: Begin transaction
        API->>DB: For each item, reduce stock only if enough is left
        API->>DB: Save sale, items and stock movements with before and after quantities
        alt Not enough stock
            API-->>DB: Roll back everything
            API-->>App: 400 Not enough stock
        else Enough stock
            API->>DB: Commit
            API-->>App: 201 sale recorded
        end
    end
    App-->>Staff: Confirmation and refreshed stock
```
