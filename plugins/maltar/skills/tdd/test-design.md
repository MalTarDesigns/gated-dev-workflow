# Test design reference

Read this when a test needs a fake, or when the code is hard to reach from a test point.

## Fakes: only at the edge of the system

Replace a dependency only when the real one is slow, costs money, acts on the outside world, or is not deterministic:

| Replace | Keep real |
|---|---|
| Third-party APIs: payments, email, SMS, LLMs | Your own modules and classes |
| The clock, random numbers, generated IDs | Pure logic, however complex |
| The network | The database, when a local or in-memory one starts in seconds |
| The filesystem, when the test can't use a temp folder | Framework routing and validation |

A fake of your own code ties the test to the current wiring. The next refactor breaks the test without breaking any behavior.

Prefer a small hand-written fake that holds state over a mock that records calls. Check the outcome (the email that went to the outbox), not the call (`send` called once with these arguments).

```python
# Checks the call: breaks if the code batches sends or renames a method
mailer.send.assert_called_once_with(customer.id, ANY)

# Checks the outcome: holds across a refactor
assert outbox.messages_to(customer.id)[0].subject == "Your receipt"
```

## Shape the code so a test can reach it

When a test is hard to write, the interface is usually the problem. Fix the interface, not the test.

- **Pass dependencies in.** A function that builds its own HTTP client or reads the clock inside can't be tested without patching. Take the client, or a `now`, as a parameter with a sensible default.
- **Return values, push effects to the edge.** `price_for(cart, rules) -> Quote` is easy to test. `apply_pricing(cart)`, which changes the cart and writes to the database, isn't. Compute in the core and persist in a thin outer layer.
- **One named function per external call.** `billing.refund(charge_id)` and `billing.capture(charge_id)` each fake in one line. A generic `billing.request(method, path, body)` makes every fake branch on its arguments.
- **Fewer, deeper entry points.** A module with a small public surface and a lot behind it needs fewer tests, and those tests survive internal change. If the public surface is nearly as big as the code behind it, merge or hide parts before you add tests.

## Smells to fix during tidy

- The same block in two places: extract it once the second copy is green.
- A function that mostly reads another object's fields: move it to that object.
- The same three parameters passed everywhere together: make them one type.
- A raw string or number standing in for a domain idea, such as an email, money or a status: give it a small type.
- Code added "for later" that no test needs: delete it.
