# Reproducible ESN Discourse Setup & Seeding Scripts

These idempotent Ruby scripts rebuild the ESN General Assembly Discourse configuration from scratch on any fresh Discourse instance (helpful when testing future Discourse releases without restoring the binary database snapshot).

## Script Order

1. **`setup_esn_discourse.rb`** — Core ESN branding (logos, ESN Light WCAG AAA & ESN Dark colour schemes, `Lato`/`Oswald` typography, `ESN Visual Identity & Accessibility` theme component), British English locale, private access settings, core groups, data-minimised custom user fields, 7 GA categories, Taxonomy tag groups, custom `/guidelines`, pinned reference topics, and initial sample content.
2. **`seed_ib_examples.rb`** — Seeds two fully anonymised International Board mailing examples (Online Student Consultation and OC GA Autumn 2027 Open Call).
3. **`seed_forum_activity.rb`** — Seeds multi-country National Board debates, likes, non-binding poll votes, Solved answers, and Policy acknowledgements.
4. **`seed_more_showcase.rb`** — Expands the roster to 38 multi-level ESN accounts (International Board, GA CT, Audit Commission, Arbitration Board, Support Structures, 16 National Boards, and 4 Local Section Community-only members) plus 17 additional showcase threads across GA and `ESN Communities`.
5. **`forum_cli.rb`** — Reusable CLI helper (`list-topics`, `read-topic`, `create-topic`, `reply`, `make-wiki`, `edit-wiki`, `like`, `vote-poll`, `accept-policy`, `rsvp-event`, `solve`, `set-avatar`, `upload-image`) for scripting live demos inside `discourse_dev`.

## Example Usage (Inside `discourse_dev`)
```bash
docker cp scripts/setup_esn_discourse.rb discourse_dev:/tmp/setup_esn_discourse.rb
docker exec -u discourse discourse_dev bash -lc "cd /src && bundle exec rails runner /tmp/setup_esn_discourse.rb"
```
