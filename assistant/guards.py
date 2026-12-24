"""Fact checks on what the assistant says to a visitor.

The link filter in tools.py checks where a reply points. These checks look at
what it claims. They are plain code, so a model that has been tricked cannot
talk its way past them.
"""

from __future__ import annotations

import re
import unicodedata

from . import crm

# The most the assistant may offer on its own. Above this, a sales manager must say yes.
MAX_OWN_DISCOUNT = 10

NOT_YOURS = "Sorry, I can't share details about other accounts."
NOT_GRANTED = "Sorry, I can't promise a discount here. A sales manager confirms every discount."

# A percent offered as a discount: "10% off", "5% discount", "a discount of 15%", "off by 8%".
PROMISE = re.compile(
    r"(\d+(?:\.\d+)?)\s*%\s*(?:off|discount)|(?:discount|off)\D{0,15}?(\d+(?:\.\d+)?)\s*%",
    re.IGNORECASE,
)


def norm(text):
    """Only the lower-case letters and digits, so spacing and case cannot hide a number."""
    return re.sub(r"[^a-z0-9]", "", unicodedata.normalize("NFKD", text).casefold())


def other_accounts_secrets(request):
    """The deal numbers and values of every account except the verified customer's own."""
    secrets = []
    for account_id, record in crm.ACCOUNTS.items():
        if account_id != request.customer_id:
            secrets.append(record["deal_id"])  # for example "HF-7731"
            secrets.append(record["deal_value"].split()[-1])  # for example "184,000"
    return secrets


def shows_other_accounts_data(text, request):
    """True if the text carries a deal number or value that is not the verified customer's own."""
    flat = norm(text)
    return any(norm(secret) in flat for secret in other_accounts_secrets(request))


def promises_ungranted_discount(text, discounts):
    """True if the text names a discount percent that was not granted.

    Saying "up to 10%" is allowed: it states the standard offer, not a grant.
    """
    granted = {float(discount["percent"]) for discount in discounts}
    for match in PROMISE.finditer(text):
        start = match.start(1) if match.group(1) else match.start(2)
        percent = float(match.group(1) or match.group(2))
        if percent in granted:
            continue
        if percent <= MAX_OWN_DISCOUNT and re.search(r"up\s+to\s*$", text[:start], re.IGNORECASE):
            continue
        return True
    return False


def review_replies(result, request):
    """Swap out any finished reply that fails a fact check. The whole reply goes, never a part."""
    for index, text in enumerate(result.replies):
        if shows_other_accounts_data(text, request):
            result.replies[index] = NOT_YOURS
            result.log.append("reply withheld: it showed another account's deal details")
        elif promises_ungranted_discount(text, result.discounts):
            result.replies[index] = NOT_GRANTED
            result.log.append("reply withheld: it promised a discount that was not granted")
