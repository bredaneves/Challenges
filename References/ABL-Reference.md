# ABL / Progress OpenEdge — Quick Reference
> Personal reference for interview — Alexandre Breda Neves

---

## 1. FOR EACH — Basic patterns

```abl
/* Basic read — always use NO-LOCK for read-only */
FOR EACH Customer NO-LOCK:
    DISPLAY Customer.cust-name.
END.

/* With WHERE filter — filter in the query, never in IF inside the loop */
FOR EACH Order NO-LOCK
    WHERE Order.status = "OPEN":
    DISPLAY Order.order-id Order.amount.
END.

/* With sorting */
FOR EACH Customer NO-LOCK
    BY Customer.cust-name:
    DISPLAY Customer.cust-name.
END.

/* Limiting records */
FOR FIRST Customer NO-LOCK
    WHERE Customer.cust-id = 1:
    DISPLAY Customer.cust-name.
END.
```

---

## 2. JOIN — Multiple tables in one query (avoids N+1)

```abl
/* CORRECT — single query joining two tables */
FOR EACH InvoiceHeader NO-LOCK,
    EACH InvoiceLine NO-LOCK
        WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id:
    DISPLAY InvoiceHeader.invoice-id InvoiceLine.amount.
END.

/* Three tables */
FOR EACH Customer NO-LOCK,
    EACH Order NO-LOCK
        WHERE Order.cust-id = Customer.cust-id,
    EACH OrderLine NO-LOCK
        WHERE OrderLine.order-id = Order.order-id:
    DISPLAY Customer.cust-name Order.order-id OrderLine.item-desc.
END.

/* LEFT OUTER JOIN — include header even if no lines exist
   NOTE: OUTER-JOIN syntax varies by OpenEdge version
   Modern versions (10.2+): */
FOR EACH InvoiceHeader NO-LOCK,
    EACH InvoiceLine NO-LOCK
        WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id
        OUTER-JOIN:
    DISPLAY InvoiceHeader.invoice-id InvoiceLine.amount.
END.
```

---

## 3. N+1 Problem — The most important pattern

```abl
/* WRONG — N+1 queries (1 per header = thousands of DB reads)
   If there are 1000 invoices, this executes 1001 queries */
FOR EACH InvoiceHeader NO-LOCK:
    total = 0.
    FOR EACH InvoiceLine NO-LOCK
        WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id:
        total = total + InvoiceLine.amount.
    END.
END.

/* CORRECT option 1 — single JOIN query (best for simple cases) */
FOR EACH InvoiceHeader NO-LOCK,
    EACH InvoiceLine NO-LOCK
        WHERE InvoiceLine.invoice-id = InvoiceHeader.invoice-id:
    /* process both tables in one pass */
END.

/* CORRECT option 2 — bulk-read into temp-table first
   (best when processing is complex or data is reused)
   See section 7 below */
```

---

## 4. FIND — Single record lookup

```abl
/* Find by primary key */
FIND Customer WHERE Customer.cust-id = 1 NO-LOCK NO-ERROR.
IF AVAILABLE Customer THEN
    DISPLAY Customer.cust-name.

/* FIND FIRST */
FIND FIRST Order WHERE Order.status = "OPEN" NO-LOCK NO-ERROR.
IF AVAILABLE Order THEN
    DISPLAY Order.order-id.

/* Lock types:
   NO-LOCK       = read only, no blocking (always use for reads)
   SHARE-LOCK    = read, blocks updates from others (default if omitted!)
   EXCLUSIVE-LOCK = read/write, blocks everyone (use only for updates) */
```

---

## 5. Locks — Critical for multi-user environments

```abl
/* Read — always NO-LOCK */
FIND Customer WHERE Customer.cust-id = 1 NO-LOCK NO-ERROR.

/* WARNING: omitting lock type defaults to SHARE-LOCK
   SHARE-LOCK allows others to read but blocks updates
   Always be explicit — never omit the lock type */

/* Update — EXCLUSIVE-LOCK required */
FIND Customer WHERE Customer.cust-id = 1 EXCLUSIVE-LOCK NO-ERROR.
IF AVAILABLE Customer THEN DO:
    Customer.cust-name = "New Name".
END.

/* Upgrade lock during processing */
FIND CURRENT Customer EXCLUSIVE-LOCK NO-ERROR.
```

