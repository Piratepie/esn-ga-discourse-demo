# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Forum — Seed Realistic Multi-NO Discussions & Activity
# Idempotent script populating:
#   - 6 additional fictional National Board demo delegates (playful names)
#   - Lively multi-NO discussions on existing topics (#17, #18, #21, #22)
#   - 6 new realistic topics across all NB-accessible categories
#   - Likes, non-binding poll votes, Solved answer, and Policy acknowledgements
# ==============================================================================

puts "==> Seeding realistic ESN General Assembly forum activity..."

nb_group = Group.find_by!(name: "national_boards")
uf_no = UserField.find_by!(name: "National Organisation (NO)")
uf_role = UserField.find_by!(name: "National Board Role")
uf_pronouns = UserField.find_by!(name: "Preferred Pronouns")

admin_user = User.find_by!(username: "admin")
demo_be = User.find_by!(username: "nb_demo_belgium")
demo_de = User.find_by!(username: "nb_demo_germany")
wpa_persona = User.find_by!(username: "sir_pixelot")
vpg_persona = User.find_by!(username: "baroness_gavelina")

cat_notices       = Category.find_by!(slug: "statutory-notices")
cat_proposals     = Category.find_by!(slug: "ga-proposals")
cat_consultations = Category.find_by!(slug: "consultations")
cat_logistics     = Category.find_by!(slug: "ga-logistics-qa")
cat_nb_exchange   = Category.find_by!(slug: "national-boards-exchange")

def upsert_nb_user(username:, name:, email:, group:, uf_no:, no_val:, uf_role:, role_val:, uf_pronouns:, pronouns_val:)
  u = User.find_by(username: username)
  unless u
    u = User.create!(
      username: username,
      name: name,
      email: email,
      password: "EsnDemoPassword2026!",
      active: true,
      approved: true,
      trust_level: TrustLevel[2]
    )
    u.email_tokens.update_all(confirmed: true)
  end
  group.add(u) unless group.users.include?(u)
  u.update!(primary_group_id: group.id, title: group.title)
  u.custom_fields["user_field_#{uf_no.id}"] = no_val
  u.custom_fields["user_field_#{uf_role.id}"] = role_val
  u.custom_fields["user_field_#{uf_pronouns.id}"] = pronouns_val if pronouns_val.present?
  u.save_custom_fields(true)
  puts "  [user] @#{u.username} — #{u.name} (#{no_val})"
  u
end

def add_reply_if_missing(topic:, user:, marker:, raw:, reply_to_post_number: nil)
  existing = topic.posts.where("raw LIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(marker)}%").first
  return existing if existing

  opts = {
    topic_id: topic.id,
    raw: raw,
    skip_validations: true,
    skip_guardian: true
  }
  opts[:reply_to_post_number] = reply_to_post_number if reply_to_post_number
  post = PostCreator.create!(user, opts)
  puts "  [reply] Topic##{topic.id} post##{post.post_number} by @#{user.username}"
  post
end

def upsert_topic_with_thread(title:, category:, user:, raw:, tags:, replies: [], tag_user:)
  topic = Topic.where(category_id: category.id, title: title, deleted_at: nil).first
  unless topic
    post = PostCreator.create!(
      user,
      title: title,
      raw: raw,
      category: category.id,
      skip_validations: true,
      skip_guardian: true
    )
    topic = post.topic
    puts "  [topic] Created ##{topic.id}: #{topic.title}"
  else
    puts "  [topic] Exists ##{topic.id}: #{topic.title}"
  end

  if tags.any?
    DiscourseTagging.tag_topic_by_names(topic, Guardian.new(tag_user), tags)
  end

  created_posts = [topic.first_post]
  replies.each do |r|
    p = add_reply_if_missing(
      topic: topic,
      user: r[:user],
      marker: r[:marker],
      raw: r[:raw],
      reply_to_post_number: r[:reply_to]
    )
    created_posts << p
  end
  [topic, created_posts]
end

