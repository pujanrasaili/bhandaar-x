/*
  Warnings:

  - You are about to drop the column `product_id` on the `Purchase` table. All the data in the column will be lost.
  - You are about to drop the column `quantity` on the `Purchase` table. All the data in the column will be lost.
  - You are about to drop the column `unit_cost` on the `Purchase` table. All the data in the column will be lost.
  - You are about to drop the column `product_id` on the `Sale` table. All the data in the column will be lost.
  - You are about to drop the column `quantity` on the `Sale` table. All the data in the column will be lost.
  - You are about to drop the column `unit_price` on the `Sale` table. All the data in the column will be lost.
  - You are about to drop the column `balance` on the `Supplier` table. All the data in the column will be lost.
  - A unique constraint covering the columns `[shop_id,sku]` on the table `Product` will be added. If there are existing duplicate values, this will fail.
  - A unique constraint covering the columns `[shop_id,client_request_id]` on the table `Purchase` will be added. If there are existing duplicate values, this will fail.
  - A unique constraint covering the columns `[shop_id,client_request_id]` on the table `Sale` will be added. If there are existing duplicate values, this will fail.
  - Added the required column `client_request_id` to the `Purchase` table without a default value. This is not possible if the table is not empty.
  - Added the required column `client_request_id` to the `Sale` table without a default value. This is not possible if the table is not empty.
  - Added the required column `quantity_after` to the `StockMovement` table without a default value. This is not possible if the table is not empty.
  - Added the required column `quantity_before` to the `StockMovement` table without a default value. This is not possible if the table is not empty.

*/
-- DropForeignKey
ALTER TABLE "Purchase" DROP CONSTRAINT "Purchase_product_id_fkey";

-- DropForeignKey
ALTER TABLE "Sale" DROP CONSTRAINT "Sale_product_id_fkey";

-- DropForeignKey
ALTER TABLE "StockMovement" DROP CONSTRAINT "StockMovement_product_id_fkey";

-- AlterTable
ALTER TABLE "Product" ADD COLUMN     "is_active" BOOLEAN NOT NULL DEFAULT true;

-- AlterTable
ALTER TABLE "Purchase" DROP COLUMN "product_id",
DROP COLUMN "quantity",
DROP COLUMN "unit_cost",
ADD COLUMN     "client_request_id" TEXT NOT NULL,
ADD COLUMN     "user_id" TEXT;

-- AlterTable
ALTER TABLE "Sale" DROP COLUMN "product_id",
DROP COLUMN "quantity",
DROP COLUMN "unit_price",
ADD COLUMN     "client_request_id" TEXT NOT NULL;

-- AlterTable
ALTER TABLE "StockMovement" ADD COLUMN     "purchase_id" TEXT,
ADD COLUMN     "quantity_after" INTEGER NOT NULL,
ADD COLUMN     "quantity_before" INTEGER NOT NULL,
ADD COLUMN     "sale_id" TEXT;

-- AlterTable
ALTER TABLE "Supplier" DROP COLUMN "balance";

-- CreateTable
CREATE TABLE "PurchaseItem" (
    "id" TEXT NOT NULL,
    "purchase_id" TEXT NOT NULL,
    "product_id" TEXT NOT NULL,
    "quantity" INTEGER NOT NULL,
    "unit_cost" DECIMAL(10,2) NOT NULL,
    "line_total" DECIMAL(10,2) NOT NULL,

    CONSTRAINT "PurchaseItem_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "SaleItem" (
    "id" TEXT NOT NULL,
    "sale_id" TEXT NOT NULL,
    "product_id" TEXT NOT NULL,
    "quantity" INTEGER NOT NULL,
    "unit_price" DECIMAL(10,2) NOT NULL,
    "line_total" DECIMAL(10,2) NOT NULL,

    CONSTRAINT "SaleItem_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Product_shop_id_name_idx" ON "Product"("shop_id", "name");

-- CreateIndex
CREATE UNIQUE INDEX "Product_shop_id_sku_key" ON "Product"("shop_id", "sku");

-- CreateIndex
CREATE UNIQUE INDEX "Purchase_shop_id_client_request_id_key" ON "Purchase"("shop_id", "client_request_id");

-- CreateIndex
CREATE UNIQUE INDEX "Sale_shop_id_client_request_id_key" ON "Sale"("shop_id", "client_request_id");

-- CreateIndex
CREATE INDEX "StockMovement_shop_id_product_id_createdAt_idx" ON "StockMovement"("shop_id", "product_id", "createdAt");

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "Product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_sale_id_fkey" FOREIGN KEY ("sale_id") REFERENCES "Sale"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "StockMovement" ADD CONSTRAINT "StockMovement_purchase_id_fkey" FOREIGN KEY ("purchase_id") REFERENCES "Purchase"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Purchase" ADD CONSTRAINT "Purchase_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PurchaseItem" ADD CONSTRAINT "PurchaseItem_purchase_id_fkey" FOREIGN KEY ("purchase_id") REFERENCES "Purchase"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "PurchaseItem" ADD CONSTRAINT "PurchaseItem_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "Product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "SaleItem" ADD CONSTRAINT "SaleItem_sale_id_fkey" FOREIGN KEY ("sale_id") REFERENCES "Sale"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "SaleItem" ADD CONSTRAINT "SaleItem_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "Product"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "Product" ADD CONSTRAINT "product_stock_qty_nonneg" CHECK ("stock_qty" >= 0);
ALTER TABLE "Product" ADD CONSTRAINT "product_prices_nonneg" CHECK ("cost_price" >= 0 AND "selling_price" >= 0);
ALTER TABLE "SaleItem" ADD CONSTRAINT "sale_item_qty_positive" CHECK ("quantity" > 0);
ALTER TABLE "PurchaseItem" ADD CONSTRAINT "purchase_item_qty_positive" CHECK ("quantity" > 0);
ALTER TABLE "SupplierPayment" ADD CONSTRAINT "supplier_payment_positive" CHECK ("amount" > 0);