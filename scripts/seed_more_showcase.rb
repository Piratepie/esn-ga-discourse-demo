# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Forum — Showcase Expansion (8 New NOs + 8 New Topics)
# Adds 8 additional fictional National Boards with custom avatars, 8 rich new
# showcase topics across all categories, plus new cross-country replies,
# Wiki edits, Event RSVPs, Policy acknowledgements, Solved answers, and polls.
# ==============================================================================

puts "==> Expanding ESN General Assembly Forum with 8 new NOs and 8 showcase topics..."

AVATAR_DIR = "/tmp/extra_avatars"
nb_group = Group.find_by!(name: "national_boards")
uf_no = UserField.find_by!(name: "National Organisation (NO)")
uf_role = UserField.find_by!(name: "National Board Role")
uf_pronouns = UserField.find_by!(name: "Preferred Pronouns")

admin_user = User.find_by!(username: "admin")
demo_be = User.find_by!(username: "nb_demo_belgium")
demo_es = User.find_by!(username: "nb_demo_spain")
demo_nl = User.find_by!(username: "nb_demo_netherlands")
demo_gr = User.find_by!(username: "nb_demo_greece")
demo_pl = User.find_by!(username: "nb_demo_poland")
demo_se = User.find_by!(username: "nb_demo_sweden")

cat_notices       = Category.find_by!(slug: "statutory-notices")
cat_proposals     = Category.find_by!(slug: "ga-proposals")
cat_consultations = Category.find_by!(slug: "consultations")
cat_logistics     = Category.find_by!(slug: "ga-logistics-qa")
cat_nb_exchange   = Category.find_by!(slug: "national-boards-exchange")

def upsert_nb_member(username:, name:, email:, group:, uf_no:, no_val:, uf_role:, role_val:, uf_pronouns:, pronouns_val:)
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

  avatar_path = File.join(AVATAR_DIR, "#{username}.png")
  if File.exist?(avatar_path)
    File.open(avatar_path, "rb") do |f|
      upload = UploadCreator.new(f, "#{username}.png", type: "avatar").create_for(u.id)
      if upload.persisted?
        u.create_user_avatar! unless u.user_avatar
        u.user_avatar.update!(custom_upload_id: upload.id)
        u.update!(uploaded_avatar_id: upload.id)
      end
    end
  end
  puts "  [user] @#{u.username} — #{u.name} (#{no_val})"
  u
end

def add_reply_if_missing(topic:, user:, marker:, raw:, reply_to: nil)
  existing = topic.posts.where("raw LIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(marker)}%").first
  return existing if existing

  opts = { topic_id: topic.id, raw: raw, skip_validations: true, skip_guardian: true }
  opts[:reply_to_post_number] = reply_to if reply_to
  p = PostCreator.create!(user, opts)
  puts "  [reply] Topic##{topic.id} post##{p.post_number} by @#{user.username}"
  p
end

def upsert_showcase_topic(title:, category:, user:, raw:, tags:, replies: [], wiki_first: false, tag_user:)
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

  topic.first_post.update!(wiki: true) if wiki_first && !topic.first_post.wiki?
  DiscourseTagging.tag_topic_by_names(topic, Guardian.new(tag_user), tags) if tags.any?

  posts = [topic.first_post]
  replies.each do |r|
    posts << add_reply_if_missing(topic: topic, user: r[:user], marker: r[:marker], raw: r[:raw], reply_to: r[:reply_to])
  end
  [topic, posts]
end

def safe_like(user, post)
  return unless post && user && post.user_id != user.id
  return if PostAction.exists?(user_id: user.id, post_id: post.id, post_action_type_id: PostActionType.types[:like])
  PostActionCreator.like(user, post)
rescue
  nil
end

def seed_poll_votes(post, votes_by_user_idx)
  poll = Poll.find_by(post_id: post.id)
  return unless poll
  opts = poll.poll_options.order(:id).to_a
  votes_by_user_idx.each do |u, idxs|
    Array(idxs).each do |idx|
      opt = opts[idx]
      next unless opt
      next if PollVote.exists?(poll_id: poll.id, poll_option_id: opt.id, user_id: u.id)
      PollVote.create!(poll_id: poll.id, poll_option_id: opt.id, user_id: u.id)
    end
  end
end

def seed_policy_accepts(post, users)
  return unless defined?(PostPolicy) && defined?(PolicyUser)
  pp = PostPolicy.find_by(post_id: post.id)
  return unless pp
  users.each do |u|
    pu = PolicyUser.find_or_initialize_by(post_policy_id: pp.id, user_id: u.id)
    pu.accepted_at ||= Time.zone.now
    pu.revoked_at = nil
    pu.version = pp.version
    pu.save!
  end
end