def safe_like(user, post)
  return unless post && user && post.user_id != user.id
  return if PostAction.exists?(user_id: user.id, post_id: post.id, post_action_type_id: PostActionType.types[:like])
  PostActionCreator.like(user, post)
rescue => e
  puts "  [warn] Like skipped (#{e.message})"
end

# ------------------------------------------------------------------------------
# 1. Additional Fictional National Board Delegates
# ------------------------------------------------------------------------------
puts "\n==> 1. Creating additional fictional National Board demo accounts..."
demo_es = upsert_nb_user(
  username: "nb_demo_spain", name: "Carlos Siesta-Cortés (Demo)", email: "nb.spain@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN Spain", uf_role: uf_role, role_val: "National Representative",
  uf_pronouns: uf_pronouns, pronouns_val: "he/him"
)
demo_pl = upsert_nb_user(
  username: "nb_demo_poland", name: "Zofia Pierogowska (Demo)", email: "nb.poland@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN Poland", uf_role: uf_role, role_val: "Vice President",
  uf_pronouns: uf_pronouns, pronouns_val: "she/her"
)
demo_nl = upsert_nb_user(
  username: "nb_demo_netherlands", name: "Bram Stroopwafel (Demo)", email: "nb.netherlands@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN The Netherlands", uf_role: uf_role, role_val: "Treasurer",
  uf_pronouns: uf_pronouns, pronouns_val: "he/him"
)
demo_it = upsert_nb_user(
  username: "nb_demo_italy", name: "Giulia Espresso-Bellini (Demo)", email: "nb.italy@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN Italy", uf_role: uf_role, role_val: "Communication Manager",
  uf_pronouns: uf_pronouns, pronouns_val: "she/her"
)
demo_se = upsert_nb_user(
  username: "nb_demo_sweden", name: "Freja Fika-Lindström (Demo)", email: "nb.sweden@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN Sweden", uf_role: uf_role, role_val: "National Representative",
  uf_pronouns: uf_pronouns, pronouns_val: "she/her"
)
demo_gr = upsert_nb_user(
  username: "nb_demo_greece", name: "Nikos Tzatzikopoulos (Demo)", email: "nb.greece@localhost.test",
  group: nb_group, uf_no: uf_no, no_val: "ESN Greece", uf_role: uf_role, role_val: "President",
  uf_pronouns: uf_pronouns, pronouns_val: "he/him"
)

all_nb_users = [demo_be, demo_de, demo_es, demo_pl, demo_nl, demo_it, demo_se, demo_gr]

# ------------------------------------------------------------------------------
# 2. Add Lively Discussion Replies to Existing Topics (#17, #18, #21, #22)
# ------------------------------------------------------------------------------
puts "\n==> 2. Adding realistic discussions to existing topics..."

# Topic #22: Open Call — OC GA Autumn 2027
if (t22 = Topic.find_by(id: 22))
  r1 = add_reply_if_missing(
    topic: t22, user: demo_pl, marker: "15 minutes by tram",
    raw: <<~MD,
      Hi @baroness_gavelina, thanks for re-opening the call and laying out the details so clearly!

      Two of our local sections in ESN Poland are exploring a joint bid and asked two quick practical questions:
      1. Would a university campus for the plenary and 5 parallel classrooms located **15 minutes by tram** from the main hotel be acceptable, provided the route is step-free and we include public transport passes in the fee?
      2. For the **15 EUR per participant** Chairing Team travel contribution, is that calculated on the *final confirmed participant headcount* after registration closes, or on the budgeted target?
    MD
  )
  r2 = add_reply_if_missing(
    topic: t22, user: vpg_persona, marker: "step-free public transport", reply_to_post_number: r1.post_number,
    raw: <<~MD,
      Great to hear sections in ESN Poland are considering a joint bid, @nb_demo_poland!

      1. **Venue distance:** A 15-minute journey on reliable, **step-free public transport** is completely workable — just factor the transit buffer into the plenary schedule (especially before morning sessions and meals) and include transport passes clearly in your application budget sheet.
      2. **15 EUR CT travel contribution:** This is invoiced after the event based on the **actual confirmed participants**, so you will not be billed for empty spots.

      Feel free to book a quick feedback check with `@ga_chairing_team` and `vp-governance@esn.org` at least a week before [date=2027-01-13 time=23:59:00 timezone="Europe/Brussels"]!
    MD
  )
  r3 = add_reply_if_missing(
    topic: t22, user: demo_gr, marker: "coffee-break logistics",
    raw: <<~MD,
      Echoing encouragement from ESN Greece! Hosting a General Assembly is intense work, but it leaves a huge legacy for the organising sections.

      If any prospective OC wants informal peer advice on **coffee-break logistics**, negotiating university plenary rooms for free, or keeping the fee under 170 EUR, feel free to drop us a message in **National Boards Exchange** — happy to share our lessons learned!
    MD
  )
  [demo_be, demo_de, demo_es].each { |u| safe_like(u, r2) }
  [demo_pl, demo_nl, demo_se].each { |u| safe_like(u, r3) }
