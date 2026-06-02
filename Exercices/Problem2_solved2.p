/* ============================================
   processInvoicePayments.p
   Processes payments and closes paid invoices

   Fixes applied:
   1. Bulk-read InvoiceHeader into temp-table — avoids long-running lock
   2. Bulk-read Payments into temp-table — eliminates N+1 query pattern
   3. EXCLUSIVE-LOCK acquired only at update time, released immediately after
   4. DO TRANSACTION ON ERROR UNDO, LEAVE wraps the update — ensures consistency
   5. Edge case: negative remaining amount logged and skipped
   6. Edge case: InvoiceHeader not found at update time logged and skipped
   7. DISPLAY uses tt_InvoiceHeader — InvoiceHeader may not be available
   ============================================ */

   DEFINE VARIABLE vPaid      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vRemaining AS DECIMAL NO-UNDO.
   
   /* Temp-tables for bulk-reading — no locks held during processing */
   DEFINE TEMP-TABLE tt_InvoiceHeader LIKE InvoiceHeader.
   
   DEFINE TEMP-TABLE tt_Payment
       FIELD invoice-id AS INTEGER
       FIELD amount     AS DECIMAL
       INDEX idx-invoice IS PRIMARY invoice-id.
   
   /* Bulk-read 1: open invoices */
   FOR EACH InvoiceHeader NO-LOCK
       WHERE InvoiceHeader.status = "OPEN":
       CREATE tt_InvoiceHeader.
       BUFFER-COPY InvoiceHeader TO tt_InvoiceHeader.
   END.
   
   /* Bulk-read 2: all payments for open invoices — eliminates N+1 */
   FOR EACH tt_InvoiceHeader,
       EACH Payment NO-LOCK
           WHERE Payment.invoice-id = tt_InvoiceHeader.invoice-id:
       CREATE tt_Payment.
       ASSIGN
           tt_Payment.invoice-id = Payment.invoice-id
           tt_Payment.amount     = Payment.amount.
   END.
   
   /* Main processing loop — no DB reads inside */
   FOR EACH tt_InvoiceHeader:
   
       vPaid = 0.
   
       /* Sum payments from temp-table — memory only, no DB read */
       FOR EACH tt_Payment
           WHERE tt_Payment.invoice-id = tt_InvoiceHeader.invoice-id:
           vPaid = vPaid + tt_Payment.amount.
       END.
   
       vRemaining = tt_InvoiceHeader.total-amount - vPaid.
   
       /* Edge case: negative remaining — overpayment or data issue */
       IF vRemaining < 0 THEN DO:
           MESSAGE Substitute("Invoice &1 has negative remaining amount of &2.",
               tt_InvoiceHeader.invoice-id, vRemaining).
           NEXT.
       END.
   
       /* Close fully paid invoices */
       IF vRemaining = 0 THEN DO:
   
           DO TRANSACTION ON ERROR UNDO, LEAVE:
               FIND FIRST InvoiceHeader
                   WHERE InvoiceHeader.invoice-id = tt_InvoiceHeader.invoice-id
                   EXCLUSIVE-LOCK NO-ERROR.
   
               IF AVAILABLE InvoiceHeader THEN DO:
                   ASSIGN
                       InvoiceHeader.status      = "CLOSED"
                       InvoiceHeader.closed-date = TODAY.
                   RELEASE InvoiceHeader.
               END.
               ELSE DO:
                   MESSAGE Substitute("Invoice &1 not found for update.",
                       tt_InvoiceHeader.invoice-id).
                   NEXT.
               END.
           END. /* transaction */
   
       END.
   
       DISPLAY tt_InvoiceHeader.invoice-id vRemaining.
   
   END. /* main loop */
   