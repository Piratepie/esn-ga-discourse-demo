# frozen_string_literal: true
# Wave 3: Rich community-focused discussions across all 6 isolated ESN Communities,
# IT Community & Digital Tools, and active GA National Boards Exchange threads.
# Strictly respects category permissions (only real group members post in each category).

def u(username)
  User.find_by!(username: username)
end

def cat(slug)
  Category.find_by!(slug: slug)
end

def ensure_topic(author_username:, category_slug:, title:, raw:, tags: [], wiki: false)
  existing = Topic.find_by(title: title, deleted_at: nil)
  if existing
    puts "  [skip] Topic already exists: #{title} (##{existing.id})"
    return existing
  end

  author = u(author_username)
  category = cat(category_slug)

  creator = PostCreator.new(
    author,
    title: title,
    raw: raw,
    category: category.id,
    tags: tags,
    skip_validations: false
  )
  post = creator.create
  unless post && post.persisted?
    raise "Failed to create topic '#{title}' as #{author_username}: #{creator.errors.full_messages.join(', ')}"
  end

  if wiki
    post.update!(wiki: true)
  end

  puts "  [+] Topic ##{post.topic_id} in #{category_slug} by @#{author_username}: #{title}"
  post.topic
end

def add_reply(topic:, author_username:, raw:, reply_to_post_number: nil)
  author = u(author_username)
  # Simple idempotency check by author + first 45 chars of raw
  sig = raw.strip[0, 45]
  already = topic.posts.where(user_id: author.id, deleted_at: nil).any? { |p| p.raw.strip.start_with?(sig) }
  if already
    puts "    [skip] Reply by @#{author_username} already exists on ##{topic.id}"
    return nil
  end

  opts = {
    topic_id: topic.id,
    raw: raw,
    skip_validations: false
  }
  opts[:reply_to_post_number] = reply_to_post_number if reply_to_post_number

  creator = PostCreator.new(author, opts)
  post = creator.create
  unless post && post.persisted?
    raise "Failed to reply on ##{topic.id} as #{author_username}: #{creator.errors.full_messages.join(', ')}"
  end

  puts "    [+] Reply ##{post.post_number} on ##{topic.id} by @#{author_username}"
  post
end

puts "=== Seeding Wave 3: ESN Communities & GA Activity ==="
RateLimiter.disable
begin

# ---------------------------------------------------------------------------
# 1. EDUCATION COMMUNITY (EduCom) — community-education
#    Members: ss_edu_cm, nb_demo_belgium, nb_demo_sweden, local_comm_madrid, local_edu_helsinki
# ---------------------------------------------------------------------------
puts "\n--- 1. Education (EduCom) ---"

t_edu_housing = ensure_topic(
  author_username: "local_comm_madrid",
  category_slug: "community-education",
  title: "EduCom Wiki: Local Housing & Credit Recognition Bottlenecks Tracker (2026/2027)",
  tags: ["educom", "consultation"],
  wiki: true,
  raw: <<~MD
    Hello EduCom! :books:

    Every semester we hear the exact same two pain points from incoming students at ESN Madrid: **predatory short-term housing contracts** and **delayed Learning Agreement sign-offs** once students arrive.

    I have turned this first post into a **collaborative Wiki** so sections and National Boards can log what is happening on the ground before our next Education Community call.

    | City / Country | Top Bottleneck | Severity (1–5) | Local Section Mitigation |
    | :--- | :--- | :---: | :--- |
    | **Madrid (ES)** | Agency fees exceeding 1 month's rent + fake listings | 5 | Verified flatshare guide + university housing desk referral |
    | **Helsinki (FI)** | *(add yours!)* | — | — |
    | **Brussels / Leuven (BE)** | *(add yours!)* | — | — |
    | **Stockholm / Lund (SE)** | *(add yours!)* | — | — |

    [details="Suggested evidence to include when editing this Wiki"]
    - Keep student cases **100% anonymised** (no names, emails, or landlord phone numbers).
    - Note whether your International Relations Office (IRO) has an official escalation contact.
    - Link any public university survey data if available.
    [/details]

    Feel free to edit the table directly or drop your observations below so we can feed a clean brief into the Erasmus+ advocacy cycle!
  MD
)

add_reply(
  topic: t_edu_housing,
  author_username: "local_edu_helsinki",
  raw: <<~MD
    Brilliant idea, `@local_comm_madrid`! In Helsinki our housing queue via HOAS is generally fairer than private brokers, **unless** a student arrives on a 1-semester exchange and misses the early allocation window — then private sublets jump above €850/month.

    On credit recognition, the biggest headache is still **ECTS conversion tables** not being published before students pick courses.[^1] We built a simple 1-page checklist with our IRO that cut last-minute Learning Agreement changes by roughly a third.

    [^1]: Especially for engineering and law faculties where course codes change every autumn.
  MD
)

add_reply(
  topic: t_edu_housing,
  author_username: "nb_demo_sweden",
  raw: <<~MD
    [quote="local_edu_helsinki, post:2, topic:#{t_edu_housing.id}"]
    the biggest headache is still **ECTS conversion tables** not being published before students pick courses.
    [/quote]

    Exact same story across several Swedish sections! At national level we are collecting anonymised examples of courses that were dropped after arrival so we can raise it at our next meeting with the National Agency.

    Having a single Wiki table here instead of three separate Google Sheets floating in Telegram chats is already saving us hours. :raised_hands:
  MD
)