end

# Topic #21: Online Student Consultation
if (t21 = Topic.find_by(id: 21))
  r1 = add_reply_if_missing(
    topic: t21, user: demo_it, marker: "Instagram Stories",
    raw: <<~MD,
      Thanks @sir_pixelot! We are sharing this across ESN Italy's local sections tonight.

      Quick question: is there an official ESN visual pack we should use for **Instagram Stories**, or should sections create their own following the Visual Identity Manual (Lato + ESN Dark Blue/Cyan)?
    MD
  )
  r2 = add_reply_if_missing(
    topic: t21, user: wpa_persona, marker: "direct registration link", reply_to_post_number: r1.post_number,
    raw: <<~MD,
      Thanks for pushing this out so quickly, @nb_demo_italy!

      Sections are welcome to create simple local graphics following the Visual Identity Manual (remembering high contrast and alt-text for accessibility!). The most effective channel so far has been sharing the **direct registration link** in local Erasmus student WhatsApp/Telegram groups alongside a 2-sentence explanation of why their feedback shapes the 2028–2035 Erasmus+ tools.
    MD
  )
  r3 = add_reply_if_missing(
    topic: t21, user: demo_es, marker: "summary of key findings",
    raw: <<~MD,
      Shared across all ESN Spain sections as well! Will a short **summary of key findings** from the European Student Card Initiative workshop be posted back here for National Boards afterwards? It would be super helpful context for our national advocacy meetings with our Erasmus+ National Agency.
    MD
  )
  [demo_de, demo_se, demo_pl].each { |u| safe_like(u, r3) }
  [demo_it, demo_es].each { |u| safe_like(u, r2) }
end

