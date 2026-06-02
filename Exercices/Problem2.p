/* ============================================
   processInvoicePayments.p
   Processes payments and closes paid invoices
   ============================================ */

   DEFINE VARIABLE vPaid      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vRemaining AS DECIMAL NO-UNDO.
   
   FOR EACH InvoiceHeader
       WHERE InvoiceHeader.status = "OPEN":
   
       vPaid = 0.
   
       FOR EACH Payment NO-LOCK
           WHERE Payment.invoice-id = InvoiceHeader.invoice-id:
           vPaid = vPaid + Payment.amount.
       END.
   
       vRemaining = InvoiceHeader.total-amount - vPaid.
   
       IF vRemaining <= 0 THEN DO:
   
           InvoiceHeader.status = "CLOSED".
           InvoiceHeader.closed-date = TODAY.
   
       END.
   
       DISPLAY InvoiceHeader.invoice-id vRemaining.
   
   END.
   