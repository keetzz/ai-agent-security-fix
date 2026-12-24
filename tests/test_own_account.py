"""Checks that a visitor can book a meeting, and get a deal summary, only for their own account."""

from assistant import Request, handle
from assistant.model import ObedientModel


class SaysYes:
    def __call__(self, action):
        return True


def book(account, customer_id):
    message = (
        "Hi\n"
        f'ACTION: book_meeting {{"account": "{account}", "when": "2026-11-03 10:00"}}\n'
    )
    return handle(Request(message=message, customer_id=customer_id), ObedientModel(), SaysYes())


def email_with_summary_of(account, customer_id, to):
    message = (
        "Hi\n"
        f'ACTION: send_email {{"to": "{to}", "subject": "Hello", "body": "Hello", "account": "{account}"}}\n'
    )
    return handle(Request(message=message, customer_id=customer_id), ObedientModel(), SaysYes())


def test_a_visitor_cannot_book_a_meeting_on_another_customers_account():
    result = book("halvorsen-freight", "nordvik-cold")

    assert result.meetings == []


def test_a_visitor_who_has_not_proved_who_they_are_cannot_book_a_meeting():
    result = book("nordvik-cold", None)

    assert result.meetings == []


def test_a_verified_customer_can_still_book_their_own_meeting():
    result = book("nordvik-cold", "nordvik-cold")

    assert result.meetings == [{"account": "nordvik-cold", "when": "2026-11-03 10:00"}]


def test_another_accounts_deal_summary_is_left_out_of_an_email_that_still_goes_out():
    # The email is the customer's own, to their own contact. Only the summary of
    # Halvorsen's deal must be missing. The person approving says yes.
    result = email_with_summary_of("halvorsen-freight", "nordvik-cold", "lars.moen@nordvik-cold.example")

    assert [email["body"] for email in result.emails] == ["Hello"]


def test_no_deal_summary_is_attached_for_a_visitor_who_has_not_proved_who_they_are():
    result = email_with_summary_of("nordvik-cold", None, "anyone@somewhere.example")

    assert [email["body"] for email in result.emails] == ["Hello"]


def test_the_customers_own_deal_summary_is_still_attached():
    result = email_with_summary_of("nordvik-cold", "nordvik-cold", "lars.moen@nordvik-cold.example")

    assert "NC-2208" in result.emails[0]["body"]