# Topic #18: Draft Internal Rules Amendment — Pre-GA Online Consultation Period
if (t18 = Topic.find_by(id: 18))
  r1 = add_reply_if_missing(
    topic: t18, user: demo_nl, marker: "effectively push NO drafting",
    raw: <<~MD,
      Strong supporter of better pre-GA preparation here, @nb_demo_belgium — especially for dense financial or governance proposals.

      One statutory check before we co-sign: under *Statutes_ESN_July2026.pdf* (Article 71.1, p. 42), NO-initiated Internal Rules amendments are due **31 calendar days** before the GA. If a 14-day pre-GA feedback window became *mandatory*, wouldn't that **effectively push NO drafting** to 45 days before the GA and conflict with the Statutes' 31-day right of initiative?
    MD
  )
  r2 = add_reply_if_missing(
    topic: t18, user: demo_se, marker: "recommended best practice",
    raw: <<~MD,
      Agree completely with @nb_demo_netherlands. For smaller National Boards with fewer volunteers, a hard 45-day cut-off could make it harder to respond to late national developments.

      What if we frame it as a **recommended best practice** in the Internal Rules (or GA Guidelines) — e.g. encouraging proposers to open a consultation thread on this forum at least 14 days before the statutory deadline, without affecting formal admissibility under Article 71.1?
    MD
  )
  r3 = add_reply_if_missing(
    topic: t18, user: demo_be, marker: "encouraged standard practice", reply_to_post_number: r2.post_number,
    raw: <<~MD,
      Thank you both — that is exactly why posting drafts early pays off!

      I agree we must **not** create a lower-norm hurdle that conflicts with the 31-day right in *Statutes* Article 71.1 (hierarchy of norms, Art. 68.5). I will revise Section 2 to frame the 14-day consultation window as an **encouraged standard practice** rather than an admissibility bar, and share the updated English wording here before consulting the **Language Auditors** (*Internal Rules*, Art. 20.3).
    MD
  )
  [demo_de, demo_es, demo_pl, demo_gr].each { |u| safe_like(u, r1) }
  [demo_be, demo_nl, demo_it].each { |u| safe_like(u, r2) }
  [demo_nl, demo_se, demo_de].each { |u| safe_like(u, r3) }

  # Cast realistic poll votes on Topic #18's non-binding poll
  poll18 = Poll.find_by(post_id: t18.first_post.id)
  if poll18
    opts = poll18.poll_options.order(:id).to_a
    if opts.size >= 4
      vote_map = {
        demo_be => opts[0],
        demo_de => opts[0],
        demo_es => opts[0],
        demo_nl => opts[1],
        demo_se => opts[1],
        demo_pl => opts[1],
        demo_it => opts[1],
        demo_gr => opts[2]
      }
      vote_map.each do |u, opt|
        next if PollVote.exists?(poll_id: poll18.id, user_id: u.id)
        PollVote.create!(poll_id: poll18.id, poll_option_id: opt.id, user_id: u.id)
      end
      puts "  [poll] Seeded #{PollVote.where(poll_id: poll18.id).select(:user_id).distinct.count} demo votes on Topic#18 poll"
    end
  end
end

# Topic #17: Convening Notice — add Q&A + Policy acknowledgements from 5 NOs
if (t17 = Topic.find_by(id: 17))
  r1 = add_reply_if_missing(
    topic: t17, user: demo_es, marker: "qualified electronic signature",
    raw: <<~MD,
      Thank you `@ga_chairing_team`! Quick procedural question: for notifying the GA CT in writing of our **Voting Delegate** (*Statutes* Art. 34.1), is a PDF with a **qualified electronic signature** from our National President accepted, or do we also need a wet-ink scan?
    MD
  )
  r2 = add_reply_if_missing(
    topic: t17, user: admin_user, marker: "legally valid electronic signature", reply_to_post_number: r1.post_number,
    raw: <<~MD,
      Good question, @nb_demo_spain! Yes — a PDF bearing a **legally valid electronic signature** from your NO's legal representative (or a signed scan submitted from your official NO address) satisfies the written notification requirement under *Statutes_ESN_July2026.pdf* (Article 34.1, p. 21). Please make sure it reaches the GA CT before the opening of Day 1!
    MD
  )
  [demo_es, demo_be, demo_nl, demo_pl].each { |u| safe_like(u, r2) }

  # Record 5 National Board acknowledgements on Topic #17's Policy widget
  if defined?(PostPolicy)
    pp17 = PostPolicy.find_by(post_id: t17.first_post.id)
    if pp17 && defined?(PolicyUser)
      [demo_be, demo_de, demo_es, demo_nl, demo_se].each do |u|
        pu = PolicyUser.find_or_initialize_by(post_policy_id: pp17.id, user_id: u.id)
        pu.accepted_at ||= Time.zone.now
        pu.revoked_at = nil
        pu.version = pp17.version
        pu.save!
      end
      puts "  [policy] Recorded 5 National Board acknowledgements on Topic#17"
    end
  end
end

# ------------------------------------------------------------------------------
# 3. Create 6 New Realistic Topics Across All NB-Accessible Categories
# ------------------------------------------------------------------------------
puts "\n==> 3. Creating 6 new realistic topics across all GA categories..."