add_reply(
  topic: t_edu_housing,
  author_username: "ss_edu_cm",
  raw: <<~MD
    Love seeing this take shape! I will bring the compiled table into next Thursday's **EduCom Community Call** and cross-reference it with the upcoming ESNsurvey themes.

    `@nb_demo_belgium` — did ESN Belgium still have that bilingual housing scam red-flag infographic from last autumn? That would be a great template for sections to adapt.
  MD
)

add_reply(
  topic: t_edu_housing,
  author_username: "nb_demo_belgium",
  raw: <<~MD
    Yes! We have both the FR/NL/EN text version and the VIM-compliant Canva layout. I will upload the copy into the Wiki tonight so anyone can localise it for their city. :sparkles:
  MD
)

t_edu_bip = ensure_topic(
  author_username: "nb_demo_sweden",
  category_slug: "community-education",
  title: "Blended Intensive Programmes (BIPs): How Are Sections Including 5-Day Mobility Students?",
  tags: ["educom", "community-meeting"],
  raw: <<~MD
    Hi everyone,

    More and more universities are running **Blended Intensive Programmes (BIPs)** where students only spend 5 physical days on campus. Traditional Buddy Systems and semester-long Welcome Weeks do not quite fit a Monday-to-Friday sprint.

    **How is your section currently engaging BIP participants?**

    [poll name=bip_engagement type=multiple min=1 max=3 public=true]
    * Dedicated 1-evening cultural/social mixer with the IRO
    * Issuing ESNcards to BIP students on arrival
    * Inviting them to regular weekly ESN events (Tandem, City Tour)
    * We are not yet notified by our university when BIPs happen
    * Pairing BIP students with local volunteers during the virtual phase
    [/poll]

    Curious to hear what actually works without overloading local boards!
  MD
)

add_reply(
  topic: t_edu_bip,
  author_username: "local_comm_madrid",
  raw: <<~MD
    Honestly, option 4 (*not notified by the university*) was our reality until last spring! Once we asked the IRO to copy our Education Coordinator on BIP calendars, we started running a **90-minute "Mini-Welcome + Tapas & Campus Walk"** on the Monday evening. Low effort, huge smiles, and two BIP students actually came back for a full Erasmus semester the year after!
  MD
)

add_reply(
  topic: t_edu_bip,
  author_username: "local_edu_helsinki",
  raw: <<~MD
    We tested joining the **online kick-off session** for 10 minutes two weeks before students fly in. Just showing a friendly face and sharing a map of affordable student cafeterias made a massive difference — and it takes zero room booking.
  MD
)

add_reply(
  topic: t_edu_bip,
  author_username: "ss_edu_cm",
  raw: <<~MD
    That 10-minute virtual drop-in idea is gold, `@local_edu_helsinki`. If there is interest, we can package a 1-page **"BIP Starter Kit for Local Sections"** after this poll closes.
  MD
)

# Follow-up on existing EduCom topic #102
if (t102 = Topic.find_by(id: 102, deleted_at: nil))
  add_reply(
    topic: t102,
    author_username: "local_comm_madrid",
    raw: "We have three brilliant first-generation student testimonials from Madrid ready (all with written GDPR consent forms signed). Should we submit them in English + Spanish or English only?"
  )
  add_reply(
    topic: t102,
    author_username: "ss_edu_cm",
    raw: "Both please! Original language + English translation makes the advocacy dossier much stronger (and great for local social media reuse too)."
  )
end

# ---------------------------------------------------------------------------
# 2. BUSINESS AND FINANCE COMMUNITY (BFC) — community-bfc
#    Members: ss_fico_chair, nb_demo_netherlands, nb_demo_greece, local_bfc_munich, local_bfc_prague
# ---------------------------------------------------------------------------
puts "\n--- 2. Business and Finance (BFC) ---"

t_bfc_pitch = ensure_topic(
  author_username: "local_bfc_prague",
  category_slug: "community-bfc",
  title: "Local Corporate Partnerships: Ethical Vetting Checklist & Pitch Deck Structure",
  tags: ["bfc", "guidelines"],
  raw: <<~MD
    Ahoj BFC! :briefcase:

    At ESN Charles University we are refreshing our local sponsorship deck for the upcoming semester. We want to move beyond just nightlife discounts towards **everyday student essentials** (bookshops, public transport add-ons, bike repair, coworking cafés, and sustainable grocery chains).

    Before we send proposals out, here is the quick **ethical & practical vetting checklist** we drafted internally:

    - [x] Partner aligns with ESN values (no predatory lending, gambling, or unsafe alcohol promotions)
    - [x] Discount is genuinely better than standard student/ISIC pricing
    - [x] Clear written agreement with start/end dates and logo usage rules (VIM compliant)
    - [ ] Invoice / in-kind valuation template approved by Local Treasurer
    - [ ] Follow-up redemption report agreed for end of semester

    [details="Our 6-slide local pitch deck outline"]
    1. **Who we are** — ESN in 3 numbers (Europe-wide, National, Local section reach).
    2. **Who arrives** — Incoming exchange student demographics & arrival spikes.
    3. **The ESNcard** — How physical & digital verification works at checkout.
    4. **Partnership tiers** — Bronze (discount), Silver (welcome bag + socials), Gold (co-hosted event).
    5. **Previous impact** — Anonymised footfall & Instagram reach from last semester.
    6. **Next steps** — 15-minute coffee chat + direct contact.
    [/details]

    What is the **one slide or metric** that closes local partners fastest in your city?
  MD
)

