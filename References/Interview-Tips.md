# Interview Tips & Key Phrases
> Personal reference for interview — Alexandre Breda Neves

---

## When you don't understand the question

"Just to make sure I understand correctly — are you asking about X or Y?"
"Could you repeat that? I want to make sure I got it right."
"Let me think about that for a moment."

---

## When you don't remember exact syntax

"I might have a minor syntax detail off since I don't have the
compiler available, but the logic is..."

"The exact method name escapes me right now, but the approach would be..."

---

## When explaining your reasoning (think aloud)

"My first concern here is correctness, then I'll look at performance."
"I can see two issues with this code — let me start with the most critical one."
"The reason I'm doing it this way is..."
"This avoids the N+1 problem because..."
"I'm adding a comment here to explain the business rule."
"Before I change anything, let me make sure I understand what this code does."

---

## When you identify the N+1 problem

"This nested FOR EACH causes an N+1 query pattern — for each header
record, it executes a separate database read for the lines.
With thousands of invoices, that's thousands of individual DB queries.
The fix is to join both tables in a single FOR EACH using the EACH
keyword, so the database handles it in one pass."

---

## When you identify a calculation bug

"I need to clarify the business rule here before fixing this —
should the tax be applied to the gross amount or to the net amount
after the discount? I want to make sure the fix matches the
intended behavior."

---

## When asked about unit testing

"My testing experience has been primarily manual and integration testing.
I'm currently studying automated testing with Mockito and Spring Boot.
For this exercise, I'll write a pseudo-ProUnit style test covering
the main scenario and the key edge cases."

---

## When asked about AWS gap

"I haven't worked directly with AWS, but I have hands-on experience
with GCP, Azure DevOps, OpenShift and Spinnaker — so the cloud
mindset is familiar. I'm confident I can pick up AWS specifics quickly."

---

## Calculation order — confirm business rule first, then apply

  gross    = quantity × unit_price
  discount = gross × (discount_pct / 100)
  net      = gross - discount
  tax      = net × (tax_pct / 100)    ← usually on NET, but confirm
  final    = net + tax

  Example: gross=100, discount=10%, tax=5%
    discount = 100 × 0.10 = 10
    net      = 100 - 10   = 90
    tax      = 90  × 0.05 = 4.50
    final    = 90  + 4.50 = 94.50

---

## Key technical terms to use naturally

  N+1 query pattern       bulk-reading / bulk-load
  temp-table              index selectivity
  full table scan         WHOLE-INDEX
  NO-LOCK / SHARE-LOCK    EXCLUSIVE-LOCK
  idempotent              circuit breaker
  dead letter queue       exponential backoff
  edge cases              refactor / maintainability
  think aloud             business rule

---

## Approach for the live challenge

  1. Read the code completely before touching anything
  2. Say out loud what you see: "I can see two issues here..."
  3. Fix correctness first, then performance
  4. Explain every change as you make it
  5. After fixing, add comments and extract logic if possible
  6. Suggest a simple unit test for the main scenario
  7. Mention edge cases even if you don't implement all of them