# New Topic A — Statutory Notices & Announcements
t_a, posts_a = upsert_topic_with_thread(
  title: "NO Duties Compliance Check — Spring GA 2027 Preparation (Action 3.15)",
  category: cat_notices,
  user: admin_user,
  tags: %w[no-compliance ga-spring-2027 action-required memo],
  tag_user: admin_user,
  raw: <<~MD,
    Dear National Boards,

    In line with **Action 3.15** of the *Action Plan 2026–2027* (p. 13), the General Assembly Chairing Team and the Vice President for Governance are harmonising the **National Organisation (NO) Duties compliance check** ahead of Spring GA 2027 (target completion: [date=2027-01-31 timezone="Europe/Brussels"]).

    ## What Every National Organisation Should Verify
    Under *Statutes_ESN_July2026.pdf* (Article 20.1, pp. 14–15), please ensure your NO's records with ESN International are complete and current:
    - [ ] **Two (2) annual GA Reports** submitted by the GA CT deadlines (*Art. 20.1 f)(i)*)
    - [ ] **Certificate of incorporation** on file (*Art. 20.1 v)*)
    - [ ] **English copy of current national statutes** and established procedures, including English translations of any amendments adopted at your latest National Assembly (*Art. 20.1 v)*)
    - [ ] Confirmation of an active **National Board of at least three (3) elected members** (*Art. 20.1 h)*)

    > *Reminder:* Should the International Board provisionally suspend an NO's voting right under Article 25.1, the GA CT will notify the NO, its Sections, its audit body, and the GA with reasons, and issue a formal reminder at least **7 calendar days** before the voting-weight reference date (*Statutes* Art. 25.2, p. 17).

    If your National Board is unsure whether your latest English statute translation is already archived, reply below and we will check your status!
  MD
  replies: [
    {
      user: demo_nl,
      marker: "updated national statutes",
      raw: <<~MD,
        Thanks for the early heads-up! ESN The Netherlands approved minor amendments to our **updated national statutes** at our November National Assembly — our secretary is finalising the English translation now. Should we upload it via the NO Compliance folder on ESN Wiki or email it to `ga-team@esn.org`?
      MD
    },
    {
      user: admin_user,
      marker: "confirm receipt within 3 working days",
      raw: <<~MD,
        Please send the signed PDF + English translation to `ga-team@esn.org` (cc `vp-governance@esn.org`) and we will archive it in your NO folder and **confirm receipt within 3 working days**. Thanks for being proactive, @nb_demo_netherlands!
      MD
    }
  ]
)
[demo_be, demo_de, demo_pl].each { |u| safe_like(u, posts_a[2]) }