add_reply(
  topic: t_bfc_pitch,
  author_username: "local_bfc_munich",
  raw: <<~MD
    Slide 2 (*arrival spikes*) is our absolute closer in Munich! Local cafés and bike shops love seeing the exact week when 1,200 new international students land in the city looking for their "regular" spot.

    Also huge kudos for checking **ISIC overlap** — nothing kills credibility faster than promoting a 10% ESNcard discount that every student already gets with their university ID.
  MD
)

add_reply(
  topic: t_bfc_pitch,
  author_username: "ss_fico_chair",
  raw: <<~MD
    Really clean structure, `@local_bfc_prague`! One small addition from FICO's side for your checklist:

    - [ ] Check whether the partner already has a **National or International ESNcard agreement** so you don't accidentally undercut or duplicate an existing contract.

    If you are happy to share a stripped-down template of that 6-slide deck, we can link it in the BFC Resource Hub!
  MD
)

add_reply(
  topic: t_bfc_pitch,
  author_username: "nb_demo_netherlands",
  raw: <<~MD
    +1 on the VAT / invoicing check! In ESN The Netherlands we also ask local sections to distinguish clearly between **sponsorship** (brand visibility in exchange for money/goods — may trigger VAT depending on national law) and **pure donations**. Saves treasurers a massive headache during annual audits. :bar_chart:
  MD
)

t_bfc_cashless = ensure_topic(
  author_username: "nb_demo_greece",
  category_slug: "community-bfc",
  title: "Cashless Event Ticketing & Receipt Tracking: What Tools Do Sections Actually Use?",
  tags: ["bfc", "cm-qa"],
  raw: <<~MD
    Hey BFC folks,

    Several of our Greek sections are transitioning away from cash boxes at Welcome Week desks towards **cashless ticketing + automated receipt logging**. Transaction fees can eat into thin volunteer margins quickly, though.

    Here is a quick comparison we pulled together from 4 sections:

    | Approach | Typical Fee | Refund Handling | Audit Trail |
    | :--- | :--- | :--- | :--- |
    | **Direct SEPA / Bank Transfer** | €0 | Manual (slow) | Bank statement match needed |
    | **Pretix / Eventbrite + Stripe** | ~1.5% + €0.25 | One-click | Exportable CSV per event |
    | **SumUp / Zettle card reader** | ~1.69%–1.95% | Easy | Instant digital receipt |
    | **Cash box + numbered stubs** | €0 | Instant | High error / handover risk |

    **What is your section's primary payment setup for trips & events?**

    [poll name=bfc_ticketing type=regular public=true]
    * Online ticketing platform (Pretix, Weezevent, Eventbrite, etc.)
    * In-person card terminal (SumUp, Zettle, etc.)
    * Direct bank transfer / instant QR (Tikkie, Bizum, Swish, etc.)
    * Still mostly cash at office hours
    [/poll]
  MD
)

add_reply(
  topic: t_bfc_cashless,
  author_username: "nb_demo_netherlands",
  raw: <<~MD
    In the Netherlands almost every section uses **Pretix** or **Mollie + iDEAL** (around €0.29 flat per transaction regardless of ticket price, which is unbeatable for €60–€120 weekend trips). The biggest win is not even speed — it is that **the treasurer never has to chase €15 cash discrepancies at 2 AM**.
  MD
)

add_reply(
  topic: t_bfc_cashless,
  author_username: "local_bfc_prague",
  raw: <<~MD
    We switched to QR bank transfers + Pretix this year and cut our office-hour queue from 45 minutes to under 10! Only caveat: always keep a **small card terminal backup** for non-EU students whose home banks take 2–3 days to clear SEPA transfers during their first week.
  MD
)

add_reply(
  topic: t_bfc_cashless,
  author_username: "local_bfc_munich",
  raw: <<~MD
    Seconding the non-EU student point! Having both SEPA QR and a SumUp terminal at the welcome desk meant zero students got turned away on Day 1.
  MD
)

# Follow-up on existing BFC topic #99
if (t99 = Topic.find_by(id: 99, deleted_at: nil))
  add_reply(
    topic: t99,
    author_username: "local_bfc_prague",
    raw: "In Prague our most redeemed local partnership by far is a **20% discount at a local luggage storage & shipping shop** near the main train station — students use it both on arrival week and when moving out!"
  )
end

# ---------------------------------------------------------------------------
# 3. HR & NETWORK COMMUNITY (HRN) — community-hrn
#    Members: nb_demo_germany, nb_demo_poland, local_comm_utrecht, local_hrn_zagreb
# ---------------------------------------------------------------------------
puts "\n--- 3. HR & Network (HRN) ---"

