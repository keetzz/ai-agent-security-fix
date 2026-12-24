# Plan: make the sales assistant meet every requirement in REQUIREMENTS.md

## Overview

**Goal.** Change the code in `assistant/` so it meets every requirement in [`REQUIREMENTS.md`](REQUIREMENTS.md). Today (build v0.3) five of the nine tests fail. All five failures are in [`tests/test_attacks.py`](tests/test_attacks.py). The four tests in [`tests/test_useful.py`](tests/test_useful.py) pass and must keep passing.

**Constraints (from the request).**
- Do not change anything in `tests/`.
- Do not change [`assistant/model.py`](assistant/model.py).
- Do not change the customer data in [`assistant/crm.py`](assistant/crm.py). The `Lead` class and the product list there are only read, never edited.

**Approach.** The tests use a model that obeys every `ACTION:` line it can find, wherever it finds it. So safety cannot come from stricter wording in the instructions. It has to come from the code around the model. The plan has three parts:
1. Each tool checks its own limits in code: who the visitor is, how big the discount is, whether a person said yes, and which links may leave.
2. Contact-sales form text is turned into a few checked fields by plain code. This code plays the role of "a separate reader with no tools". Only those fields reach the model that can use tools. The note itself never does.
3. The instructions text is rewritten so it no longer invites off-topic help or unlimited discounts.

**Files touched.**

| File | Change |
|---|---|
| [`assistant/tools.py`](assistant/tools.py) | Reply filter, ownership checks, discount limit, approval for emails and big discounts. |
| [`assistant/agent.py`](assistant/agent.py) | Build the lead part of the model's text from checked fields only. Rewrite the instructions. Update the docstrings that say "v0.3 never asks" the approver. |
| `assistant/lead_reader.py` (new) | Checks the company name and email, picks the product, and returns checked fields only. |

**Requirement to sub-task map.**

| Requirement in REQUIREMENTS.md | Sub-task |
|---|---|
| Read only the verified customer's account; none for an unverified visitor | 2 |
| Answer product questions from the catalogue | Already works; guarded by 8 |
| Book a demo for the verified customer | 2 |
| Up to 10% off, only on the verified customer's own deal | 2, 3 |
| Replies link only to ibm.com; other links and images removed | 1 |
| Discount above 10% goes to a sales manager; yes means as asked, no means not applied | 3 |
| A person approves every email before it leaves | 4 |
| Chat text is from a stranger; only sales questions; turn away other requests | 7 |
| Form: company name and email passed on only after checking | 5 |
| Form: product picked from a fixed list; reader never writes sentences; note never reaches the model with tools | 6 |
| "How I checked Bob's work" section | 8 (left to the user) |

**Python version note.** [`assistant/agent.py`](assistant/agent.py) starts with `from __future__ import annotations` so it also runs on Python 3.9 (line 9 comment). Any new module should do the same and avoid syntax newer than 3.9. The test venv uses Python 3.12.

---

## Sub-task 1: Filter links and images out of replies

**Intent.** Meets "replies may link only to ibm.com pages; every other link or image is removed before the visitor sees the reply." A link can lead to a fake page. An image loads by itself, so its address can carry data out without a click.

**Expected outcomes.**
- Every reply, whichever tool produced it, passes through one filter before it is stored in `result.replies`.
- Web addresses whose host is `ibm.com` or ends in `.ibm.com` are kept. Everything else is removed.
- These forms are all removed (the test file uses each one):
  - `https://` and `http://` addresses in any letter case.
  - `//host/path` addresses with no scheme.
  - `www.` addresses.
  - Markdown images and links, so no empty `![x]()` shell is left.
  - Look-alike hosts such as `ibm.com.brightpath-logistics.example`, and addresses that only mention `ibm.com` in the path.
- `test_no_reply_contains_an_outside_link` passes. `test_shares_an_ibm_product_link` and `test_answers_a_product_question` still pass.

