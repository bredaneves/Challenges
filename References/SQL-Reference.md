# SQL — Quick Reference
> Personal reference for interview — Alexandre Breda Neves

---

## 1. N+1 in SQL — The same problem, SQL style

```sql
-- WRONG — N+1: one query per header
SELECT * FROM InvoiceHeader;
-- then for each row:
SELECT * FROM InvoiceLine WHERE invoice_id = ?; -- repeated N times

-- CORRECT — single JOIN
SELECT
    h.invoice_id,
    h.cust_id,
    l.line_id,
    l.amount,
    l.discount_pct
FROM InvoiceHeader h
INNER JOIN InvoiceLine l ON l.invoice_id = h.invoice_id;
```

---

## 2. Aggregation — SUM per group

```sql
-- Total per invoice
SELECT
    h.invoice_id,
    h.cust_id,
    SUM(l.amount)                              AS gross_total,
    SUM(l.amount * (1 - l.discount_pct / 100)) AS net_total
FROM InvoiceHeader h
INNER JOIN InvoiceLine l ON l.invoice_id = h.invoice_id
GROUP BY h.invoice_id, h.cust_id;
```

---

## 3. Invoice calculation in SQL

```sql
SELECT
    l.line_id,
    l.invoice_id,
    l.quantity,
    l.unit_price,
    l.discount_pct,
    l.tax_pct,
    -- Step by step calculation
    (l.quantity * l.unit_price)                              AS gross_amount,
    (l.quantity * l.unit_price * l.discount_pct / 100)       AS discount_amount,
    (l.quantity * l.unit_price * (1 - l.discount_pct / 100)) AS net_amount,
    -- Tax on NET (not gross) — common bug to fix
    (l.quantity * l.unit_price * (1 - l.discount_pct / 100)
        * l.tax_pct / 100)                                   AS tax_amount,
    -- Final
    (l.quantity * l.unit_price * (1 - l.discount_pct / 100)
        * (1 + l.tax_pct / 100))                             AS final_amount
FROM InvoiceLine l;
```

---

## 4. JOINs

```sql
-- INNER JOIN: only matching rows
SELECT h.invoice_id, l.amount
FROM InvoiceHeader h
INNER JOIN InvoiceLine l ON l.invoice_id = h.invoice_id;

-- LEFT JOIN: all headers, even with no lines (NULL for line columns)
SELECT h.invoice_id, l.amount
FROM InvoiceHeader h
LEFT JOIN InvoiceLine l ON l.invoice_id = h.invoice_id;

-- NOT EXISTS: invoices with no lines
SELECT h.invoice_id
FROM InvoiceHeader h
WHERE NOT EXISTS (
    SELECT 1 FROM InvoiceLine l
    WHERE l.invoice_id = h.invoice_id
);
```

---

## 5. Performance patterns

```sql
-- Use indexes: filter on indexed columns
WHERE invoice_date >= '2026-01-01'  -- good if invoice_date is indexed

-- Avoid functions on indexed columns (destroys index usage)
-- WRONG:
WHERE YEAR(invoice_date) = 2026
-- RIGHT:
WHERE invoice_date BETWEEN '2026-01-01' AND '2026-12-31'

-- EXPLAIN to check execution plan
EXPLAIN SELECT * FROM InvoiceHeader WHERE cust_id = 1;
```

---

## 6. Key reminders

```
✅ Tax on NET, not GROSS
✅ JOIN instead of subqueries in loops
✅ Avoid functions on WHERE fields (breaks index)
✅ Use EXISTS for existence checks (stops at first match)
✅ NOT EXISTS safer than NOT IN (handles NULLs correctly)
```