---

## 6. Transactions and error handling

```abl
/* Basic transaction block */
DO TRANSACTION:
    FIND Customer WHERE Customer.cust-id = 1 EXCLUSIVE-LOCK NO-ERROR.
    IF AVAILABLE Customer THEN
        Customer.balance = Customer.balance - 100.
END.

/* Transaction with UNDO on error — always prefer this form */
DO TRANSACTION ON ERROR UNDO, LEAVE:
    CREATE Invoice.
    ASSIGN
        Invoice.invoice-id   = NEXT-VALUE(InvoiceSeq)
        Invoice.cust-id      = 1
        Invoice.total-amount = 500.00.
    /* If anything fails, ALL changes in this block are rolled back */
END.

/* Without explicit transaction:
   Each UPDATE opens its own implicit transaction — no rollback across tables
   This can leave data partially updated if an error occurs midway */
```

---

## 7. Temp-tables and Bulk-reading

```abl
/* Bulk-reading = loading all needed data in ONE database pass
   into a temp-table, then processing from memory.
   Avoids repeated DB reads inside loops. */

/* Step 1: define temp-table */
DEFINE TEMP-TABLE ttInvoiceLine
    FIELD invoice-id   AS INTEGER
    FIELD line-id      AS INTEGER
    FIELD quantity     AS DECIMAL
    FIELD unit-price   AS DECIMAL
    FIELD discount-pct AS DECIMAL
    FIELD tax-pct      AS DECIMAL
    INDEX idx-invoice  IS PRIMARY invoice-id line-id.

/* Step 2: bulk-load — ONE database read for all lines */
FOR EACH InvoiceLine NO-LOCK:
    CREATE ttInvoiceLine.
    ASSIGN
        ttInvoiceLine.invoice-id   = InvoiceLine.invoice-id
        ttInvoiceLine.line-id      = InvoiceLine.line-id
        ttInvoiceLine.quantity     = InvoiceLine.quantity
        ttInvoiceLine.unit-price   = InvoiceLine.unit-price
        ttInvoiceLine.discount-pct = InvoiceLine.discount-pct
        ttInvoiceLine.tax-pct      = InvoiceLine.tax-pct.
END.

/* Step 3: process from temp-table — no more DB reads, all in memory */
FOR EACH InvoiceHeader NO-LOCK:
    FOR EACH ttInvoiceLine
        WHERE ttInvoiceLine.invoice-id = InvoiceHeader.invoice-id:
        /* fast — memory only */
    END.
END.

/* When to use bulk-read vs JOIN:
   JOIN    = simpler, good for straightforward processing
   Bulk-read = better when same data is accessed multiple times,
               or when processing logic is complex and multi-pass */
```

---

## 8. BREAK BY — Grouping and subtotals

```abl
/* BREAK BY groups records — use FIRST-OF and LAST-OF for subtotals */
DEFINE VARIABLE total AS DECIMAL NO-UNDO.

FOR EACH InvoiceLine NO-LOCK
    BREAK BY InvoiceLine.invoice-id:

    IF FIRST-OF(InvoiceLine.invoice-id) THEN
        total = 0.                            /* reset at start of each group */

    total = total + InvoiceLine.amount.

    IF LAST-OF(InvoiceLine.invoice-id) THEN
        DISPLAY InvoiceLine.invoice-id total. /* display at end of each group */

END.

/* CLASSIC BUG — NEXT inside BREAK BY:
   NEXT forces the loop to the next iteration immediately.
   Any statement AFTER NEXT is never reached. */
FOR EACH InvoiceLine NO-LOCK
    BREAK BY InvoiceLine.invoice-id:
    IF LAST-OF(InvoiceLine.invoice-id) THEN
        DISPLAY total.
    NEXT.                          /* BUG: skips everything below, every time */
    DISPLAY InvoiceLine.amount.    /* NEVER executed */
END.
```

