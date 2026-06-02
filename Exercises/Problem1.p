/* ============================================
   calculateCustomerTotals.p
   Calculates total invoiced amount per customer
   ============================================ */

   DEFINE VARIABLE vGross    AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vDiscount AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vTax      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vFinal    AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vTotal    AS DECIMAL NO-UNDO.
   
   FOR EACH Customer:
   
       vTotal = 0.
   
       FOR EACH InvoiceHeader
           WHERE InvoiceHeader.cust-id = Customer.cust-id:
   
           FOR EACH InvoiceLine
               WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id:
   
               ASSIGN
                   vGross    = InvoiceLine.quantity * InvoiceLine.unit-price
                   vDiscount = vGross * (InvoiceLine.discount-pct / 100)
                   vNet      = vGross - vDiscount
                   vTax      = vGross * (InvoiceLine.tax-pct / 100)
                   vFinal    = vNet + vTax.
   
               vTotal = vTotal + vFinal.
   
           END. /* InvoiceLine */
   
       END. /* InvoiceHeader */
   
       DISPLAY Customer.cust-name vTotal.
   
   END. /* Customer */