# ------------------------------------------------------------------------------
# 1. Create 8 Additional Fictional National Board Profiles + Avatars
# ------------------------------------------------------------------------------
puts "\n==> 1. Creating 8 new fictional National Board accounts..."
u_fr = upsert_nb_member(username: "nb_demo_france", name: "Camille Croissant-Dupont (Demo)", email: "nb.france@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN France", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_pt = upsert_nb_member(username: "nb_demo_portugal", name: "Tiago Pastel-de-Nata (Demo)", email: "nb.portugal@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Portugal", uf_role: uf_role, role_val: "President", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_cz = upsert_nb_member(username: "nb_demo_czechia", name: "Jakub Trdelník-Novák (Demo)", email: "nb.czechia@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Czech Republic", uf_role: uf_role, role_val: "Treasurer", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_fi = upsert_nb_member(username: "nb_demo_finland", name: "Aino Sauna-Korhonen (Demo)", email: "nb.finland@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Finland", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_at = upsert_nb_member(username: "nb_demo_austria", name: "Lukas Schnitzel-Berger (Demo)", email: "nb.austria@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Austria", uf_role: uf_role, role_val: "Vice President", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_ie = upsert_nb_member(username: "nb_demo_ireland", name: "Siobhán Shamrock-O'Kelly (Demo)", email: "nb.ireland@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Ireland", uf_role: uf_role, role_val: "Communication Manager", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_hu = upsert_nb_member(username: "nb_demo_hungary", name: "Bence Paprika-Kovács (Demo)", email: "nb.hungary@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Hungary", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_ee = upsert_nb_member(username: "nb_demo_estonia", name: "Kertu E-Residency (Demo)", email: "nb.estonia@localhost.test", group: nb_group, uf_no: uf_no, no_val: "ESN Estonia", uf_role: uf_role, role_val: "Digital & Governance Officer", uf_pronouns: uf_pronouns, pronouns_val: "they/them")

new_users = [u_fr, u_pt, u_cz, u_fi, u_at, u_ie, u_hu, u_ee]

# ------------------------------------------------------------------------------
# 2. Seed 8 Diverse Showcase Topics Across Every Category
# ------------------------------------------------------------------------------
puts "\n==> 2. Creating 8 rich showcase topics..."

# Topic 1: Statutory Notices — Voting-Weight Reference Date & Proxy Reminder (Policy + Local Dates)
t1, p1 = upsert_showcase_topic(
  title: "Spring GA 2027: Voting-Weight Reference Date & Proxy Notification Reminder",
  category: cat_notices,
  user: admin_user,
  tags: %w[ga-spring-2027 action-required memo],
  tag_user: admin_user,
  raw: <<~MD,
    Dear National Boards,

    Ahead of **Spring General Assembly 2027**, please note the statutory milestones for voting weights, Voting Delegate designations, and written proxies (*Statutes_ESN_July2026.pdf*, Articles 34.1, 38.3, and 38.4, pp. 21, 25):

    - **Voting-Weight Reference Date (30 calendar days before GA):** [date=2027-03-23 timezone="Europe/Brussels"] *(or 15 days before GA if pre-meeting electronic voting under Article 38.13 applies)*
    - **NO Voting-Weight Document Published (7 calendar days before GA):** [date=2027-04-15 timezone="Europe/Brussels"] *(published jointly by the GA CT and IB, totalling 100%)*
    - **Written Voting Delegate & Proxy Notifications:** Must be signed by your NO's legal representative and received by `@ga_chairing_team` before plenary opens (maximum **two (2)** written proxies per eligible holder; IB, AB, AC, and GA CT members cannot hold proxies).

    [policy groups="national_boards" accept="Confirm Voting Delegate Plan" revoke="Undo" reminder="weekly"]
    Our National Board has noted the voting-weight reference date and will submit our signed Voting Delegate notification before Day 1.
    [/policy]
  MD
  replies: [
    { user: u_ee, marker: "Estonian digital ID", raw: "Confirmed from ESN Estonia! :white_check_mark: We will submit our Voting Delegate letter signed via **Estonian digital ID** (qualified eIDAS signature) two weeks ahead of the deadline." },
    { user: u_fr, marker: "section count updates", raw: "Quick check for `@ga_chairing_team`: if a Candidate Section becomes a full Section before the 30-day reference date, does that automatically reflect in the **section count updates** used for the voting-weight calculation?" },
    { user: admin_user, marker: "snapshot on the reference date", raw: "Yes, @nb_demo_france! Voting weights reflect the official membership **snapshot on the reference date** (*Statutes* Art. 38.3, p. 25), and the GA CT publishes the full 100% breakdown jointly with the IB at least 7 calendar days before Day 1." }
  ]
)
seed_policy_accepts(p1[0], [demo_be, demo_es, demo_nl, demo_gr, u_fr, u_pt, u_cz, u_fi, u_ee])
[u_fr, u_at, u_hu].each { |u| safe_like(u, p1[3]) }

# Topic 2: GA Proposals — Collaborative Rail Discount Guide (Wiki + Table + Details + Poll)
t2, p2 = upsert_showcase_topic(
  title: "Draft Motion: Shared European Rail & Green Travel Guide for GA Delegates",
  category: cat_proposals,
  user: u_fr,
  tags: %w[guidelines travel-fund ga-spring-2027 draft],
  wiki_first: true,
  tag_user: admin_user,
  raw: <<~MD,
    **Proposing National Organisation (NO):** ESN France *(Collaborative Wiki — feel free to add your country's rail tips!)*
    **Document Type:** Guidelines (*Taxonomy of Documents in ESN*, p. 5)

    ### Summary
    Many National Boards want to travel to General Assemblies by train, but booking cross-border night trains or group fares 90+ days in advance is tricky when registration closes at 90 days (*Events Policy.pdf*, pp. 11–12). We propose maintaining a shared, country-by-country **GA Green Rail Guide** on ESN Wiki!

    | Corridor | Typical Advance Fare (90d+) | Booking Window | Best Tip |
    |---|---|---|---|
    | Paris / Brussels → Central Europe | 49–89 EUR | 120–180 days | Book Eurostar/ICE early via DB Sparpreis |
    | Vienna / Prague → Northern Europe | 59–110 EUR | 180 days | Nightjet sleeper cabins sell out fast^[Always check ÖBB Nightjet at 180 days!] |
    | Budapest → Western Europe | 45–85 EUR | 90 days | MÁV international tickets open 90 days out |

    [details="Draft Rail Guide Checklist for Every Host OC"]
    - Publish nearest main railway station + local transit time in the 120-day Convening Packet.
    - Note luggage storage options for delegates arriving by morning night train.
    - Coordinate group arrival windows so eco-travellers are not penalised on Day 1 check-in.
    [/details]

    ### Informal Temperature Check *(Non-Binding)*
    [poll name=rail_guide_poll type=multiple min=1 max=2 results=always chartType=bar]
    # Which green-travel resources would help your National Board most ahead of Spring GA 2027?
    * Country-by-country booking window cheat sheet
    * Shared group-ticket coordination thread per GA
    * Earlier host-city railway & night-train info from the OC
    * Practical tips on combining Interrail with Travel Fund claims
    [/poll]
  MD
  replies: [
    { user: u_at, marker: "ÖBB Nightjet", raw: "ESN Austria is 100% behind this! :train: One huge tip from Vienna: **ÖBB Nightjet** sleeper beds are often cheaper than a last-minute flight *plus* a hotel night, and delegates arrive rested for Friday plenary." },
    { user: u_hu, marker: "MÁV booking window", raw: "Added a note for Central Europe too — the **MÁV booking window** can be quirky for cross-border sleeper cars, so having one shared Wiki guide linked from this forum would save new Treasurers hours every year!" },
    { user: u_pt, marker: "Iberian cross-border", raw: "Love this initiative from ESN Portugal! Just a gentle reminder from the Atlantic coast: **Iberian cross-border** rail connections are still limited, so let's keep the guide encouraging and practical alongside our Two-Pillar Travel Fund compromise in `/t/29`! :sunny:" }
  ]
)
seed_poll_votes(p2[0], { u_fr => [0, 2], u_at => [0, 1], u_hu => [0, 3], u_pt => [2, 3], u_cz => [0, 1], demo_nl => [0, 2], demo_be => [1, 2], u_fi => [2], u_ee => [0, 3], demo_es => [1, 2], u_ie => [2, 3] })
[u_fr, u_hu, demo_nl].each { |u| safe_like(u, p2[1]) }
[u_fr, demo_gr, demo_es].each { |u| safe_like(u, p2[3]) }

# Topic 3: GA Proposals — Statutory Elections Q&A Preparation (Spoiler + Checklist)
t3, p3 = upsert_showcase_topic(
  title: "Candidacy Q&A Best Practices: Helping National Boards Evaluate Statutory Candidates Fairly",
  category: cat_proposals,
  user: u_ee,
  tags: %w[elections ga-spring-2027 recommendations],
  tag_user: admin_user,
  raw: <<~MD,
    Ahead of Spring GA 2027 statutory elections (IB, GA CT, AC, and AB — vacancy notice at 90 days, applications at 35 days under *Statutes_ESN_July2026.pdf*, Articles 42.1 and 42.3, p. 28), ESN Estonia would love to collect peer advice on how National Boards prepare thoughtful, fair candidate questions!

    - [x] Read full written applications before opening plenary Q&A.
    - [x] Coordinate overlapping NO questions in advance so plenary time isn't spent repeating the same prompt.
    - [ ] Publish a short, voluntary **Candidate Question Bank** thread right after the 35-day candidacy deadline.

    [spoiler]Confession from last Spring GA: our National Board accidentally prepared 14 questions for the Treasurer candidates and zero for the Audit Commission until 23:45 the night before! :sweat_smile:[/spoiler]
  MD
  replies: [
    { user: u_fi, marker: "equal time for every role", raw: "That spoiler hits way too close to home! :joy: Having a shared pre-GA question thread here would help smaller NOs make sure **equal time for every role** (including GA CT, AC, and AB, not only IB) gets real attention." },
    { user: u_ie, marker: "plain-language questions", raw: "Big plus from ESN Ireland: writing **plain-language questions** in advance also makes plenary Q&A much more accessible for candidates speaking English as a second language (*ESN Inclusive Communication Manual*, p. 29)." },
    { user: demo_be, marker: "secret ballot reminder", raw: "Also a helpful **secret ballot reminder** for newer NOs: all votes on individuals are strictly secret (*Statutes*, Art. 38.6, p. 25), and candidates must submit their >50% Section support letter before voting starts (*Art. 42.4*, p. 28)." }
  ]
)
[u_ee, u_ie, demo_be, u_pt].each { |u| safe_like(u, p3[1]) }

# Topic 4: Consultations — Sustainable Plenary Schedules (Number Rating Poll + Event + Details)
t4, p4 = upsert_showcase_topic(
  title: "Consultation: Making 3-Day GA Plenary Schedules More Sustainable for Volunteer Well-Being",
  category: cat_consultations,
  user: u_fi,
  tags: %w[consultation ga-spring-2027 recommendations],
  tag_user: admin_user,
  raw: <<~MD,
    Dear fellow National Boards,

    Three full days of plenary sessions (Friday, Saturday, and Sunday) are inspiring, but by Sunday afternoon everyone's decision fatigue is real! Before the GA CT finalises the Spring GA 2027 agenda layout, ESN Finland would like to gather honest NO feedback on pacing, breaks, and evening socials.

    [details="Sample Balanced Plenary Pacing Idea"]
    - **Morning blocks (90 min max):** High-stakes statutory votes and elections while energy is highest.
    - **15-minute movement/coffee breaks** between every block (no silent 3-hour marathons).
    - **Quiet recharge zone** open continuously near the plenary hall.
    [/details]

    [event start="2027-02-11 18:30" end="2027-02-11 19:30" timezone="Europe/Helsinki" name="NOs Peer Workshop: Sustainable GA Schedules & Volunteer Care" status="public"]
    [/event]

    ### Quick Energy-Level Check *(Non-Binding, 1 = Exhausted, 5 = Energised)*
    [poll name=sunday_energy_poll type=number min=1 max=5 results=always]
    # Honestly, how sharp do you still feel during Sunday afternoon voting blocks at a physical GA?
    [/poll]
  MD
  replies: [
    { user: u_pt, marker: "front-loading statutory votes", raw: "Rated a very honest **2** on Sunday afternoon! :coffee: **Front-loading statutory votes** to Friday afternoon and Saturday morning while leaving workshops and inspiration sessions for Sunday afternoon would be a huge win." },
    { user: u_cz, marker: "early co-drafting here", raw: "Honestly, the single biggest energy saver is **early co-drafting here** on the forum! Every hour saved on live floor wordsmithing is an hour saved from midnight plenary extensions." },
    { user: demo_se, marker: "fika-sized breaks", raw: "ESN Sweden enthusiastically endorses mandatory **fika-sized breaks** every 90 minutes! :croissant: RSVPed for the February peer call!" }
  ]
)
seed_poll_votes(p4[0], { u_fi => 1, u_pt => 1, u_cz => 2, demo_se => 1, u_ie => 2, u_at => 2, u_fr => 1, demo_gr => 0, u_hu => 1, u_ee => 2 })
[u_fi, u_pt, demo_be, u_at].each { |u| safe_like(u, p4[2]) }

# Topic 5: GA Logistics Q&A — Support Letters Limit (Solved!)
t5, p5 = upsert_showcase_topic(
  title: "How Many Candidates Can Our NO Support with a Letter of Support per Election?",
  category: cat_logistics,
  user: u_pt,
  tags: %w[elections ga-spring-2027],
  tag_user: admin_user,
  raw: <<~MD,
    **National Organisation (NO):** ESN Portugal
    **Topic Area:** Elections & Support Letters

    ### Question
    We have three fantastic volunteers from ESN Portugal considering running for different statutory bodies (IB, GA CT, and AC) at Spring GA 2027. How many letters of support is our NO allowed to issue, and what percentage of our Sections must sign each letter?
  MD
  replies: [
    {
      user: admin_user,
      marker: "more than 50%",
      raw: <<~MD
        Great question, @nb_demo_portugal! Under *Statutes_ESN_July2026.pdf* (Articles 42.4 and 42.5, p. 28 — applied to GA CT, AC, and AB via Articles 51.1, 54.1, and 59.1):

        1. **Signature threshold:** Each candidate's letter of support must be signed by **more than 50%** of the Sections in their NO of origin (or Section members for One-section NOs) and handed in to the GA CT **before the voting procedure starts** (*Art. 42.4*).
        2. **Cap per NO:** Each NO may support **no more than two (2) candidates "per election"** (*Art. 42.5*). Note that if there is any ambiguity about whether "per election" means per statutory body or across the entire GA election block, the **Arbitration Board** holds binding interpretation authority under *Statutes* Article 68.8 (p. 41).

        Marking this as **Solved** so other NOs preparing Spring GA candidacies can find it quickly!
      MD
    },
    { user: u_pt, marker: "check early with our Sections", raw: "Super helpful — thank you `@ga_chairing_team`! We will **check early with our Sections** and reach out to the Arbitration Board if all three decide to submit applications." }
  ]
)
if defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!) && p5[1]
  DiscourseSolved.accept_answer!(p5[1], admin_user)
end
[u_pt, u_ie, u_fr, u_cz].each { |u| safe_like(u, p5[1]) }

# Topic 6: GA Logistics Q&A — Car Mileage & Reimbursement Proofs (Solved!)
t6, p6 = upsert_showcase_topic(
  title: "Car Mileage vs. Train Receipts on reimbursement.esn.org — What Proof Is Needed?",
  category: cat_logistics,
  user: u_cz,
  tags: %w[travel-fund ga-spring-2027],
  tag_user: admin_user,
  raw: <<~MD,
    **National Organisation (NO):** ESN Czech Republic
    **Topic Area:** Reimbursement

    ### Question
    Two of our delegates are carpooling across Central Europe to the GA. How does car mileage work under ESN's Reimbursement Rules, and do we still need to post paper originals to Brussels?
  MD
  replies: [
    {
      user: admin_user,
      marker: "0.20 EUR/km",
      raw: <<~MD
        Here is the exact checklist from *Financial/Reimbursement rules.pdf* (pp. 1–7):

        - **Car travel rate:** Reimbursed at **`0.20 EUR/km`** — attach a screenshot of the **map and route** showing exact distance (*pp. 1–4*).
        - **Single combined claim:** Submit **one (1) claim per person per event** via `reimbursement.esn.org` (logged in with your ESN Account) within **14 days** after the GA, combining all receipts/invoices/boarding passes.
        - **Digital vs. Postal signed form:** After validation (within 14 days), download and sign the PDF. You can **upload the signed scan digitally within 7 days** (keeping originals until paid) — you only need to post paper originals to Brussels HQ (within 14 days) if you do not upload digitally (*pp. 1–2, 5–6*).
        - **Payout:** Processed within **20 days** of receiving complete documents (*p. 7*).
      MD
    },
    { user: u_cz, marker: "7-day digital scan option", raw: "The **7-day digital scan option** saves us international postage! Thanks a lot!" }
  ]
)
if defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!) && p6[1]
  DiscourseSolved.accept_answer!(p6[1], admin_user)
end
[u_cz, u_at, u_hu, demo_nl].each { |u| safe_like(u, p6[1]) }

# Topic 7: National Boards Exchange — Onboarding Local Section Presidents
t7, p7 = upsert_showcase_topic(
  title: "Show & Tell: How Does Your National Board Onboard Brand-New Local Section Presidents?",
  category: cat_nb_exchange,
  user: u_ie,
  tags: %w[between-ga recommendations],
  tag_user: admin_user,
  raw: <<~MD,
    Hey fellow National Boards! :wave:

    In ESN Ireland we are redesigning our summer onboarding for newly elected Local Section Presidents and would love to steal your best ideas!

    [details="What ESN Ireland Currently Runs (2-Day Bootcamp)"]
    - Day 1: ESN Values, Causes, Code of Conduct at local level (*Code of Conduct.pdf*, Art. 5.4), and healthy team leadership.
    - Day 2: ESN Accounts, Visual Identity basics, university relations, and peer buddy matching with an experienced President.
    [/details]

    What is **one thing** your National Board did during Section President onboarding that actually stuck?
  MD
  replies: [
    { user: u_fr, marker: "peer-mentoring pairs", raw: "In ESN France, matching every new Section President into **peer-mentoring pairs** with a veteran President from a *different* region worked wonders — people ask much more honest questions when it's not their direct neighbour!" },
    { user: u_hu, marker: "30-minute Finance & Legal clinic", raw: "Our biggest hit in ESN Hungary was a **30-minute Finance & Legal clinic** in week 2 covering bank signatories and local statute updates — zero slides, just live Q&A!" },
    { user: u_at, marker: "one-page ESN Acronym Cheat Sheet", raw: "Never underestimate handing every new Local President a **one-page ESN Acronym Cheat Sheet** on Day 1! Half of onboarding stress is just decoding NB, NA, GA, RP, EGM, and VIM. :bulb:" },
    { user: u_ie, marker: "stealing the peer-mentoring pairs", raw: "Definitely **stealing the peer-mentoring pairs** and the live Finance clinic — thank you all! :tada:" }
  ]
)
[u_ie, u_hu, u_at, demo_es].each { |u| safe_like(u, p7[1]) }
[u_ie, u_fr, demo_pl].each { |u| safe_like(u, p7[3]) }

# Topic 8: National Boards Exchange — Online Coffee & Strategy Exchange (Event RSVP)
t8, p8 = upsert_showcase_topic(
  title: "[Open Invitation] Central & Northern European NBs Coffee & Strategy Exchange",
  category: cat_nb_exchange,
  user: u_hu,
  tags: %w[between-ga],
  tag_user: admin_user,
  raw: <<~MD,
    Szia National Boards! :coffee:

    ESN Hungary is hosting a relaxed, 60-minute online **Coffee & Strategy Exchange** for any National Board (not only Central/Northern Europe — everyone is warmly welcome!) to swap notes on Spring semester recruitment and pre-GA priorities.

    [event start="2027-01-28 19:00" end="2027-01-28 20:00" timezone="Europe/Budapest" name="NB Peer Coffee & Strategy Exchange" status="public"]
    [/event]

    Click **Going** above to RSVP and drop any topic you would like on the informal agenda below!
  MD
  replies: [
    { user: u_at, marker: "Count ESN Austria in", raw: "**Count ESN Austria in!** Would love to hear how other NOs handle university grant applications this semester." },
    { user: u_cz, marker: "bringing virtual trdelník", raw: "ESN Czech Republic is in — **bringing virtual trdelník** and our Spring recruitment timeline! :tada:" },
    { user: u_fi, marker: "joining from Helsinki", raw: "**Joining from Helsinki** with a big mug of coffee! Great initiative, @nb_demo_hungary." }
  ]
)
[u_at, u_cz, u_fi, demo_pl].each { |u| safe_like(u, p8[0]) }

# ------------------------------------------------------------------------------
# 3. Sprinkle Extra Pan-European Replies into Existing Flagship Threads (#18, #29, #33)
# ------------------------------------------------------------------------------
puts "\n==> 3. Adding extra pan-European voices to existing flagship threads..."
if (t18 = Topic.find_by(id: 18))
  add_reply_if_missing(topic: t18, user: u_fr, marker: "ESN France is happy to co-sponsor", raw: "Catching up on all five revisions of Post #5 in under two minutes — **ESN France is happy to co-sponsor** the lean `7.3.10` + companion Guideline package! :clap:")
end
if (t29 = Topic.find_by(id: 29))
  add_reply_if_missing(topic: t29, user: u_fi, marker: "Nordic winter flight reality", raw: "From ESN Finland's perspective, the Two-Pillar Compromise respects the **Nordic winter flight reality** while rewarding green rail wherever practical. Count us in as a supporter! :train: :airplane:")
end
if (t33 = Topic.find_by(id: 33))
  add_reply_if_missing(topic: t33, user: u_ee, marker: "weekly email digest", raw: "ESN Estonia's verdict: the **weekly email digest** + searchable archive combo solves 90% of mailing-list fatigue while keeping busy volunteers in the loop! :rocket:")
end

puts "\n==> Showcase expansion complete!"
puts "    Total active users: #{User.where('id > 0').count}"
puts "    Total regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
puts "    Total regular posts: #{Post.where(deleted_at: nil).joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }).count}"


# ==============================================================================
# 4. Expand ESN International Bodies, Support Structures & Local Community Users
# ==============================================================================
puts "\n==> 4. Creating ESN International bodies, Support Structures & Local Community users..."

ga_ct_group = Group.find_by!(name: "ga_chairing_team")
ib_group    = Group.find_by!(name: "international_board")
ac_group    = Group.find_by!(name: "audit_commission")
ab_group    = Group.find_by!(name: "arbitration_board")

ss_group = Group.find_or_initialize_by(name: "support_structures")
ss_group.assign_attributes(
  full_name: "ESN International Support Structures",
  title: "Support Structure",
  bio_raw: "International Committees (ComCom, FICO, ICE), Regional Support Team (RST), Community Managers (CM), and Membership Team Coordinator (Support Structures Policy).",
  visibility_level: Group.visibility_levels[:logged_on_users],
  members_visibility_level: Group.visibility_levels[:logged_on_users],
  mentionable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  primary_group: true,
  grant_trust_level: 2
)
ss_group.save!

local_comm_group = Group.find_or_initialize_by(name: "esn_communities")
local_comm_group.assign_attributes(
  full_name: "ESN Communities (Local & National Volunteers)",
  title: "ESN Community Member",
  bio_raw: "Local section and portfolio volunteers participating in ESN Communities spaces. Does NOT grant access to General Assembly or National Boards statutory categories.",
  visibility_level: Group.visibility_levels[:logged_on_users],
  members_visibility_level: Group.visibility_levels[:logged_on_users],
  mentionable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  primary_group: true,
  grant_trust_level: 1
)
local_comm_group.save!

# ESN International personas
u_ib_pres  = upsert_nb_member(username: "ib_president", name: "Elena Starlight (Demo)", email: "ib.president@localhost.test", group: ib_group, uf_no: uf_no, no_val: "ESN International (IB)", uf_role: uf_role, role_val: "President", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ib_treas = upsert_nb_member(username: "ib_treasurer", name: "Mateo Ledger-Vance (Demo)", email: "ib.treasurer@localhost.test", group: ib_group, uf_no: uf_no, no_val: "ESN International (IB)", uf_role: uf_role, role_val: "Treasurer", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_ib_comms = upsert_nb_member(username: "ib_comms", name: "Nora Megaphone (Demo)", email: "ib.comms@localhost.test", group: ib_group, uf_no: uf_no, no_val: "ESN International (IB)", uf_role: uf_role, role_val: "Communication Manager", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ib_vpd   = upsert_nb_member(username: "ib_vp_dev", name: "Jonas Growth-Spark (Demo)", email: "ib.vpd@localhost.test", group: ib_group, uf_no: uf_no, no_val: "ESN International (IB)", uf_role: uf_role, role_val: "Vice President for Development", uf_pronouns: uf_pronouns, pronouns_val: "he/him")

u_ga_admin = upsert_nb_member(username: "ga_administrator", name: "Sofía Quorum-Bridge (Demo)", email: "ga.admin@localhost.test", group: ga_ct_group, uf_no: uf_no, no_val: "ESN International (GA CT)", uf_role: uf_role, role_val: "GA Administrator", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ga_sec   = upsert_nb_member(username: "ga_secretary", name: "Liam Minute-Keeper (Demo)", email: "ga.secretary@localhost.test", group: ga_ct_group, uf_no: uf_no, no_val: "ESN International (GA CT)", uf_role: uf_role, role_val: "GA Secretary", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_ga_admin.update!(moderator: true)
u_ga_sec.update!(moderator: true)

u_ac_main  = upsert_nb_member(username: "ac_main_auditor", name: "Clara Checksum (Demo)", email: "ac.main@localhost.test", group: ac_group, uf_no: uf_no, no_val: "ESN International (AC)", uf_role: uf_role, role_val: "Main Auditor", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ac_proc  = upsert_nb_member(username: "ac_procedural", name: "Henrik Bylaw-Watch (Demo)", email: "ac.procedural@localhost.test", group: ac_group, uf_no: uf_no, no_val: "ESN International (AC)", uf_role: uf_role, role_val: "Procedural Auditor", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_ab_main  = upsert_nb_member(username: "ab_main_arbitrator", name: "Daria Fair-Scale (Demo)", email: "ab.main@localhost.test", group: ab_group, uf_no: uf_no, no_val: "ESN International (AB)", uf_role: uf_role, role_val: "Main Arbitrator", uf_pronouns: uf_pronouns, pronouns_val: "she/her")

u_comcom   = upsert_nb_member(username: "ss_comcom_chair", name: "Léo Palette-Master (Demo)", email: "ss.comcom@localhost.test", group: ss_group, uf_no: uf_no, no_val: "ESN International (ComCom)", uf_role: uf_role, role_val: "Communication Committee Chair", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_fico     = upsert_nb_member(username: "ss_fico_chair", name: "Maja Grant-Wizard (Demo)", email: "ss.fico@localhost.test", group: ss_group, uf_no: uf_no, no_val: "ESN International (FICO)", uf_role: uf_role, role_val: "Finance Committee Chair", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_rst      = upsert_nb_member(username: "ss_rst_coord", name: "David Region-Bridge (Demo)", email: "ss.rst@localhost.test", group: ss_group, uf_no: uf_no, no_val: "ESN International (RST)", uf_role: uf_role, role_val: "Regional Coordinator", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_edu_cm   = upsert_nb_member(username: "ss_edu_cm", name: "Sara Campus-Voice (Demo)", email: "ss.educm@localhost.test", group: ss_group, uf_no: uf_no, no_val: "ESN International (Education)", uf_role: uf_role, role_val: "Education Community Manager", uf_pronouns: uf_pronouns, pronouns_val: "she/her")

# Local Section Community-Only Members (STRICTLY isolated from GA categories!)
u_loc_es = upsert_nb_member(username: "local_comm_madrid", name: "Lucía Tapas-Erasmus (Local Demo)", email: "local.madrid@localhost.test", group: local_comm_group, uf_no: uf_no, no_val: "ESN Madrid (Local Section)", uf_role: uf_role, role_val: "Local Education Coordinator", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_loc_pl = upsert_nb_member(username: "local_comm_krakow", name: "Kacper Wawel-Design (Local Demo)", email: "local.krakow@localhost.test", group: local_comm_group, uf_no: uf_no, no_val: "ESN Krakow (Local Section)", uf_role: uf_role, role_val: "Local Communication Manager", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_loc_nl = upsert_nb_member(username: "local_comm_utrecht", name: "Lotte Canal-Care (Local Demo)", email: "local.utrecht@localhost.test", group: local_comm_group, uf_no: uf_no, no_val: "ESN Utrecht (Local Section)", uf_role: uf_role, role_val: "Local Inclusion Officer", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_loc_it = upsert_nb_member(username: "local_comm_bologna", name: "Lorenzo Tortellini-Web (Local Demo)", email: "local.bologna@localhost.test", group: local_comm_group, uf_no: uf_no, no_val: "ESN Bologna (Local Section)", uf_role: uf_role, role_val: "Local Webmaster", uf_pronouns: uf_pronouns, pronouns_val: "he/him")

# Configure ESN Communities category (preserve any existing community_* subcategory permissions!)
FULL = CategoryGroup.permission_types[:full]
cat_comm = Category.find_by(slug: "esn-communities") || Category.new(slug: "esn-communities", user: admin_user)
cat_comm.name = "ESN Communities"
cat_comm.color = "00AEEF"
cat_comm.text_color = "000000"
cat_comm.position = 8
existing_perms = cat_comm.category_groups.includes(:group).each_with_object({}) do |cg, h|
  h[cg.group.name] = cg.permission_type if cg.group
end
merged_perms = existing_perms.merge({
  "ga_chairing_team" => FULL,
  "national_boards" => FULL,
  "international_board" => FULL,
  "support_structures" => FULL,
  "esn_communities" => FULL
})
cat_comm.set_permissions(merged_perms)
cat_comm.save!
# Also add our 4 local community members to matching ESN community groups if present
{
  u_loc_es => "community_education",
  u_loc_pl => "community_comms",
  u_loc_nl => "community_hrn",
  u_loc_it => "community_it",
  u_edu_cm => "community_education",
  u_comcom => "community_comms",
  u_fico   => "community_bfc"
}.each do |usr, gname|
  if (cg = Group.find_by(name: gname))
    cg.add(usr) unless cg.users.include?(usr)
  end
end
puts "  [category] Configured 'ESN Communities' (id=#{cat_comm.id}) for local + support structure + NB + IB access"

# Seed 3 vibrant Community-level threads showcasing local + Support Structure collaboration!
upsert_showcase_topic(
  title: "Education Community: Sharing Erasmus+ Welcome Survey Templates for Local Sections",
  category: cat_comm,
  user: u_edu_cm,
  tags: %w[between-ga guidelines],
  tag_user: admin_user,
  raw: <<~MD,
    Hello Education Community! :mortar_board:

    As the new semester approaches, we are compiling a shared folder of short, accessible **Erasmus+ Student Welcome Surveys** so local sections don't have to reinvent the wheel each autumn and spring. Drop your section's best 3 questions below!
  MD
  replies: [
    { user: u_loc_es, marker: "housing scam warning", raw: "From **ESN Madrid** (local level!): adding one quick question on arrival housing difficulties helped us spot a **housing scam warning** early and flag it to our university International Relations Office within 48 hours!" },
    { user: u_loc_nl, marker: "accessibility needs upfront", raw: "At **ESN Utrecht**, asking about **accessibility needs upfront** (dietary, mobility, quiet spaces) in our Welcome Week form doubled participation from students with disabilities! :green_heart:" },
    { user: u_edu_cm, marker: "adding both to the Education Community toolkit", raw: "Brilliant examples from @local_comm_madrid and @local_comm_utrecht — **adding both to the Education Community toolkit** on ESN Wiki!" }
  ]
)

upsert_showcase_topic(
  title: "ComCom VIM Clinic: Quick Visual Identity & Inclusive Design Tips for Local Sections",
  category: cat_comm,
  user: u_comcom,
  tags: %w[guidelines between-ga],
  tag_user: admin_user,
  raw: <<~MD,
    Hey local Communication Managers! :art:

    Welcome to our open **ComCom Visual Identity Manual (VIM) Clinic**. If you are unsure about logo safe zones (*VIM*, p. 10), colour contrast for Instagram graphics (*ESN Inclusive Communication Manual*, pp. 24–25), or when the standalone ESN Star can be used (*VIM*, p. 7), ask right here!
  MD
  replies: [
    { user: u_loc_pl, marker: "white text on ESN Cyan", raw: "Quick question from **ESN Krakow**: can we put **white text on ESN Cyan** (`#00aeef`) for small event-schedule text on posters?" },
    { user: u_comcom, marker: "ESN Dark Blue", raw: "Great catch, @local_comm_krakow! White on ESN Cyan (`#00aeef`) only reaches ~2.58:1 contrast, which fails the 4.5:1 WCAG AA threshold (*Inclusive Communication Manual*, pp. 24–25). Switch to **black text on ESN Cyan** (~8.1:1) or **white text on ESN Dark Blue (`#2e3192`)** (~11.15:1) for crystal-clear legibility!" },
    { user: u_ib_comms, marker: "alt-text under 125 characters", raw: "Seconding @ss_comcom_chair! And don't forget concise **alt-text under 125 characters** whenever you post event graphics on social media (*Inclusive Communication Manual*, p. 22). :clap:" }
  ]
)

upsert_showcase_topic(
  title: "FICO & RST Corner: Fundraising and Regional Platform Prep Q&A",
  category: cat_comm,
  user: u_fico,
  tags: %w[between-ga recommendations],
  tag_user: admin_user,
  raw: <<~MD,
    Hello local Treasurers, Section Boards, and Regional Platform teams! :bulb:

    Whether you are writing your first local municipality grant or preparing for your autumn **Regional Platform (RP)**, FICO (`@ss_fico_chair`) and the Regional Support Team (`@ss_rst_coord`) are here to help answer practical questions.
  MD
  replies: [
    { user: u_loc_it, marker: "ESNcard local partner pitch", raw: "From **ESN Bologna**: does FICO have a 1-page **ESNcard local partner pitch** template we can adapt for university bookshops and local bike-sharing?" },
    { user: u_fico, marker: "FICO Fundraising Guide", raw: "Yes! Check the **FICO Fundraising Guide** on ESN Wiki (linked in the GA OC call too) — Section 3 has an editable local-partner pitch deck!" },
    { user: u_rst, marker: "Regional Platform workshop", raw: "And we are running a live **Regional Platform workshop** on local sponsorships this autumn — feel free to suggest topics here!" }
  ]
)

# Add the requested Admin/Demo Guide on Role-Based Views, Email Digests & Mobile App in Governance Reference
cat_ref = Category.find_by!(slug: "governance-reference")
upsert_showcase_topic(
  title: "Guide: Role-Based Permissions, Email Digests & Mobile Access",
  category: cat_ref,
  user: u_ga_admin,
  tags: %w[handbook guidelines],
  tag_user: admin_user,
  raw: <<~MD,
    This quick guide explains how the **ESN General Assembly Forum** separates access cleanly across ESN's three organisational levels while keeping busy volunteers connected by email or mobile.

    ## 1. Role-Based Visibility Presets (Try Switching Accounts in This Demo!)
    | Organisational Level | Demo Account to Test | What They Can See |
    |---|---|---|
    | **Local Section (Community Member)** | `@local_comm_madrid` | **ONLY `ESN Communities`** (completely walled off from all GA & National Board statutory categories). |
    | **National Board / NO Delegate** | `@nb_demo_belgium` | All **6 GA & National Board categories** + **`ESN Communities`** (private GA CT workspace stays hidden). |
    | **ESN International Support Structures** | `@ss_comcom_chair`, `@ss_fico_chair`, `@ss_edu_cm`, `@ss_rst_coord` | **`ESN Communities`** (and can be granted scoped access to specific consultation categories when needed). |
    | **Statutory Bodies (IB / AC / AB)** | `@ib_president`, `@ac_main_auditor`, `@ab_main_arbitrator` | Dedicated statutory groups ready for scoped oversight/read-only permissions as decided by the GA. |
    | **GA Chairing Team (Admins / Mods)** | `@admin`, `@ga_administrator`, `@ga_secretary` | Full moderation, Policy tracking, Staff Assignment, Wiki controls, and the private **GA Chairing Team** workspace. |

    ## 2. Email Digests & Reply-by-Email (For Volunteers Who Prefer Email)
    Every user can tune their email cadence under **Preferences → Emails**:
    - Enable **Activity Summary (Weekly Digest)** so busy National Board members get one tidy summary email of top discussions without inbox clutter.
    - Enable **Watching** on **Statutory Notices & Announcements** to receive instant email alerts whenever the GA CT posts a convening notice or agenda.

    ## 3. Mobile Access (Discourse Hub & Responsive PWA)
    - The forum is fully mobile-responsive out of the box (high-contrast touch targets, readable `Lato` font scaling, ESN Star home-screen icon).
    - Delegates can install it directly as a **Progressive Web App (PWA)** or connect via the official free **Discourse Hub** app on iOS and Android for push notifications.
  MD
)

# Add Audit Commission & Arbitration Board statutory reflections on existing GA threads (#32 & #25)
if (t32 = Topic.find_by(id: 32))
  add_reply_if_missing(topic: t32, user: u_ac_proc, marker: "Audit Commission procedural verification", raw: "Helpful **Audit Commission procedural verification** note (*Statutes* Art. 37.7, p. 24; *Internal Rules* Art. 4, p. 4): whatever electronic voting checklist we adopt for Article 38.13, ensuring technical incidents are logged in real time makes our compliance verification during plenary far smoother!")
end
if (t25 = Topic.find_by(id: 25))
  add_reply_if_missing(topic: t25, user: u_ab_main, marker: "Arbitration Board advisory role", raw: "Confirming from the **Arbitration Board** (*Code of Conduct.pdf*, Art. 5.4.2, p. 6): while sanctions for national/local violations remain with the NO or section, the AB is always happy to provide confidential procedural advice with the reporter's consent!")
end

puts "\n==> FULL multi-level expansion complete!"
puts "    Total active users: #{User.where('id > 0').count}"
puts "    Total regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
puts "    Total regular posts: #{Post.where(deleted_at: nil).joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }).count}"


# ==============================================================================
# 5. Five Additional Multi-Layered Showcase Threads (Budget Tables, Statutory
#    Procedures, Event RSVPs, Policy Acknowledgements & Collaborative Templates)
# ==============================================================================
puts "\n==> 5. Seeding 5 multi-layered advanced showcase threads..."

# Advanced Thread 1: 2027 Annual Budget Review & Line-Item Q&A (IB Treasurer + AC + FICO + NO Treasurers)
t_adv1, p_adv1 = upsert_showcase_topic(
  title: "Spring GA 2027: Annual Budget Overview & Line-Item Q&A (IB Treasurer & Audit Commission)",
  category: cat_proposals,
  user: u_ib_treas,
  tags: %w[plan ga-spring-2027 consultation],
  tag_user: admin_user,
  raw: <<~MD,
    Dear National Boards,

    Ahead of the 30-day Provisional Agenda packet (*Statutes_ESN_July2026.pdf*, Article 37.5, p. 24), here is a summary of key budget lines for the **2027 Financial Year** (1 January – 31 December, *Statutes* Art. 67.1, p. 39) so National Treasurers can raise questions early.

    | Budget Line | 2026 Approved (EUR) | 2027 Proposed (EUR) | Variance | Notes |
    |---|---:|---:|---:|---|
    | GA Travel Fund Allocation | 12,000 | 14,500 | +2,500 | Supports Two-Pillar Travel Fund update |
    | Statutory Meetings & GA CT Travel | 9,500 | 9,500 | 0 | Covered via 15 EUR/participant OC contribution |
    | IT Infrastructure & ESN Accounts | 28,000 | 31,000 | +3,000 | Includes Discourse staging & SSO evaluation |
    | Support Structures & Committees | 16,000 | 17,500 | +1,500 | ComCom, FICO, RST & Community grants |

    [details="Explanatory Notes on Reserve Allocation & Reimbursement Rules"]
    - All reimbursements follow *Financial/Reimbursement rules.pdf* (14-day online claim on `reimbursement.esn.org`, 14-day validation, 7-day digital signed PDF, 20-day payout).
    - Full line-by-line Excel workbook is archived on **ESN Wiki**; please drop specific line-item questions below!
    [/details]
  MD
  replies: [
    { user: u_ac_main, marker: "Audit Commission internal audit report", raw: "Confirming from the **Audit Commission**: our **Audit Commission internal audit report** will be shared with the audited bodies and the GA at least 30 calendar days before Spring GA (*Internal_Rules_ESN_July2026.pdf*, Article 19.2, p. 8). Having line-item Q&A here early saves significant plenary time!" },
    { user: u_fico, marker: "FICO reviewed the grant projections", raw: "**FICO reviewed the grant projections** alongside the Treasurer — happy to answer any fundraising or co-financing questions from NO Treasurers here! :bulb:" },
    { user: demo_nl, marker: "IT Infrastructure line", raw: "Really clear breakdown, @ib_treasurer! On the **IT Infrastructure line** (+3,000 EUR): does that cover both managed Discourse hosting and transactional email SMTP for the one-cycle pilot?" },
    { user: u_ib_treas, marker: "covers full pilot hosting", raw: "Yes, @nb_demo_netherlands — it **covers full pilot hosting**, off-site daily backups, and SMTP delivery with room to spare!" }
  ]
)
[demo_nl, u_cz, u_ac_main, u_fico].each { |u| safe_like(u, p_adv1[0]) }

# Advanced Thread 2: Statutory Amendment Procedure & Voting Thresholds Walkthrough
t_adv2, p_adv2 = upsert_showcase_topic(
  title: "Statutory Amendment Walkthrough: Quorum, Majorities & Language Auditor Checklist (Statutes Art. 70)",
  category: cat_proposals,
  user: u_ga_admin,
  tags: %w[statutory-amendment handbook ga-spring-2027],
  tag_user: admin_user,
  raw: <<~MD,
    To help every National Board navigate **Statute and Internal Rules amendments** smoothly ahead of Spring GA 2027, here is a single-page reference of exact thresholds in *Statutes_ESN_July2026.pdf* (Articles 33, 38, and 70–72):

    | Decision Type | Quorum Required | Majority Threshold | Intake Deadline |
    |---|---|---|---|
    | **Statutes Amendment** (*Art. 70*) | >50% of voting NOs | **Two-Thirds (>2/3)** of votes cast | 61d (IB) / 31d (NOs) |
    | **Sub-Amendment to Statute Amendment** (*Art. 70.2, 70.4*) | >50% of voting NOs | **Simple (>50%)** of votes cast | 16d (after Language Auditors!) |
    | **Internal Rules Amendment** (*Art. 71*) | >50% of voting NOs | **Simple (>50%)** of votes cast | 61d (IB) / 31d (NOs) |
    | **Transitional Procedures** (*Art. 70.6, 72.2*) | >50% of voting NOs | **Simple (>50%)** of votes cast | 8d before Day 1 |
    | **Individual Statutory Elections** (*Art. 43.4*) | >50% of voting NOs | **Simple (>50%)** (Secret ballot!) | 35d candidacies |

    [details="Language Auditors Pre-Submission Checklist (Internal Rules Art. 20.3)"]
    - Remember that in linguistic disputes on the Statutes/IR, the **officially published French text** deposited at the Brussels Enterprise Court prevails (*Statutes*, Art. 69.2, p. 41).
    - Contact the Language Auditors well ahead of Day 16 so English–French correspondence is verified before distribution at Day 15.
    [/details]

    ### Quick Readiness Check *(Non-Binding)*
    [poll name=statute_walkthrough_poll type=regular results=always chartType=bar]
    # Is your National Board planning to submit a Statute or Internal Rules amendment for Spring GA 2027?
    * Yes — drafting on this forum now
    * Maybe — considering co-sponsoring another NO's draft
    * No — focusing on reviewing other proposals
    [/poll]
  MD
  replies: [
    { user: u_ac_proc, marker: "abstentions, blank, and invalid votes", raw: "Crucial reminder from the **Audit Commission**: under *Statutes* Articles 33.2 b) and 33.5 (p. 20), **abstentions, blank, and invalid votes** are excluded when calculating Simple and Two-Thirds majorities of votes cast!" },
    { user: u_fr, marker: "French–English alignment", raw: "Thank you @ga_administrator and @ac_procedural! Having this table pinned in one searchable topic makes **French–English alignment** and deadline tracking ten times clearer for our National Board." }
  ]
)
seed_poll_votes(p_adv2[0], { demo_be => 0, demo_nl => 0, demo_es => 1, u_fr => 1, u_pt => 2, u_cz => 2, u_fi => 1, u_at => 2, u_ie => 2, u_ee => 1 })

# Advanced Thread 3: EGM 2027 OC Online Candidacy Presentation Call (Event RSVP + Policy)
t_adv3, p_adv3 = upsert_showcase_topic(
  title: "[Notice] EGM 2027 Organising Committee Online Candidacy Presentation Call (RSVP & Acknowledgement)",
  category: cat_notices,
  user: admin_user,
  tags: %w[oc-call elections action-required],
  tag_user: admin_user,
  raw: <<~MD,
    Dear National Boards,

    In accordance with *Legal/Events Policy.pdf* (p. 25, item 5), the General Assembly Chairing Team is hosting the official **online candidacy presentation call** for candidate Organising Committees of the **Erasmus Generation Meeting (EGM) 2027**.

    [event start="2027-02-18 19:00" end="2027-02-18 20:30" timezone="Europe/Brussels" name="EGM 2027 OC Online Candidacy Presentation & Q&A" status="public"]
    [/event]

    - **Presentation Format:** 15-minute pitch per candidate OC + 20-minute open Q&A with National Boards.
    - **Required Spots Reminder:** EGM is ESN's 4-day annual flagship conference held at least 2 weeks before Spring GA (*Events Policy*, pp. 23–28), including 1 required spot for a GA CT representative (*p. 26*).

    [policy groups="national_boards" accept="Acknowledge EGM OC Call" revoke="Undo" reminder="weekly"]
    Our National Board has noted the EGM 2027 OC online presentation date and shared it with our Voting Delegate.
    [/policy]
  MD
  replies: [
    { user: u_ib_vpd, marker: "EGM Advisory Team", raw: "Looking forward to this! The **EGM Advisory Team** and International Board will also join to answer partnership and flagship-programme questions." },
    { user: u_pt, marker: "ESN Portugal will attend", raw: "**ESN Portugal will attend** — RSVPed and acknowledged above! :rocket:" }
  ]
)
seed_policy_accepts(p_adv3[0], [demo_be, demo_es, demo_nl, u_fr, u_pt, u_fi, u_at, u_ee])

# Advanced Thread 4: Collaborative Wiki Template for Annual NO GA Reports (Statutes Art. 20.1 f)(i))
t_adv4, p_adv4 = upsert_showcase_topic(
  title: "Collaborative Template: Annual NO General Assembly Report (Statutes Art. 20.1 f)(i))",
  category: cat_consultations,
  user: u_ga_sec,
  tags: %w[handbook no-compliance ga-spring-2027],
  wiki_first: true,
  tag_user: admin_user,
  raw: <<~MD,
    Under *Statutes_ESN_July2026.pdf* (Article 20.1 f)(i), p. 14), every National Organisation submits **two (2) annual GA Reports** per deadlines set by the GA CT.

    This post is a **Collaborative Wiki Template** — National Boards are invited to suggest improvements to the shared structure below so reporting is concise, readable, and genuinely useful for peer learning!

    ### Standard NO GA Report Template (Copy & Paste)
    - **National Organisation:** [ESN Country]
    - **Reporting Period:** [e.g. Autumn 2026 – Spring 2027]
    - **Active Sections / Candidate Sections:** [Count]
    - **Top 3 National Achievements:** *(Keep concise, plain language, expand acronyms!)*
    - **Governance & Compliance Updates:** *(National Assembly dates, statute amendments sent to GA CT, Code of Conduct PoC status)*
    - **Where We Would Love Peer Support From Other NOs:** *(1–2 concrete topics)*

    - [x] Aligned with *Statutes* Art. 20.1 f)(i)
    - [x] Plain-language & inclusive formatting (*ESN Inclusive Communication Manual*, p. 29)
    - [ ] Final template frozen 45 days before Spring GA 2027
  MD
  replies: [
    { user: u_ee, marker: "Where We Would Love Peer Support", raw: "Love the **'Where We Would Love Peer Support'** section, @ga_secretary! Usually GA Reports feel one-way, whereas adding one peer-support prompt turns them into actual conversations between NOs." },
    { user: u_at, marker: "2-page soft cap", raw: "Could we add a friendly **2-page soft cap** tip so delegates can actually read all 40+ reports before plenary? :bulb:" }
  ]
)
[u_ee, u_at, u_fr, demo_be].each { |u| safe_like(u, p_adv4[0]) }

# Advanced Thread 5: Action Plan 2026–2027 Mid-Term Progress & Feedback Session (Table + Event + Poll)
t_adv5, p_adv5 = upsert_showcase_topic(
  title: "Action Plan 2026–2027 Mid-Term Accountability Tracker & NO Feedback Session",
  category: cat_consultations,
  user: u_ib_pres,
  tags: %w[plan strategy consultation ga-spring-2027],
  tag_user: admin_user,
  raw: <<~MD,
    Dear National Boards,

    Ahead of the annual International Board progress report at Spring GA 2027 (*Action Plan 2026–2027*, p. 25; *Vision & Strategic Priorities 2025–2031*, p. 11), here is a live mid-term snapshot of key governance and communication actions so you can share candid feedback before plenary:

    | Action Ref | Priority Area | Lead | Status | Forum Thread / Next Step |
    |---|---|---|---|---|
    | **Action 2.5 & 5.20** | ESN Wiki & Knowledge Hub | IB / WPA | In Progress | Linking canonical Wiki docs cleanly from Discourse |
    | **Action 3.6** | Internal Communication Reform | IB / ComCom | In Progress | Evaluating this GA Discourse pilot (`/t/33`) |
    | **Action 3.15** | NO Duties Compliance System | VPG + GA CT | On Track (31 Jan 2027) | Joint compliance check underway (`/t/23`) |

    [event start="2027-02-25 19:00" end="2027-02-25 20:00" timezone="Europe/Brussels" name="IB & National Boards: Action Plan 2026-2027 Mid-Term Q&A" status="public"]
    [/event]

    ### Mid-Term Priority Pulse *(Non-Binding, 1 = Low Priority, 5 = Top Priority for Spring GA)*
    [poll name=ap_midterm_poll type=number min=1 max=5 results=always]
    # How high a priority should permanent adoption of this GA Discourse Forum be in the 2027–2028 Action Plan?
    [/poll]
  MD
  replies: [
    { user: u_fi, marker: "transparent mid-term tracker", raw: "Having a **transparent mid-term tracker** here with direct links to `/t/23` and `/t/33` is exactly how between-GA accountability should work — rated **5** on the pulse poll! :clap:" },
    { user: u_rst, marker: "Regional Support Team", raw: "From the **Regional Support Team**: we can also echo these Action Plan highlights during regional calls so every NO comes to Spring GA fully briefed!" },
    { user: demo_be, marker: "ESN Wiki canonical archive", raw: "Appreciate seeing Actions 2.5, 3.6, 3.15, and 5.20 side by side — keeping **ESN Wiki as canonical archive** while using Discourse for live Q&A hits the sweet spot!" }
  ]
)
seed_poll_votes(p_adv5[0], { u_fi => 4, demo_be => 4, demo_nl => 4, demo_es => 4, u_fr => 4, u_pt => 3, u_cz => 4, u_at => 3, u_ie => 4, u_hu => 4, u_ee => 4 })

puts "\n==> ALL 5 multi-layered showcase threads + 25 new multi-level ESN accounts seeded!"
puts "    Total active users: #{User.where('id > 0').count}"
puts "    Total regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
puts "    Total regular posts: #{Post.where(deleted_at: nil).joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }).count}"