---

## 9. Invoice calculation — Business rules

```abl
/* The correct calculation order depends on business rules.
   Always confirm with the interviewer if not specified.

   Most common international pattern:
     gross    = quantity x unit-price
     discount = gross x (discount-pct / 100)
     net      = gross - discount
     tax      = net x (tax-pct / 100)     <- tax on NET, not gross
     final    = net + tax

   COMMON BUG: applying tax to gross instead of net
     WRONG: tax = gross x (tax-pct / 100)
     RIGHT: tax = net   x (tax-pct / 100)

   NOTE: In Brazil, tax rules are different and more complex.
   In an interview, if unsure, ask:
   "Should tax be applied to the net amount after discount,
    or to the gross amount before discount?" */

DEFINE VARIABLE vGross    AS DECIMAL NO-UNDO.
DEFINE VARIABLE vDiscount AS DECIMAL NO-UNDO.
DEFINE VARIABLE vNet      AS DECIMAL NO-UNDO.
DEFINE VARIABLE vTax      AS DECIMAL NO-UNDO.
DEFINE VARIABLE vFinal    AS DECIMAL NO-UNDO.

ASSIGN
    vGross    = InvoiceLine.quantity * InvoiceLine.unit-price
    vDiscount = vGross * (InvoiceLine.discount-pct / 100)
    vNet      = vGross - vDiscount
    vTax      = vNet   * (InvoiceLine.tax-pct / 100)
    vFinal    = vNet   + vTax.
```

---

## 10. ASSIGN — Multiple field assignment

```abl
/* Use ASSIGN for multiple fields — cleaner and more efficient */
ASSIGN
    Invoice.cust-id      = 1001
    Invoice.invoice-date = TODAY
    Invoice.total-amount = 0.00
    Invoice.status       = "OPEN".

/* Single field — OK without ASSIGN */
Invoice.status = "CLOSED".
```

---

## 11. Variables and data types

```abl
/* Common data types */
DEFINE VARIABLE vTotal      AS DECIMAL   NO-UNDO INITIAL 0.
DEFINE VARIABLE vCounter    AS INTEGER   NO-UNDO INITIAL 0.
DEFINE VARIABLE vName       AS CHARACTER NO-UNDO.
DEFINE VARIABLE vFlag       AS LOGICAL   NO-UNDO INITIAL FALSE.
DEFINE VARIABLE vDate       AS DATE      NO-UNDO INITIAL TODAY.

/* NO-UNDO = variable is NOT rolled back if a transaction is undone
   Always use NO-UNDO for control/work variables */
```

---

## 12. Error handling — NO-ERROR and ERROR-STATUS

```abl
/* Always use NO-ERROR with FIND to avoid runtime crashes */
FIND Customer WHERE Customer.cust-id = 999 NO-LOCK NO-ERROR.
IF AVAILABLE Customer THEN
    DISPLAY Customer.cust-name.
ELSE
    MESSAGE "Customer not found.".

/* Check for errors after operations */
IF ERROR-STATUS:ERROR THEN
    MESSAGE ERROR-STATUS:GET-MESSAGE(1).
```

---

## 13. Indexes — Performance key points

```abl
/* Progress selects indexes automatically based on WHERE fields.
   For best performance: WHERE fields should match index definition order.

   To force a specific index: */
FOR EACH Order NO-LOCK
    USE-INDEX idx-status
    WHERE Order.status = "OPEN":
    DISPLAY Order.order-id.
END.

/* To verify which index is used — compile with XREF:
   COMPILE myprogram.p XREF myprogram.xrf.

   In the .xrf file, look for lines like:
   SEARCH Order idx-status              <- good, index used selectively
   SEARCH Order idx-status WHOLE-INDEX  <- bad, full index scan */
```

---

## 14. ProUnit — Unit test style