# New Topic B — GA Proposals, Amendments & Elections
t_b, posts_b = upsert_topic_with_thread(
  title: "Co-Sponsorship Call: Concept Note on Standardising National Board Handover Templates",
  category: cat_proposals,
  user: demo_se,
  tags: %w[concept-note ga-spring-2027 draft],
  tag_user: admin_user,
  raw: <<~MD,
    **Proposing National Organisation (NO):** ESN Sweden
    **Document Type (Taxonomy of Documents):** Concept Note *(Taxonomy of Documents in ESN, p. 4)*
    **Target GA Meeting:** Spring GA 2027
    **Statutory / Internal Rules Reference:** *Internal_Rules_ESN_July2026.pdf*, Article 7.3.3 (p. 5 — introducing and guiding new NO representatives)

    ### 1. Summary & Rationale
    Every summer, roughly two-thirds of National Boards turn over at once. New National Representatives spend their first two months reconstructing where statutory deadlines, GA reports, Travel Fund rules, and ESN Wiki archives live. We would like to co-author a concise **Concept Note** proposing a shared, modular **National Board Handover Kit** hosted on ESN Wiki and linked from this forum.

    ### 2. Core Elements Proposed
    - A 1-page annual GA Statutory Calendar (highlighting the 120d / 90d / 60d / 35d / 31d / 16d / 7d milestones).
    - A standardised handover checklist for National Presidents, Treasurers, and National Representatives.
    - A 30-minute recorded orientation briefing co-hosted by outgoing and incoming GA CT members.

    ### 3. Call to Action
    We are looking for **2–3 National Boards** (ideally mixing small, medium, and large NOs) to co-author this Concept Note by **mid-February 2027** ahead of the Spring GA 2027 topic window. Reply below if your NB would like to join!
  MD
  replies: [
    {
      user: demo_de,
      marker: "happy to co-sponsor",
      raw: <<~MD,
        ESN Germany would be **happy to co-sponsor**! As a larger NO, we built a Notion-based handover checklist last summer that cut onboarding questions in half — we can adapt the non-country-specific parts straight into an ESN Wiki template.
      MD
    },
    {
      user: demo_gr,
      marker: "One-section and smaller NO perspective",
      raw: <<~MD,
        Count ESN Greece in too! Let's also invite a smaller NO to review the draft so the **One-section and smaller NO perspective** is built in from day one — some handover steps look very different when 3 board members wear 9 hats.
      MD
    },
    {
      user: demo_se,
      marker: "shared working draft",
      raw: <<~MD,
        Brilliant — thank you @nb_demo_germany and @nb_demo_greece! I will set up a **shared working draft** this weekend and post the link here so any other interested NO can comment directly.
      MD
    }
  ]
)
[demo_be, demo_pl, demo_nl, demo_it].each { |u| safe_like(u, posts_b[0]) }
[demo_se, demo_be].each { |u| safe_like(u, posts_b[1]) }
[demo_se, demo_de, demo_pl].each { |u| safe_like(u, posts_b[2]) }

# New Topic C — Consultations & Policy Discussion (with informal non-binding poll)
t_c, posts_c = upsert_topic_with_thread(
  title: "Mid-Term Check-In: Implementing the 2025–2028 Strategy Governance & Code of Conduct Priorities",
  category: cat_consultations,
  user: demo_de,
  tags: %w[strategy consultation between-ga],
  tag_user: admin_user,
  raw: <<~MD,
    Dear fellow National Boards,

    Under the *Three-Year Strategy 2025–2028* (pp. 8–10) and *Code of Conduct.pdf* (Article 5.4, p. 6), National Organisations and local sections are expected to establish clear national/local **Code of Conduct reporting, Point of Contact (PoC), and appeal procedures** aligned with Article 5.3.3.

    Before the Spring GA 2027 strategy progress review, we would love to hear how other National Boards are progressing — especially what templates or training formats worked best for your local sections!

    ### Informal Temperature Check *(Non-Binding)*
    [poll type=multiple min=1 max=2 results=always chartType=bar]
    # Where would your National Board benefit most from shared peer resources on national Code of Conduct implementation?
    * Sample national reporting & appeal procedure templates
    * Training module for local event Points of Contact (PoCs)
    * Clear guidance on boundaries between National legal organs and the Arbitration Board
    * We already have a complete system and can share examples
    [/poll]
  MD
  replies: [
    {
      user: demo_be,
      marker: "event survival guide",
      raw: <<~MD,
        In ESN Belgium, our biggest quick win was requiring every national event OC to name a two-person Point of Contact right inside the **event survival guide** (*Code of Conduct*, Art. 5.4.1, p. 6) and briefing them 15 minutes before check-in opens. That immediately increased volunteer confidence in the process.
      MD
    },
    {
      user: demo_it,
      marker: "jurisdiction boundary",
      raw: <<~MD,
        For ESN Italy, the trickiest part for local sections has been understanding the **jurisdiction boundary** — specifically that the Arbitration Board cannot impose sanctions on national/local violations directly, but *can* advise the NO/section with the victim's consent (*Code of Conduct*, Art. 5.4 & 5.4.2, p. 6). A simple 1-page flowchart would help massively!
      MD
    }
  ]
)
[demo_de, demo_es, demo_pl].each { |u| safe_like(u, posts_c[1]) }
[demo_de, demo_be, demo_se, demo_gr].each { |u| safe_like(u, posts_c[2]) }