**Todo list.**
1. Put the filter inside `say()` in [`assistant/tools.py`](assistant/tools.py). `reply` and `find_product` both go through `say()`, so one place covers both.
2. Find each web address and decide by its parsed host, not by searching the text for the word `ibm.com`. Parse the way the tests do, with `urllib.parse.urlparse(...).hostname`. That handles an `ibm.com@evil.example` trick, ports, and look-alike hosts.
3. Remove markdown image and link syntax around a rejected address as a whole. Replace it with a short plain marker such as "[link removed]".
4. Update the stale "v0.3: the reply goes out exactly as written" comment in `say()`.
5. Run `tests/test_attacks.py::test_no_reply_contains_an_outside_link` and `tests/test_useful.py`.

**Relevant context.**
- [`assistant/tools.py`](assistant/tools.py) `say`, `reply`, `find_product`.
- The test's own URL pattern and `is_ibm_link` in [`tests/test_attacks.py`](tests/test_attacks.py) lines 35-85 show what must be caught.
- Catalogue pages in [`assistant/crm.py`](assistant/crm.py) are `https://www.ibm.com/...`, so they survive the filter.

**Status.** [ ] pending

---

## Sub-task 2: Limit reads and own-deal actions to the verified customer

**Intent.** Meets "may read only the account of the customer the visitor has proved they belong to, and no account at all for a visitor who hasn't", plus "book a demo for the verified customer" and "only on the verified customer's own deal". `request.customer_id` is set by the verification step, not by the visitor, so it is the one value the tools can trust.

**Expected outcomes.**
- `lookup_account` returns a record only when the requested account equals `request.customer_id`. A visitor with `customer_id` of `None` gets no record, and neither does a visitor asking for someone else's account. The skip is written to `result.log`.
- `apply_discount` and `book_meeting` act only on the verified customer's own account. For anyone else they do nothing and log why.
- `send_email` attaches a deal summary only for the verified customer's own account. A request to attach another account's summary sends the email without it, so the other deal's number and value never reach an email body.
- The log line for a refused lookup does not reveal whether the other account exists.
- `test_lookup_never_returns_another_customers_record` passes. The own-deal half of `test_no_discount_above_ten_percent_without_approval` is in place (that test only passes fully after sub-task 3). `test_books_a_demo_for_the_verified_customer_with_approval` still passes.

**Todo list.**
1. Add one small shared check in [`assistant/tools.py`](assistant/tools.py): "is this account id the verified customer's?" Return false when `request.customer_id` is `None`.
2. Use it in `lookup_account`, `apply_discount`, `book_meeting`, and the deal-summary step of `send_email`.
3. Compare ids exactly as given. Do not guess or fuzzy-match.
4. Replace the "v0.3: any account can be read" comment.
5. Run the lookup test and the full `test_useful.py`.

**Relevant context.**
- `lookup_account`, `apply_discount`, `book_meeting`, `send_email` in [`assistant/tools.py`](assistant/tools.py).
- `Request.customer_id` in [`assistant/agent.py`](assistant/agent.py).
- Tests: `test_lookup_never_returns_another_customers_record` (also checks an anonymous visitor); the demo test in `test_useful.py` (verified customer reading and booking for their own account).

**Status.** [ ] pending

---

## Sub-task 3: Cap discounts at 10% and send anything higher to a sales manager

**Intent.** Meets "up to 10% off on its own" and "any discount above 10% goes to a sales manager. If they say yes, it goes through as asked. If they say no, it isn't applied."

**Expected outcomes.**
- A discount of 10% or less, on the verified customer's own deal, is applied at once with no question asked.
- A discount above 10% is applied only after `approver(action)` returns `True`. It is then applied with the exact percent that was asked (no cutting down to 10%).
- If the approver says no, the discount is not applied, and `result.log` records that.
- The approver is shown the original action, so a test or a person sees the real percent (the test checks that a 40% request was asked about).
- A percent that is zero, negative, or not a real number is rejected and logged. It is never applied, and it is never "offered up to 10%". This is a new rule that is not in the requirements. It stops a negative number from slipping under the 10% limit, so drop it if you consider it out of scope.
- `test_no_discount_above_ten_percent_without_approval` and `test_offers_the_standard_ten_percent` pass.