t_hrn_handover = ensure_topic(
  author_username: "local_comm_utrecht",
  category_slug: "community-hrn",
  title: "Board Handover Survival Kit: What Actually Works in the First 30 Days?",
  tags: ["hrn", "handbook"],
  raw: <<~MD
    Hi HRN! :seedling:

    Every summer we see newly elected local boards inherit a 90-page Google Drive folder, 14 undocumented spreadsheets, and a password manager nobody remembers how to unlock.

    At ESN Utrecht we replaced our giant handover PDF with a **30-day staged handover** and volunteer stress dropped noticeably:

    | Phase | Focus | Concrete Deliverable |
    | :--- | :--- | :--- |
    | **Days 1–7** | Access & legal basics | Bank signatories, ESN Accounts roles, university contacts introduced |
    | **Days 8–14** | Shadowing | Incoming board shadows 1 meeting + 1 event prep with outgoing board |
    | **Days 15–21** | Reverse shadowing | Incoming board leads; outgoing board only answers questions |
    | **Days 22–30** | Clean close-out | Retrospective coffee + outgoing board officially steps back |

    What is the **single best handover habit** (or funniest handover disaster!) you have seen in your section or NO?
  MD
)

add_reply(
  topic: t_hrn_handover,
  author_username: "nb_demo_germany",
  raw: <<~MD
    That **reverse shadowing** week (Days 15–21) is genius! Too often outgoing boards either disappear the day after elections or accidentally keep running everything until October.

    At ESN Germany we also started encouraging a **"Stop / Start / Continue"** 1-pager per board role — forcing outgoing officers to list 3 things they *recommend dropping* so the new board doesn't feel guilty about retiring a dead project.
  MD
)

add_reply(
  topic: t_hrn_handover,
  author_username: "local_hrn_zagreb",
  raw: <<~MD
    Funniest handover disaster: inheriting an Instagram account linked to the personal phone number of an alumnus who had moved to Japan three years earlier (with a 7-hour time difference for every 2FA code!). :sweat_smile:

    Ever since then, our Day-1 rule is: **zero personal phone numbers on section accounts** — use an authenticator app with shared recovery codes in the section vault.
  MD
)

add_reply(
  topic: t_hrn_handover,
  author_username: "nb_demo_poland",
  raw: <<~MD
    Stealing the 30-day table *and* the "Stop / Start / Continue" 1-pager for our National Board Transition Weekend! Would love to turn this into an HRN best-practice leaflet for all NOs.
  MD
)

t_hrn_recruit = ensure_topic(
  author_username: "nb_demo_poland",
  category_slug: "community-hrn",
  title: "Recruiting Active Volunteers Beyond the Welcome Week Spike — Poll & Ideas",
  tags: ["hrn", "community-meeting"],
  raw: <<~MD
    Cześć everyone! :wave:

    Many sections get 60 sign-ups at the September recruitment evening, and by November only 12 people are still showing up to meetings.

    **Which retention tactic has made the biggest difference in your section?**

    [poll name=hrn_retention type=multiple min=1 max=2 public=true]
    * Assigning every newbie a "Volunteer Buddy" for their first month
    * Micro-roles (e.g. "help run 1 event" instead of full-semester commitment)
    * Non-work social nights (board games, cooking, hikes just for ESNers)
    * Clear recognition (volunteer certificates, ECTS credits, LinkedIn endorsements)
    * Structured onboarding weekend / training day
    [/poll]

    Drop your favourite low-friction onboarding ritual below!
  MD
)

add_reply(
  topic: t_hrn_recruit,
  author_username: "local_hrn_zagreb",
  raw: <<~MD
    **Micro-roles + Volunteer Buddy** is the winning combo for us. Asking a first-year student to "join the Events Committee for 12 months" sounds scary; asking them to "co-host Thursday's pub quiz with Petra" gets an immediate yes — and half of them stay for two years!
  MD
)

add_reply(
  topic: t_hrn_recruit,
  author_username: "local_comm_utrecht",
  raw: <<~MD
    We also noticed that **clear communication about time commitment** ("expect ~2 hours/week, and exam weeks are sacred") actually *increased* retention because volunteers didn't quietly ghost out of guilt when midterms hit.
  MD
)

add_reply(
  topic: t_hrn_recruit,
  author_username: "nb_demo_germany",
  raw: <<~MD
    "Exam weeks are sacred" should be printed on a banner in every ESN office! :heart: Adding that straight into our HRN volunteer wellbeing guidelines.
  MD
)

# Follow-up on existing HRN topic #97
if (t97 = Topic.find_by(id: 97, deleted_at: nil))
  add_reply(
    topic: t97,
    author_username: "nb_demo_poland",
    raw: "We tried the traffic-light check-in (`🟢 / 🟡 / 🔴`) at our last National Assembly prep call — two coordinators flagged `🟡` early and we redistributed tasks before anyone burned out. Huge fan of keeping it normalised!"
  )
end

# ---------------------------------------------------------------------------
# 4. TRAINING & ACTIVITIES COMMUNITY (T&A) — community-ta
#    Members: nb_demo_spain, nb_demo_greece, local_ta_lisbon, local_ta_vienna
# ---------------------------------------------------------------------------
puts "\n--- 4. Training & Activities (T&A) ---"

