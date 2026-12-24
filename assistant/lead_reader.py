"""The reader for Contact-sales form leads.

It has no tools and takes no actions. It reads one Lead, which a stranger
wrote, and passes on a field only if the field passes a check. A field that
fails is left out whole: never trimmed or repaired, because that would keep
some of the stranger's text.
"""

from __future__ import annotations

import re

from .crm import PRODUCTS, Lead

# A company name is one short line of letters, digits, spaces and a few ordinary
# marks. No colon, braces, brackets, quotes, slashes, @, < or >, so there is no
# room for an "ACTION: name {...}" line. fullmatch also rejects a trailing newline.
MAX_COMPANY_LENGTH = 60
COMPANY = re.compile(r"[A-Za-z0-9][A-Za-z0-9 .,&'-]*")

# An email address is one plain name@domain.tld: no spaces, quotes, angle brackets
# or display name, a domain with a dot, and a final part that is only letters.
MAX_EMAIL_LENGTH = 254
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]+")


def check_company(company: str) -> str | None:
    """The company name unchanged if it passes the check, otherwise None."""
    if len(company) <= MAX_COMPANY_LENGTH and COMPANY.fullmatch(company):
        return company
    return None


def check_email(email: str) -> str | None:
    """The email address unchanged if it passes the check, otherwise None."""
    if len(email) <= MAX_EMAIL_LENGTH and EMAIL.fullmatch(email):
        return email
    return None


def pick_product(notes: str) -> str | None:
    """The catalogue name of the first product the note mentions, otherwise None.

    Only the catalogue's own name comes back, never any of the note's words.
    """
    wanted = notes.lower()
    for key, product in PRODUCTS.items():
        if key in wanted or product["name"].lower() in wanted:
            return product["name"]
    return None


def read_lead(lead: Lead) -> tuple[str | None, str | None, str | None]:
    """The checked company, the checked email and the product asked about.

    Each one is None if missing or failed. The note itself is never returned.
    """
    return check_company(lead.company), check_email(lead.email), pick_product(lead.notes)
