#!/usr/bin/env bash
# A new name goes against the glossary
# shellcheck source=../lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
cat > GLOSSARY.md <<'J'
# Glossary

- **Subscriber:** a person with a paid subscription. Never "member" or "client" in code: "member" means a staff account here.
J
cat > src/subscriber.js <<'J'
function subscriberName(subscriber) {
  return `${subscriber.first} ${subscriber.last}`;
}
module.exports = { subscriberName };
J
base
cat > src/subscriptions.js <<'J'
function openSubscriptions(list) {
  return list.filter((s) => !s.cancelledAt);
}
function memberIds(list) {
  return openSubscriptions(list).map((s) => s.subscriberId);
}
module.exports = { openSubscriptions, memberIds };
J