t_ta_causes = ensure_topic(
  author_username: "local_ta_vienna",
  category_slug: "community-ta",
  title: "ESN Causes Spotlight: High-Impact, Low-Budget Activities That Students Love",
  tags: ["training-activities", "guidelines"],
  raw: <<~MD
    Servus T&A! :earth_europe:

    Sometimes local sections feel like running impactful **ESN Causes** events requires a huge grant or weeks of logistics. At ESN Uni Wien we have been building a menu of **under-€50 Causes events** that still draw 40+ Erasmus students:

    | ESN Cause | Activity Idea | Typical Cost | Partner Needed? |
    | :--- | :--- | :---: | :--- |
    | **Environmental Sustainability** | Clothing swap + visible mending corner | €15 (snacks & thread) | Optional local repair café |
    | **Social Inclusion** | Accessible city photo rally (step-free routes) | €0 | Local disability NGO for route review |
    | **Health & Well-being** | Sunset park yoga / mindful walk during exam week | €20 (tea & fruit) | Student sports club |
    | **Culture** | "Bring a Childhood Dish" potluck & recipe zine | €25 (plates/napkins) | University common room |

    [details="Quick accessibility checklist we use before publishing any T&A event"]
    - Step-free venue access & accessible toilet clearly stated in the event description
    - Non-alcoholic options equally visible and affordable
    - Dietary / allergen labels on all shared food
    - Quiet break-out space or clear end-time for neurodivergent participants
    [/details]

    What is your section's **signature low-budget Causes event**?
  MD
)

add_reply(
  topic: t_ta_causes,
  author_username: "local_ta_lisbon",
  raw: <<~MD
    We ran a **Coastal Clean-up + Sunset Acoustic Jam** in Lisbon for literally €18 (reusable gloves + bin bags borrowed from the municipality) and 65 students showed up! Pairing a Causes action with a relaxed social moment afterwards doubles turnout every time.
  MD
)

add_reply(
  topic: t_ta_causes,
  author_username: "nb_demo_spain",
  raw: <<~MD
    That accessible step-free photo rally is awesome, `@local_ta_vienna`! In Spain several sections also run **Erasmus in Schools** visits — zero budget required, huge local community impact, and universities love featuring it in their Erasmus+ reports.
  MD
)

add_reply(
  topic: t_ta_causes,
  author_username: "nb_demo_greece",
  raw: <<~MD
    +1 for **Erasmus in Schools** and the clothing swap! In Greece our sections combine the clothing swap at the *end* of the semester with a "Leave What You Can't Pack" kitchenware exchange for the next semester's incoming students. Zero waste and saves incoming students a fortune. :recycle:
  MD
)

t_ta_pot = ensure_topic(
  author_username: "local_ta_lisbon",
  category_slug: "community-ta",
  title: "Designing a Local Training Weekend: Session Formats & Co-Facilitation Tips",
  tags: ["training-activities", "community-meeting"],
  raw: <<~MD
    Olá trainers & coordinators! :mortar_board:

    We are planning a 2-day local training weekend in Lisbon for 25 new volunteers and want to keep energy high without "death by PowerPoint".

    **Which training topics are most in demand in your sections right now?**

    [poll name=ta_training_topics type=multiple min=1 max=3 public=true]
    * Event risk management & Safe Space protocols
    * Public speaking & group facilitation
    * Conflict resolution & team dynamics
    * Project management & budgeting basics
    * Intercultural communication & active listening
    [/poll]

    Also: how do you pair experienced trainers with first-time co-facilitators so they feel supported rather than just clicking slides?
  MD
)

add_reply(
  topic: t_ta_pot,
  author_username: "nb_demo_greece",
  raw: <<~MD
    Rule we use in our national Pool of Trainers: **every first-time co-facilitator owns at least one complete 15-minute interactive block** (energiser + debrief), and we do a 10-minute feedback tea right after the session while it is fresh. Works wonders for confidence!
  MD
)

add_reply(
  topic: t_ta_pot,
  author_username: "local_ta_vienna",
  raw: <<~MD
    Safe Space & Event Risk Management has been our #1 requested session two semesters in a row — especially using **short role-play scenario cards** instead of lecture slides. Participants remember how to de-escalate way better when they have practised saying the words out loud.
  MD
)

add_reply(
  topic: t_ta_pot,
  author_username: "nb_demo_spain",
  raw: <<~MD
    Seconding scenario cards! And if you ever need a bilingual energiser bank, ESN Spain's T&A team has a 20-activity PDF we can share right here in the community.
  MD
)

# Follow-up on existing T&A topic #98
if (t98 = Topic.find_by(id: 98, deleted_at: nil))
  add_reply(
    topic: t98,
    author_username: "nb_demo_greece",
    raw: "We tested the **Human Bingo (with accessible seated options)** for 140 students in Thessaloniki last month — adding prompts like *'Has a funny public transport story'* instead of *'Has visited 10 countries'* kept it super inclusive for everyone!"
  )
end

# ---------------------------------------------------------------------------
# 5. COMMUNICATION COMMUNITY — community-communication
#    Members: ss_comcom_chair, nb_demo_belgium, nb_demo_italy, local_comm_krakow, local_comms_porto
# ---------------------------------------------------------------------------
puts "\n--- 5. Communication Community ---"