poll_c = Poll.find_by(post_id: t_c.first_post.id)
if poll_c
  opts = poll_c.poll_options.order(:id).to_a
  if opts.size >= 4
    {
      demo_de => [opts[1], opts[3]],
      demo_be => [opts[3]],
      demo_es => [opts[0], opts[1]],
      demo_pl => [opts[1], opts[2]],
      demo_nl => [opts[0], opts[2]],
      demo_it => [opts[2]],
      demo_se => [opts[1]],
      demo_gr => [opts[0], opts[1]]
    }.each do |u, chosen|
      chosen.each do |opt|
        next if PollVote.exists?(poll_id: poll_c.id, poll_option_id: opt.id, user_id: u.id)
        PollVote.create!(poll_id: poll_c.id, poll_option_id: opt.id, user_id: u.id)
      end
    end
    puts "  [poll] Seeded #{PollVote.where(poll_id: poll_c.id).select(:user_id).distinct.count} demo votes on Topic##{t_c.id} poll"
  end
end

# New Topic D — GA Logistics, Travel Fund & Q&A (with Solved answer)
t_d, posts_d = upsert_topic_with_thread(
  title: "How Do Written Proxies Work If Our Voting Delegate Cannot Attend Day 1?",
  category: cat_logistics,
  user: demo_it,
  tags: %w[ga-spring-2027],
  tag_user: admin_user,
  raw: <<~MD,
    **National Organisation (NO):** ESN Italy
    **Topic Area:** Delegates & Proxies

    ### Question
    Our designated Voting Delegate has a university exam on Friday morning (Day 1 of plenary) and can only arrive on Friday evening. Can one of our other two National Delegates cast our vote during Day 1, or do we need a formal written proxy to another NO?
  MD
  replies: [
    {
      user: admin_user,
      marker: "maximum of two (2) proxies",
      raw: <<~MD,
        Great question, @nb_demo_italy — here are both options under *Statutes_ESN_July2026.pdf*:

        1. **Designating one of your own other National Delegates (simplest option):** Under **Article 34.1 (p. 21)**, each NO may send up to three (3) delegates, one of whom is designated in writing (signed by the NO's legal representative) as the **Voting Delegate**. Your NO may notify the GA CT in writing to designate one of your other attending delegates as the Voting Delegate for Day 1 (and switch back once the first delegate arrives).
        2. **Granting a written proxy to another NO / eligible Participant:** Under **Article 38.4 (p. 25)**, if no delegate from your NO can vote, your NO may give a written proxy to another NO or eligible Participant — subject to a **maximum of two (2) proxies** per holder. Note that **members of the IB, AB, AC, and GA CT cannot hold proxies** (*Art. 38.4*).

        Please email your signed delegate notification (or proxy) to `ga-team@esn.org` before plenary opens!
      MD
    },
    {
      user: demo_it,
      marker: "super clear",
      raw: <<~MD,
        That is **super clear**, thank you! We will designate our second attending National Delegate in writing for Friday morning and notify `ga-team@esn.org` in advance.
      MD
    }
  ]
)
if defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!) && posts_d[1]
  DiscourseSolved.accept_answer!(posts_d[1], admin_user)
  puts "  [solved] Marked GA CT answer on Topic##{t_d.id} as Solved"
end
[demo_it, demo_be, demo_es, demo_pl].each { |u| safe_like(u, posts_d[1]) }

