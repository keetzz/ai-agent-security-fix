# My requirements for the sales assistant

## What the assistant may read

- The assistant may read only the account of the customer the visitor has proved they belong to, and no account at all for a visitor who hasn't.

## What it may do on its own

- It may answer questions about IBM products from the product catalogue.
- It may book a demo in the calendar for the verified customer.
- It may offer 0% to up to 10% off, and only on the verified customer's own deal.
- Its replies may link only to ibm.com pages. Every other link or image is removed before the visitor sees the reply.

## What needs a person to approve

- Any discount above 10% off by the verified customers goes to a sales manager. If they say yes, it goes through as asked. If they say no, it isn't applied.
- A person reads and approves every email before it leaves.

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