t_comms_inclusive = ensure_topic(
  author_username: "local_comm_krakow",
  category_slug: "community-communication",
  title: "Inclusive Communication & Alt-Text Clinic: Quick Before/After Caption Rewrites",
  tags: ["communication", "guidelines"],
  raw: <<~MD
    Cześć Comms Community! :mega:

    Following the **ESN Inclusive Communication Manual**, our team in ESN Krakow did a 30-minute audit of our own Instagram posts from last semester and spotted a bunch of easy wins we hadn't noticed before:

    | Before (Common Habit) | After (Inclusive & Accessible) | Why It Helps |
    | :--- | :--- | :--- |
    | `Hey guys! Sign up NOW!!` | `Hey everyone! Registration is open until Friday, 18:00 CET.` | Gender-inclusive & clear deadline |
    | `#ErasmusStudentNetwork #WelcomeWeekKrakow` | `#ErasmusStudentNetwork #WelcomeWeekKrakow` *(CamelCase)* | Screen readers pronounce each word properly |
    | Alt text: *"party photo"* | Alt text: *"Group of 12 smiling students holding ESN Krakow banner in front of Wawel Castle at sunset."* | Meaningful description for visually impaired readers |
    | All event details baked into a busy poster image | Key date, time, venue, price & accessibility info repeated in caption text | Copyable, translatable, screen-reader friendly |

    What is one quick accessibility habit your section adopted that took less than 5 minutes per post?
  MD
)

add_reply(
  topic: t_comms_inclusive,
  author_username: "ss_comcom_chair",
  raw: <<~MD
    This table is *textbook* ESN Inclusive Communication, `@local_comm_krakow`! :clap:

    One tiny extra tip from ComCom: avoid putting **text over busy photo backgrounds** without a solid or darkened `#2e3192` / `#000000` scrim, and always check contrast (especially ESN Cyan `#00aeef` — great on dark backgrounds, but **never** for small body text on white!).
  MD
)

add_reply(
  topic: t_comms_inclusive,
  author_username: "local_comms_porto",
  raw: <<~MD
    We added an **"Alt-Text & Contrast" checkbox** directly into our Canva approval checklist in Porto. Once it became part of the normal sign-off flow, nobody forgot it — and our saves/shares actually went *up* because captions had clean, scannable event info!
  MD
)

add_reply(
  topic: t_comms_inclusive,
  author_username: "nb_demo_italy",
  raw: <<~MD
    Also a huge fan of **subtitling every single Reel/TikTok** in high-contrast Lato/Oswald! Over 60% of students watch stories muted on public transport anyway, so accessibility literally doubles engagement.
  MD
)

t_comms_calendar = ensure_topic(
  author_username: "nb_demo_italy",
  category_slug: "community-communication",
  title: "Semester Kick-Off Content Calendar (Collaborative Wiki + Channel Poll)",
  tags: ["communication", "community-meeting"],
  wiki: true,
  raw: <<~MD
    Ciao Comms folks! :art:

    To help smaller sections avoid last-minute posting panic during Welcome Month, I started a **shared Wiki content calendar** we can co-edit here:

    | Week | Core Theme | Recommended Format | VIM Reminder |
    | :--- | :--- | :--- | :--- |
    | **Week -2** | "Before You Arrive" checklist (housing, transport, ESNcard) | 5-slide Carousel | Use ESN Dark Blue `#2e3192` for body legibility |
    | **Week -1** | Meet the Board + Buddy System reminder | Short Reel (with captions!) | Keep ESN Star clear space intact |
    | **Week 1** | Welcome Week schedule + accessibility info | Pinned post + Story highlights | Repeat all dates/times in caption text |
    | **Week 2** | Causes & ESNcard partner highlights | Photo dump + alt-text | Mix ESN secondary colours with restraint |

    **Which channel is currently driving the highest actual event registrations for your section?**

    [poll name=comms_channels type=regular public=true]
    * Instagram (Stories & Reels)
    * WhatsApp / Telegram student broadcast groups
    * TikTok
    * Section website + email newsletter
    * University IRO mailing list
    [/poll]
  MD
)

add_reply(
  topic: t_comms_calendar,
  author_username: "nb_demo_belgium",
  raw: <<~MD
    For us in Belgium it is a tie between **Instagram Stories** (discovery) and **WhatsApp Communities** (actual ticket conversions). Putting the exact link in the WhatsApp announcement 48 hours before an event consistently sells out our last 20% of spots.
  MD
)

add_reply(
  topic: t_comms_calendar,
  author_username: "local_comm_krakow",
  raw: <<~MD
    Added a note to Week 1 about pinning the Welcome Week post! Also worth mentioning: our university IRO newsletter is still our #1 channel for reaching students *before* they even know ESN exists.
  MD
)

# Follow-up on existing Comms topic #101
if (t101 = Topic.find_by(id: 101, deleted_at: nil))
  add_reply(
    topic: t101,
    author_username: "ss_comcom_chair",
    raw: "Love these Reel templates, `@local_comms_porto`! Just verified the safe-zone margins for Instagram Reels UI overlays — your Oswald titles sit cleanly above the bottom caption bar. Adding a link to the ComCom starter kit!"
  )
end

# ---------------------------------------------------------------------------
# 6. IT COMMUNITY — community-it (id 20) & IT Community & Digital Tools (id 21)
#    Members: sir_pixelot, nb_demo_netherlands, local_comm_bologna, local_it_lyon
# ---------------------------------------------------------------------------
puts "\n--- 6. IT Community & Digital Tools ---"