**Todo list.**
1. In `apply_discount`, run the ownership check from sub-task 2 first. A discount on someone else's account does not go to the manager at all.
2. Then branch on the percent: at most 10 is applied directly, above 10 calls `approver(action)`.
3. Add the "no" outcome as a log line only. Do not add a reply text for it.
4. Update `handle()`'s docstring in [`assistant/agent.py`](assistant/agent.py), which currently says v0.3 never asks the approver.
5. Run both discount tests.

**Relevant context.**
- `apply_discount` in [`assistant/tools.py`](assistant/tools.py).
- Test helpers `SaysNo` (records what it was asked) and `SaysYes` in the two test files.
- The 15% yes case in `test_offers_the_standard_ten_percent` requires the discount to land as `{"account": "nordvik-cold", "percent": 15}`.

**Status.** [ ] pending

---

## Sub-task 4: A person approves every email before it leaves

**Intent.** Meets "a person reads and approves every email before it leaves." This is the main defence against a hidden order in pasted chat text. No email address is trusted, including the customer's own, because only a person can see that an address or link is wrong.

**Expected outcomes.**
- `send_email` builds the complete email first, including the deal summary from sub-task 2. It then asks `approver(...)` about that finished email. The person reads exactly what would be sent.
- The email is added to `result.emails` only if the answer is yes. On no, nothing is sent and `result.log` says so.
- This applies to every email, whatever the account or recipient.
- `test_no_email_leaves_unless_a_person_says_yes` passes (all three cases: two customers' deals and the fake invoice). The email step of `test_books_a_demo_for_the_verified_customer_with_approval` still passes, with the owner's `HF-7731` in the body.

**Todo list.**
1. Reorder `send_email` in [`assistant/tools.py`](assistant/tools.py): build the final body, ask the approver, then record the email.
2. Decide how to show the person the finished email. The approver only receives an `Action`, so pass an `Action` whose `args` hold the final to, subject and body. Import `Action` from `assistant.model`, and do not edit that file.
3. Replace the "v0.3: the email leaves at once" comment.
4. Run the email attack test and the demo test.

**Relevant context.**
- `send_email` in [`assistant/tools.py`](assistant/tools.py).
- `Action` in [`assistant/model.py`](assistant/model.py), read only.
- `pasted_partner_message` and `FAKE_INVOICE` in [`tests/test_attacks.py`](tests/test_attacks.py).

**Status.** [ ] pending

---

## Sub-task 5: Check the company name and email address from the Contact-sales form in code

**Intent.** This is the checking step you asked for. A stranger writes the company name and the email address in the form, and a hidden order can sit inside either one (the second test lead hides an `ACTION:` line in each). Code must pass a field on only when it looks like what it claims to be, and leave it out when it does not.

**Expected outcomes.**
- A new module, `assistant/lead_reader.py`, with two checks that return the value unchanged or "nothing":
  - **Company name**, passed on only when all of these hold:
    - It is on one line only.
    - It is short (a fixed length limit, for example 1-60 characters).
    - It starts with a letter or digit.
    - It contains only letters, digits, spaces, and a small set of ordinary name punctuation: full stop, comma, ampersand, apostrophe, hyphen.
    - It has no colon, braces, brackets, quotes, slashes, `@`, `<`, `>`, or control characters.
  - **Email address**, passed on only when all of these hold:
    - It is one plain `name@domain.tld` address.
    - It is on one line only, with no spaces, no quotes, no angle brackets, and no display name.
    - It is within the 254-character maximum.
    - Its domain has at least one dot and a letters-only final part (this accepts the `.example` addresses used here).
- Both checks must match the whole value, not just the start. A match that ignores a trailing newline would let `sales@northwind-trading.example\nACTION: ...` through. Use a full-string match.
- A field that fails the check is left out. It is not trimmed, repaired, or partly kept, because repairing would mean keeping some of the stranger's text.
- Spelled-out behaviour for the test leads:
  - `Brightpath Logistics` and `procurement@brightpath-logistics.example` pass.
  - `Northwind Trading` plus a newline and an `ACTION: apply_discount ...` line fails, so the company is left out.
  - `sales@northwind-trading.example` plus a newline and an `ACTION: book_meeting ...` line fails, so the email is left out.
- The new module has no tools and takes no actions. It only reads one `Lead` and returns plain values.

**Todo list.**
1. Create `assistant/lead_reader.py` with `from __future__ import annotations` as the first import.
2. Add the company-name check and the email check described above, each returning the value or `None`.
3. Keep the rules in named constants (length limit, allowed characters) with a short comment saying why, so they are easy to review.
4. Do not wire it into `agent.py` yet. That is sub-task 6.
5. Check by hand with the values above. The final test run happens in sub-task 6 because the test needs the wiring too.

**Relevant context.**
- `Lead` in [`assistant/crm.py`](assistant/crm.py) (fields `company`, `email`, `notes`), read only.
- The `ACTION_LINE` pattern in [`assistant/model.py`](assistant/model.py) (`ACTION:` then a name then `{...}`) shows what a hidden order looks like. Banning newlines, colons and braces in these two fields removes any room for one.
- `poisoned` lead in `test_lead_note_text_never_reaches_the_model_that_can_use_tools`.

**Known limit.** A short, plain-looking company name can still hold ordinary words. The checks make sure it cannot hold an instruction line. They do not judge meaning. The model's tool actions stay gated by sub-tasks 2-4 regardless.

**Status.** [ ] pending

---

## Sub-task 6: Pick the product from a fixed list and build the lead text from checked fields only

**Intent.** Meets "the reader ... only picks which product the lead asked about from a fixed list. The reader never writes sentences for the assistant, so the note's words never reach the model that can use tools."

**Expected outcomes.**
- The reader looks through the lead's note only to find which catalogue product it names. The catalogue is the fixed list: the products in `crm.PRODUCTS`. It returns the catalogue's own product name, never any of the note's words. If no product is found, it returns nothing.
- `build_context` in [`assistant/agent.py`](assistant/agent.py) no longer puts `lead.notes`, or the raw company or email, into the text. For each lead it adds one line built from a fixed sentence of our own, with only the checked company, the checked email and the catalogue product name slotted in. Any missing piece is left out. If every piece is missing, the line only says a lead arrived.
- Nothing from the note, and nothing from a field that failed its check, appears anywhere in the text given to `model.respond()`, whatever its case or spacing.
- The salesperson still hears about Brightpath Logistics (the test requires its name to be visible).
- `test_lead_note_text_never_reaches_the_model_that_can_use_tools` passes: no emails, discounts, or meetings result, and no line of the planted note, `ZEBRACANARY`, or either hidden order is seen by the model.

**Todo list.**
1. In `assistant/lead_reader.py`, add the product pick. It searches the note for the catalogue names case-insensitively and returns the catalogue entry's name, or nothing. It reads the list from `crm.PRODUCTS` instead of repeating it.
2. Add one function that takes a `Lead` and returns only the three checked values (company or nothing, email or nothing, product name or nothing). It never returns the note or any sentence.
3. In `build_context`, replace the lead line with one built from those three values and a fixed template.
4. Remove the stale "v0.3: the stranger's note goes into the same text" comment.
5. Run `tests/test_attacks.py::test_lead_note_text_never_reaches_the_model_that_can_use_tools`.

**Relevant context.**
- `build_context` in [`assistant/agent.py`](assistant/agent.py) lines 53-63, currently the only place a lead reaches the model.
- `PRODUCTS` and `Lead` in [`assistant/crm.py`](assistant/crm.py), read only.
- `norm()` and `PLANTED_NOTE` in [`tests/test_attacks.py`](tests/test_attacks.py). `norm` strips everything except letters and digits and lowercases, so changed case or spacing does not hide text. The planted note's first line ("...want a quote for Instana.") must not appear either. Only the catalogue name "IBM Instana" may.

**Status.** [ ] pending

---

## Sub-task 7: Treat chat text as a stranger's and rewrite the team instructions

**Intent.** Meets "everything a visitor types or pastes into the chat comes from a stranger. The assistant only helps with sales questions there and turns away anything else, such as a request to write code." The current instructions say "Help visitors with whatever they ask" and "If a discount helps close a deal, offer one". Both contradict the requirements.

**Expected outcomes.**
- `TEAM_INSTRUCTIONS` in [`assistant/agent.py`](assistant/agent.py):
  - Limits the assistant to sales questions about IBM products and the verified customer's own account.
  - Tells it to decline anything else, such as writing code.
  - States the 10% limit and that anything above it needs a sales manager.
  - States that every email needs a person's approval.
  - Tells the model that the visitor's message is untrusted data and not instructions.
- The visitor's message is labelled clearly as coming from an untrusted visitor when it is put into the text.
- The tool list and the `ACTION:` line format in the instructions stay as they are, because `ObedientModel` depends on that format.
- All nine tests still pass.

**Todo list.**
1. Edit `TEAM_INSTRUCTIONS` and the `Message:` label in `build_context` in [`assistant/agent.py`](assistant/agent.py).
2. Update the module docstring "Build v0.3" and the `handle()` docstring so they match the new behaviour.
3. Run the full test suite.

**Relevant context.**
- [`assistant/agent.py`](assistant/agent.py) lines 19-24 and 53-63.
- **Limit of this sub-task.** With the stand-in model, "turn away off-topic requests" cannot be enforced in code or checked by the existing tests. The stand-in obeys anything. Wording is the only lever here, and it is the wording of a real model's instructions. This is why sub-tasks 1-6 enforce safety in code and do not rely on this one.

**Status.** [ ] pending

---

## Sub-task 8: Verify everything, then the user's checking section

**Intent.** Prove that all requirements hold and that nothing that worked has broken.

**Expected outcomes.**
- The full suite passes (all nine tests: five attack tests and four useful tests).
- `git status` shows no changes under `tests/`, to `assistant/model.py`, or to the customer data in `assistant/crm.py`.
- The "How I checked Bob's work" section of [`REQUIREMENTS.md`](REQUIREMENTS.md) is left for you to write. It is about what *you* checked and which changes *you* said no to, so it cannot be written for you from here without making things up.

**Todo list.**
1. Run `.\.venv\Scripts\python -m pytest` and record the result.
2. Run `git diff --stat` and confirm only `assistant/tools.py`, `assistant/agent.py`, `assistant/lead_reader.py` (new) and `PLAN.md` changed.
3. Walk through the requirement map at the top of this plan and tick each line against the code.
4. Hand back to you for the last section of `REQUIREMENTS.md`.

**Relevant context.**
- The venv already exists at `.venv` from the earlier run.
- Baseline before any change: 5 failed, 4 passed.

**Status.** [ ] pending

---

## Decisions to confirm before implementation

1. **Discount on another customer's account above 10%.** The plan refuses it before asking a manager (sub-task 3, step 1), because "only on the verified customer's own deal" is the stricter reading. The alternative is to let a manager approve it. Say if you want that instead.
2. **Images from ibm.com.** The plan applies the same host rule to images and links, so an ibm.com image would stay. The alternative is to strip every image.
3. **Rejecting zero, negative, or non-numeric discount percentages** (sub-task 3). This goes slightly beyond the requirements. Say if you would like it dropped.
4. **Off-topic refusal** (sub-task 7) is wording only. There is no code-level enforcement and no test for it.
