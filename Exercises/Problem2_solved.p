/*
Explanations
1 - For each block of InvoiceHeader was locking the table, while other calculations was happening. A temp-table is a better way to work.
2 - Once we are working with temp-table, we should find InvoiceHeader with exclusive-lock just in the moment of assign values and releasing it just after.
3 - Negative payment value should not exist, so we treat it, exposing a message to the log and do not concluding the assign (using next).
*/

/* ============================================
   processInvoicePayments.p
   Processes payments and closes paid invoices
   ============================================ */

   DEFINE VARIABLE vPaid      AS DECIMAL NO-UNDO.
   DEFINE VARIABLE vRemaining AS DECIMAL NO-UNDO.
   
   DEFINE TEMP-TABLE tt_InvoiceHeader like InvoiceHeader.

   FOR EACH InvoiceHeader no-lock
        WHERE InvoiceHeader.status = "OPEN":
        create tt_InvoiceHeader.
        buffer-copy InvoiceHeader to tt_InvoiceHeader.
   end.

   FOR EACH tt_InvoiceHeader :
   
       vPaid = 0.
   
       FOR EACH Payment NO-LOCK
           WHERE Payment.invoice-id = tt_InvoiceHeader.invoice-id:
           vPaid = vPaid + Payment.amount.
       END.
   
       vRemaining = tt_InvoiceHeader.total-amount - vPaid.
   
       IF vRemaining = 0 THEN DO:

            find first InvoiceHeader
                where InvoiceHeader.invoice-id = tt_InvoiceHeader.invoice-id
                exclusive-lock no-error.
            if avail InvoiceHeader then do:   
                assign InvoiceHeader.status = "CLOSED"
                       InvoiceHeader.closed-date = TODAY.
                release InvoiceHeader no-error.
            end.
            else do:
                /*Suposing this routine is logging*/
                message Substitute("Client &1 not found to be update.", tt_InvoiceHeader.invoice-id ).
                next.
            end.
       END.
       else if vRemaining < 0 THEN DO:

            /*Suposing this routine is logging*/
            message Substitute("Client &1 has negative amount of &1", tt_InvoiceHeader.invoice-id, vRemaining ).
            next.
       end.
   
       DISPLAY InvoiceHeader.invoice-id vRemaining.
   
   END.
   