-- AlterTable
ALTER TABLE "Product" ADD COLUMN     "preferred_supplier_id" TEXT;

-- AlterTable
ALTER TABLE "Purchase" ADD COLUMN     "payment_method" TEXT;

-- AddForeignKey
ALTER TABLE "Product" ADD CONSTRAINT "Product_preferred_supplier_id_fkey" FOREIGN KEY ("preferred_supplier_id") REFERENCES "Supplier"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