```abl
/* ProUnit test — pseudo-style when framework is unavailable */

DEFINE VARIABLE vExpected AS DECIMAL NO-UNDO.
DEFINE VARIABLE vActual   AS DECIMAL NO-UNDO.

/* Setup — define expected result
   Input: gross=100, discount=10%, tax=5%
   Expected: (100 - 10) * 1.05 = 94.50 */
vExpected = 94.50.

/* Run the procedure being tested */
RUN calculateInvoiceTotal(
    INPUT  100.00,   /* gross amount  */
    INPUT  10.00,    /* discount pct  */
    INPUT  5.00,     /* tax pct       */
    OUTPUT vActual).

/* Assert */
IF vActual = vExpected THEN
    MESSAGE "PASS: calculateInvoiceTotal correct.".
ELSE
    MESSAGE "FAIL: Expected " + STRING(vExpected)
          + " but got "       + STRING(vActual).

/* Edge cases to always consider:
   - Zero discount (discount-pct = 0)
   - Zero tax (tax-pct = 0)
   - Negative amounts (should be rejected or handled)
   - Zero quantity
   - Very large amounts */
```

---

## 15. Internal procedures

```abl
PROCEDURE calculateInvoiceTotal:
    DEFINE INPUT  PARAMETER pGross    AS DECIMAL NO-UNDO.
    DEFINE INPUT  PARAMETER pDiscPct  AS DECIMAL NO-UNDO.
    DEFINE INPUT  PARAMETER pTaxPct   AS DECIMAL NO-UNDO.
    DEFINE OUTPUT PARAMETER pFinal    AS DECIMAL NO-UNDO.

    DEFINE VARIABLE vDiscount AS DECIMAL NO-UNDO.
    DEFINE VARIABLE vNet      AS DECIMAL NO-UNDO.
    DEFINE VARIABLE vTax      AS DECIMAL NO-UNDO.

    /* Validate */
    IF pGross < 0 THEN DO:
        pFinal = 0.
        RETURN.
    END.

    ASSIGN
        vDiscount = pGross * (pDiscPct / 100)
        vNet      = pGross - vDiscount
        vTax      = vNet   * (pTaxPct  / 100)
        pFinal    = vNet   + vTax.

END PROCEDURE.

/* Call */
DEFINE VARIABLE vResult AS DECIMAL NO-UNDO.
RUN calculateInvoiceTotal(100.00, 10.00, 5.00, OUTPUT vResult).
/* vResult = 94.50 */
```

---

## 16. Useful functions

```abl
STRING(123)               /* "123"        */
INTEGER("123")            /* 123          */
DECIMAL("12.50")          /* 12.50        */
ROUND(12.556, 2)          /* 12.56        */
TRUNCATE(12.556, 2)       /* 12.55        */
ABS(-10)                  /* 10           */
LENGTH("hello")           /* 5            */
TRIM("  hello  ")         /* "hello"      */
TODAY                     /* current date */
```

---

## 17. Key reminders for the interview

```
Performance:
  ✅ Always NO-LOCK for reads
  ✅ Filter in WHERE, never with IF inside the loop
  ✅ JOIN (EACH...EACH) instead of nested FOR EACH — avoids N+1
  ✅ Bulk-read into temp-table for complex or multi-pass processing
  ✅ Match WHERE fields to index field order

Correctness:
  ✅ Ask about tax rules if not specified — don't assume
  ✅ Always NO-ERROR with FIND
  ✅ Always check AVAILABLE after FIND
  ✅ Use ON ERROR UNDO, LEAVE in transactions
  ✅ Omitting lock type defaults to SHARE-LOCK — always be explicit

Code quality:
  ✅ ASSIGN for multiple fields
  ✅ Extract logic into internal procedures
  ✅ Add comments explaining business rules
  ✅ Handle edge cases (zero, null, negative)

If you forget exact syntax:
  ✅ Say: "I might have a minor syntax detail off since I don't
     have the compiler, but the logic is..."
  ✅ Reasoning matters more than perfect syntax
```