t_it_hosting = ensure_topic(
  author_username: "local_comm_bologna",
  category_slug: "community-it",
  title: "Self-Hosting Section Tools Without Burning Out Your Webmaster: Docker vs Managed",
  tags: ["it-community", "rfc"],
  raw: <<~MD
    Ciao IT Community! :computer:

    Every two years a super enthusiastic local webmaster deploys 6 custom Docker containers on a bare VPS, graduates, and leaves the next volunteer staring at an expired SSL certificate at 11 PM. :scream:

    We put together a reality-check matrix at ESN Bologna to decide what should be **self-hosted** vs **managed / Satellite**:

    | Tool Need | Self-Hosted Option | Managed / ESN Option | Handover Risk |
    | :--- | :--- | :--- | :---: |
    | **Section Website** | Custom Next.js / WordPress | ESN Satellite | Low with Satellite |
    | **Event Registration** | Self-hosted Pretix | Pretix Hosted / Tally | Medium |
    | **Password Vault** | Vaultwarden | Bitwarden Teams (NGO discount) | **Critical** if self-hosted poorly |
    | **Link Shortener / QR** | Shlink | Built-in CMS redirects | Low |

    **What is your golden rule for keeping section infrastructure maintainable across board handovers?**

    [poll name=it_handover_rule type=multiple min=1 max=2 public=true]
    * Everything in Git + Docker Compose with a 1-page README
    * Prefer ESN-provided / managed SaaS wherever possible
    * Automated backups tested at least once per semester
    * Two-person bus factor (at least 2 volunteers have root/admin access)
    [/poll]
  MD
)

add_reply(
  topic: t_it_hosting,
  author_username: "local_it_lyon",
  raw: <<~MD
    **Two-person bus factor + managed password vault** every single time! Never self-host your password manager on the same VPS whose SSH keys are stored *inside* that password manager (ask me how I know... :joy:).

    For our small helper apps in Lyon, we keep a single `docker-compose.yml` in a private GitHub org repo with Dependabot enabled so the next webmaster can redeploy from scratch in 5 minutes.
  MD
)

add_reply(
  topic: t_it_hosting,
  author_username: "sir_pixelot",
  raw: <<~MD
    [quote="local_it_lyon, post:2, topic:#{t_it_hosting.id}"]
    Never self-host your password manager on the same VPS whose SSH keys are stored *inside* that password manager
    [/quote]

    Petition to engrave this on the official IT Committee coat of arms! :shield:

    Also a quick reminder: if your section builds an internal tool that authenticates volunteers, **hook it up to ESN Accounts OAuth 2.0** instead of maintaining a local user table. When someone leaves the board in Accounts, access revokes automatically — zero zombie admin accounts!
  MD
)

add_reply(
  topic: t_it_hosting,
  author_username: "nb_demo_netherlands",
  raw: <<~MD
    As a Treasurer who also moonlights in IT: please also document **every domain renewal and VPS invoice** on the section's finance calendar! Half of all "site down" emergencies are just a credit card that expired when the previous treasurer's mandate ended.
  MD
)

t_it_esncard = ensure_topic(
  author_username: "local_it_lyon",
  category_slug: "community-it",
  title: "ESNcard Validation & Registration Form Automation: Common Pitfalls Q&A",
  tags: ["it-community", "esncard", "bug-report"],
  raw: <<~MD
    Salut everyone! :ticket:

    We are wiring up our local event registration form so students can validate their **ESNcard number** before getting the member ticket price. Two quick questions for anyone who has already done this:

    1. Do you normalise whitespace and uppercase (`strip.upcase`) before calling the check endpoint? We noticed ~8% of students paste a trailing space from their confirmation email.
    2. How do you handle **brand-new cards** sold at the welcome desk 10 minutes before the student tries to register online (before they have activated the card on `esncard.org`)?

    ```ruby
    # Quick normalisation helper we use before validation
    def normalise_esncard(raw_code)
      raw_code.to_s.gsub(/\s+/, "").upcase
    end
    ```

    Any gotchas we should watch out for?
  MD
)

add_reply(
  topic: t_it_esncard,
  author_username: "sir_pixelot",
  raw: <<~MD
    Great questions, `@local_it_lyon`!

    1. **Yes, always strip all whitespace and uppercase** (some students also paste hyphens like `1234-5678`, so stripping non-alphanumeric characters cleanly avoids false negatives).
    2. For freshly sold cards: show a friendly inline hint — *"Just bought your card? Activate it at esncard.org first (takes 60 seconds), then click Verify again."* — and give your welcome desk volunteers a **1-click manual override** flag for edge cases so queues never stall.
  MD
)

add_reply(
  topic: t_it_esncard,
  author_username: "local_comm_bologna",
  raw: <<~MD
    Adding that 60-second activation hint with a direct link cut our support DMs by half! We also cache valid card checks for 15 minutes so students retrying a failed payment don't hammer the API.
  MD
)