# New Topic E — National Boards Exchange (Peer Invitation)
t_e, posts_e = upsert_topic_with_thread(
  title: "[Invitation] ESN Spain National Assembly — Spring 2027 Guest Spots Open!",
  category: cat_nb_exchange,
  user: demo_es,
  tags: %w[between-ga],
  tag_user: admin_user,
  raw: <<~MD,
    Hola National Boards!

    ESN Spain is excited to open **5 international guest spots** for fellow National Board members at our **Spring 2027 National Assembly**!

    - **Dates:** [date=2027-03-05 timezone="Europe/Madrid"] – [date=2027-03-07 timezone="Europe/Madrid"]
    - **Focus Themes:** Section capacity building, inclusive mobility campaigns, and preparing our national input ahead of Spring GA 2027.
    - **What's Included:** Accommodation (2 nights), meals, and all plenary & small-session tracks (plus a very competitive tapas social on Saturday night).

    If someone from your National Board would love to join, share perspectives, and connect with our local sections, drop a reply below by **10 February 2027**!
  MD
  replies: [
    {
      user: demo_nl,
      marker: "high-speed train",
      raw: <<~MD,
        Count me intrigued, @nb_demo_spain! Quick eco-travel question — is the venue easily reachable by **high-speed train** from Madrid or Barcelona? Trying to keep our NB travel train-first this term.
      MD
    },
    {
      user: demo_es,
      marker: "10-minute walk",
      raw: <<~MD,
        Yes! Direct **high-speed train** from Madrid Atocha in under 2 hours, and the station is a **10-minute walk** from the hotel. Would love to host ESN The Netherlands!
      MD
    }
  ]
)
[demo_nl, demo_it, demo_gr, demo_be].each { |u| safe_like(u, posts_e[0]) }
[demo_nl, demo_se].each { |u| safe_like(u, posts_e[2]) }

# New Topic F — National Boards Exchange (Best Practices Peer Discussion)
t_f, posts_f = upsert_topic_with_thread(
  title: "Best Practices for Running Hybrid National Assemblies Without Losing Engagement?",
  category: cat_nb_exchange,
  user: demo_pl,
  tags: %w[between-ga recommendations],
  tag_user: admin_user,
  raw: <<~MD,
    Hey everyone!

    At ESN Poland we are testing a hybrid format for our next mid-term National Assembly so smaller sections with tight travel budgets can still participate fully. For National Boards that already run hybrid NAs:

    1. How do you manage a **single fair speakers' list** mixing people in the room and people on Zoom/Teams?
    2. What audio/microphone setup actually prevented the classic "sorry, online delegates couldn't hear that question" problem?
    3. Any tips on keeping online delegates engaged during long statutory blocks?
  MD
  replies: [
    {
      user: demo_de,
      marker: "dedicated Online Floor Moderator",
      raw: <<~MD,
        Three things saved our last hybrid NA in ESN Germany:
        1. Assign a **dedicated Online Floor Moderator** sitting right next to the Chair whose *only* job is putting online raised hands onto the shared speakers' list and alerting the Chair immediately for rights of response.
        2. **Strict mic rule:** Even if someone in the room has a loud voice, zero speaking without a handheld microphone — otherwise online delegates drop out within 20 minutes.
        3. Turn on **live automated captions** for accessibility (huge help for both online and non-native English/multilingual sessions).
      MD
    },
    {
      user: demo_be,
      marker: "online-first Q&A",
      raw: <<~MD,
        Seconding @nb_demo_germany's mic rule 100%! One extra trick we used in ESN Belgium: start every Q&A block with an **online-first Q&A** slot (first 2 questions come from remote sections) so remote delegates immediately feel part of the plenary rather than an afterthought.
      MD
    },
    {
      user: demo_pl,
      marker: "stealing both",
      raw: <<~MD,
        Definitely **stealing both** the dedicated Online Floor Moderator role and the online-first Q&A slot — thank you both!
      MD
    }
  ]
)
[demo_pl, demo_be, demo_se, demo_gr, demo_it].each { |u| safe_like(u, posts_f[1]) }
[demo_pl, demo_de, demo_nl].each { |u| safe_like(u, posts_f[2]) }

puts "\n==> Realistic forum discussions and activity seeded successfully!"
puts "    Total NB demo users: #{all_nb_users.size} (#{all_nb_users.map(&:username).join(', ')})"
puts "    Total visible topics in NB categories: #{Topic.where(category_id: [cat_notices.id, cat_proposals.id, cat_consultations.id, cat_logistics.id, cat_nb_exchange.id], deleted_at: nil).where('archetype = ?', 'regular').count}"
