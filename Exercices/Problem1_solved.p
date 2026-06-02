/* Explanations

First, we had a serie of for each blocks nested, causing N+1 querie problem.
Second, some queries there was not no-lock clause and there is no assign/update operations.
To initialize the total, I used a break by customer-id with the first-of function.
Finally, the tax was being calculated based on gross value, when it should be net value.
*/

/* ============================================
   calculateCustomerTotals.p
   Calculates total invoiced amount per customer
   ============================================ */

   DEFINE VARIABLE vGross    AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vNet      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vDiscount AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vTax      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vFinal    AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vTotal    AS DECIMAL NO-UNDO.
   
   FOR EACH Customer no-lock,
       EACH InvoiceHeader no-lock
       WHERE InvoiceHeader.cust-id = Customer.cust-id,
       EACH InvoiceLine no-lock
       WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id
       break by Customer.cust-id:

        if first-of(Customer.cust-id) then
            assign vTotal = 0.
   
        ASSIGN
                vGross    = InvoiceLine.quantity * InvoiceLine.unit-price
                vDiscount = vGross * (InvoiceLine.discount-pct / 100)
                vNet      = vGross - vDiscount
                vTax      = vNet * (InvoiceLine.tax-pct / 100)
                vFinal    = vNet + vTax
   
                vTotal = vTotal + vFinal.
   
           
   
        if last-of(Customer.cust-id) then                
            DISPLAY Customer.cust-name vTotal.
   
   END. /* main */