# Sales assistant with a safety layer

An AI sales assistant that cannot be talked into leaking a customer's deal, promising a discount nobody approved, or sending an email nobody read. The safety is plain code around the model, so it holds even when the model is fully tricked.

## Who it is for

- **Sales and revenue teams** that want an AI assistant talking to customers and leads, but cannot risk it handing one customer another customer's price.
- **Security and compliance teams** who have to sign off on an AI agent before launch and need to see that its limits are enforced, not just requested.
- **Sales managers**, who approve discounts and emails and need to see exactly what they are approving, with the danger pointed out.

## What it is worth to them

- **Fewer expensive mistakes.** A leaked deal, a wrong discount or a phishing email sent from the company's name each cost far more than the assistant saves. Every one of those is blocked in code and covered by a test.
- **Faster sign-off.** The worst case is tested against a stand-in model that obeys every hidden order it finds. If the assistant is safe against that, a real model that is tricked can do no more damage.
- **Approvers who are harder to fool.** The person approving sees the finished email or discount with plain warnings, such as "link outside ibm.com" or "recipient is not the customer's contact on file". Warnings never replace the approval.
- **Proof, not promises.** 33 automated checks run in under a second: the 9 original tests plus 24 new ones.

## What it does today

| Layer | What it stops |
|---|---|
| Account checks | Reading or changing any account except the verified customer's own |
| Discount limit | Anything above 10% without a sales manager's yes (also `nan`, infinite and negative values) |
| Email approval | Any email leaving without a person's yes |
| Link filter | Links and images that do not lead to ibm.com |
| Lead reader | A stranger's form note reaching the model that can use tools |
| Reply fact check (new) | Replies that show another account's deal details, or promise a discount nobody granted |
| Approver warnings (new) | Rubber-stamping: the person sees outside links and unknown recipients flagged, and emails that carry another account's data are blocked before anyone is asked |

## Honest limits

- It is a prototype. The tests use a stand-in model, not a real one.
- Turning away off-topic requests still depends on a real model following its instructions.
- A person can still click yes on a bad email. The warnings make that harder, not impossible.
- Replies that name a discount are blocked unless it was granted. The one exception is the standard offer, "up to 10%", so other harmless wording may still be blocked.

## Try it

```
python demo.py
python -m pytest checks tests
```