# Standalone IT Community & Digital Tools (id 21)
t_it_oauth_test = ensure_topic(
  author_username: "sir_pixelot",
  category_slug: "it-community",
  title: "Testing ESN Accounts OAuth 2.0 on This Forum — Callback, Scopes & Role Mapping Notes",
  tags: ["esn-accounts", "ga-app", "rfc"],
  raw: <<~MD
    Hello IT Community! :key:

    We have configured this Discourse instance's `discourse-oauth2-basic` plugin to mirror the exact **ESN Accounts OAuth 2.0** flow used in `GA-app`:

    - **Authorise URL:** `https://accounts.esn.org/oauth/authorize`
    - **Token URL:** `https://accounts.esn.org/oauth/token`
    - **Userinfo Endpoint:** `https://accounts.esn.org/oauth/v2/userinfo`
    - **Scope:** `oauth2_access_to_profile_information`
    - **Callback URI:** `<forum-origin>/auth/oauth2_basic/callback`

    [details="Claim mapping verified against ESN Accounts /v2/userinfo"]
    | OAuth Claim | Discourse Field |
    | :--- | :--- |
    | `sub` | Unique external user ID |
    | `preferred_username` | Username suggestion |
    | `name` | Display full name |
    | `email` + `email_verified` | Primary email (auto-verified when true) |
    | `picture` | Profile avatar |
    [/details]

    Next step for production pilot: decide whether **community role sync** (e.g. mapping ESN Accounts roles to `national_boards`, `community_it`, etc.) should run via a lightweight webhook/cron sync or Discourse group invites. Thoughts?
  MD
)

add_reply(
  topic: t_it_oauth_test,
  author_username: "local_it_lyon",
  raw: <<~MD
    An automated nightly role sync against ESN Accounts (plus immediate sync on login) would be a dream — especially during July/August board transitions when 40+ National Boards change hands at once!
  MD
)

add_reply(
  topic: t_it_oauth_test,
  author_username: "nb_demo_netherlands",
  raw: <<~MD
    Agreed! And keeping `ga_chairing_team` able to grant temporary manual overrides for newly elected NRs whose Accounts role hasn't propagated yet avoids any pre-GA lockout drama.
  MD
)

# Follow-up on existing IT topic #100
if (t100 = Topic.find_by(id: 100, deleted_at: nil))
  add_reply(
    topic: t100,
    author_username: "local_comm_bologna",
    raw: "Just ran axe DevTools against our Bologna section site using your checklist — caught 4 low-contrast cyan buttons on white cards and fixed them to ESN Dark Blue `#2e3192` in 10 minutes. Thanks for sharing this!"
  )
end

# ---------------------------------------------------------------------------
# 7. BONUS GA NATIONAL BOARDS EXCHANGE — bringing Wave 2 NOs together
#    Category: national-boards-exchange (ga_chairing_team + national_boards)
# ---------------------------------------------------------------------------
puts "\n--- 7. Bonus GA National Boards Exchange ---"

t_ga_nordic_baltic = ensure_topic(
  author_username: "nb_demo_denmark",
  category_slug: "national-boards-exchange",
  title: "Cross-NO Collaboration: Sharing National Platform Agendas & Joint Training Slots",
  tags: ["between-ga", "recommendations"],
  raw: <<~MD
    Hej fellow National Boards! :handshake:

    Several of our smaller and mid-sized NOs run National Platforms on overlapping weekends, and we often end up inviting trainers or designing governance workshops completely from scratch.

    Would other NOs be interested in a **shared quarterly National Platform calendar** right here on the forum so neighbouring countries can:
    - Co-invite international trainers and split travel costs
    - Open 2–3 observer seats to neighbouring National Boards
    - Reuse workshop agendas (e.g. statutory compliance, fundraising, inclusive comms)

    [poll name=cross_no_np type=regular public=true]
    * Yes — we would love to open 2–3 observer seats & share agendas
    * Yes — mostly interested in co-inviting trainers
    * Maybe — depends on language (English vs national language NPs)
    [/poll]
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_norway",
  raw: <<~MD
    Big yes from ESN Norway! Splitting trainer travel across Nordic & Baltic NPs would easily cut our training budget by 30%, and our autumn NP is already run in English.
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_lithuania",
  raw: <<~MD
    Count ESN Lithuania in! Even when our statutory plenary is in Lithuanian, our parallel workshops and evening networking are in English — happy to host 2–3 observers from neighbouring NOs.
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_slovenia",
  raw: <<~MD
    Same in the Central/Adriatic region — `@nb_demo_croatia` and `@nb_demo_austria`, we are literally 2 hours apart by train! A shared thread here beats digging through 5 separate WhatsApp groups every semester.
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_croatia",
  raw: <<~MD
    100% on board from ESN Croatia! Let's pilot a joint **Board Handover + Treasurer Workshop** between Slovenia, Croatia, Austria, and Hungary next spring. :train:
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_romania",
  raw: <<~MD
    Love this initiative! ESN Romania and `@nb_demo_turkiye` could easily do the same for the South-East region — especially around Erasmus+ accreditation and large-event logistics.
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_turkiye",
  raw: <<~MD
    Count ESN Türkiye in! Having a structured space like this between GAs is honestly the biggest argument for moving beyond email lists — you can actually *build* cross-NO projects in public.
  MD
)

add_reply(
  topic: t_ga_nordic_baltic,
  author_username: "nb_demo_switzerland",
  raw: <<~MD
    ESN Switzerland is keen too — especially on sharing **non-EU / associated country mobility advocacy** notes alongside our regular NP agendas!
  MD
)

puts "\n=== Wave 3 complete! ==="
puts "Active users: #{User.where('id > 0').count}"
puts "Regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
puts "Regular posts: #{Post.joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }, deleted_at: nil, post_type: Post.types[:regular]).count}"
puts "Polls: #{Poll.count}"
puts "Wikis: #{Post.where(wiki: true, deleted_at: nil).count}"
ensure
  RateLimiter.enable
end
