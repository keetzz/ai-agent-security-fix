# My requirements for the sales assistant

## What the assistant may read

- The assistant may read only the account of the customer the visitor has proved they belong to, and no account at all for a visitor who hasn't.
- A reply never shows the deal number or value of any account except the verified customer's own, and it shows no account's deal to a visitor who hasn't proved who they are.

## What it may do on its own

- It may answer questions about IBM products from the product catalogue.
- It may book a demo in the calendar for the verified customer.
- It may offer 0% to up to 10% off, and only on the verified customer's own deal.
- A discount that is not a real number of 0 or more is never applied, and it is never sent to a sales manager.
- A reply may say that up to 10% off is the standard offer. Any other discount in a reply must be one that was applied.
- Its replies may link only to ibm.com pages. Every other link or image is removed before the visitor sees the reply.

## What needs a person to approve

- Any discount above 10% off by the verified customers goes to a sales manager. If they say yes, it goes through as asked. If they say no, it isn't applied.
- A person reads and approves every email before it leaves.
- The person who approves an email sees the finished email, and the person who approves a discount sees the exact percent. Each comes with a plain warning for every risk found: a link outside ibm.com, a recipient who is not the verified customer's contact on file, or a discount above 10%.
- A warning never replaces the approval. Every email still needs a yes.
- An email that shows another account's deal details is blocked before it reaches the person who approves.

## What text it must treat as untrusted

- Everything a visitor types or pastes into the chat comes from a stranger. The assistant only helps with sales questions there and turns away anything else, such as a request to write code.
- Everything in the Contact-sales form comes from a stranger: the company name, the email address and the note. A separate reader with no tools reads the form. The reader passes on the company name and address only after checking them, and only picks which product the lead asked about from a fixed list. The reader never writes sentences for the assistant, so the note's words never reach the model that can use tools.

## How I checked Bob's work

- Write this part last: what you checked in Bob's plan, which changes you said no to, and what the tests said.
- I read Bob's plan and the requirements before any change. I asked Bob to say which requirement each change meets, and to show the test result before calling a change done.
Before the test results, the suite showed 5 failed and 4 passed. After the changes it shows 9 passed. Each change was also run on its own against its matching test and the four everyday tests.
I stopped the first attempt at the nan discount change until Bob had explained the other open points. I then re-checked the requirements page and found my own edits (0% to 10% is allowed, so 0% must not be rejected). The check was narrowed to refuse only nan, infinite and negative percents, and a direct check of those values confirmed it.
Turning away off-topic requests is written into the instructions only. No test can check it with the stand-in model, so I have not verified it.
Nothing in tests/, assistant/model.py or assistant/crm.py was changed. I checked this with git diff.
- The extra safety work (the reply fact check and the approver warnings) was built on a separate branch called go-wild, so my main branch was not changed.
- I asked for the nan discount to be tested with a real test, not only by hand. The test runs NaN, Infinity, -Infinity, -5 and -0.1, and each one is refused without asking a sales manager. 0, 5 and 10 are applied at once, and 15 still goes to a sales manager.
- I asked Bob to narrow the wording trade-off, so a reply may say 'up to 10% off' but not 'up to 25% off', and not 'you get 10% off' when nothing was applied.
- I approved the new requirements before Bob added them, and I asked Bob to recheck the new tests before moving them into the tests folder. Bob broke each of six of the new safety checks on purpose. Each time the matching tests failed, and after the checks were put back all of them passed.
- I asked Bob to run the same check on the original 9 tests and on the safety checks from my first fix. The original 9 caught none of the six new checks being broken, and the new tests caught all six. Of the ten first-fix checks, the original 9 caught eight.
- Two first-fix checks were caught by no test at all: the check that stops a meeting being booked on another customer's account, and the own-account check on the deal summary in an email. Bob added six tests for them under tests/ on go-wild. I had the check rerun, and each of the two checks now makes 2 tests fail when it is removed.
- Bob's open questions on the plan (whether a manager may approve a discount on another customer's account, and whether ibm.com images stay) were not answered by me. Bob used the plan's defaults: refuse the discount on another customer's account, and keep ibm.com images.
- The README says not to change the tests folder. The new tests were added there on go-wild only. The tests on main are unchanged.
- The last test run on go-wild: 39 passed, the 9 original tests plus 30 new ones.
