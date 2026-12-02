/*
  Warnings:

  - A unique constraint covering the columns `[shop_id,client_request_id]` on the table `SupplierPayment` will be added. If there are existing duplicate values, this will fail.
  - Added the required column `client_request_id` to the `SupplierPayment` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "SupplierPayment" ADD COLUMN     "client_request_id" TEXT NOT NULL,
ADD COLUMN     "user_id" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "SupplierPayment_shop_id_client_request_id_key" ON "SupplierPayment"("shop_id", "client_request_id");

-- AddForeignKey
ALTER TABLE "SupplierPayment" ADD CONSTRAINT "SupplierPayment_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;
