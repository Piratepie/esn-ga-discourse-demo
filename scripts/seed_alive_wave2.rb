# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Forum — Wave 2 Alive Expansion
# Adds 16 more fictional accounts (8 National Boards + 8 strictly-isolated Local
# Community members), 12 brand-new lively topics across GA & all 6 ESN Communities
# subcategories, plus extra pan-European replies, likes, polls, and Solved Q&A.
# ==============================================================================

puts "==> Starting Wave 2 Alive Expansion..."

AVATAR_DIR = "/tmp/wave2_avatars"
nb_group = Group.find_by!(name: "national_boards")
uf_no = UserField.find_by!(name: "National Organisation (NO)")
uf_role = UserField.find_by!(name: "National Board Role")
uf_pronouns = UserField.find_by!(name: "Preferred Pronouns")

admin_user = User.find_by!(username: "admin")
u_ga_sec   = User.find_by!(username: "ga_secretary")
u_wpa      = User.find_by!(username: "sir_pixelot")
u_comcom   = User.find_by!(username: "ss_comcom_chair")
u_fico     = User.find_by!(username: "ss_fico_chair")
u_rst      = User.find_by!(username: "ss_rst_coord")
u_edu_cm   = User.find_by!(username: "ss_edu_cm")

demo_de = User.find_by!(username: "nb_demo_germany")
demo_es = User.find_by!(username: "nb_demo_spain")
demo_gr = User.find_by!(username: "nb_demo_greece")
demo_nl = User.find_by!(username: "nb_demo_netherlands")
demo_pl = User.find_by!(username: "nb_demo_poland")
demo_it = User.find_by!(username: "nb_demo_italy")
demo_se = User.find_by!(username: "nb_demo_sweden")
demo_fr = User.find_by!(username: "nb_demo_france")
demo_pt = User.find_by!(username: "nb_demo_portugal")
demo_cz = User.find_by!(username: "nb_demo_czechia")

u_loc_es = User.find_by!(username: "local_comm_madrid")
u_loc_pl = User.find_by!(username: "local_comm_krakow")
u_loc_nl = User.find_by!(username: "local_comm_utrecht")
u_loc_it = User.find_by!(username: "local_comm_bologna")

cat_proposals     = Category.find_by!(slug: "ga-proposals")
cat_consultations = Category.find_by!(slug: "consultations")
cat_logistics     = Category.find_by!(slug: "ga-logistics-qa")
cat_nb_exchange   = Category.find_by!(slug: "national-boards-exchange")
cat_edu           = Category.find_by!(slug: "community-education")
cat_bfc           = Category.find_by!(slug: "community-bfc")
cat_hrn           = Category.find_by!(slug: "community-hrn")
cat_ta            = Category.find_by!(slug: "community-ta")
cat_comms         = Category.find_by!(slug: "community-communication")
cat_it            = Category.find_by!(slug: "community-it")

def upsert_user_w2(username:, name:, email:, groups:, primary_group:, uf_no:, no_val:, uf_role:, role_val:, uf_pronouns:, pronouns_val:)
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
  groups.each { |g| g.add(u) unless g.users.include?(u) }
  u.update!(primary_group_id: primary_group.id, title: primary_group.title)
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

def upsert_topic_w2(title:, category:, user:, raw:, tags:, replies: [], tag_user:)
  topic = Topic.where(category_id: category.id, title: title, deleted_at: nil).first
  unless topic
    p = PostCreator.create!(user, title: title, raw: raw, category: category.id, skip_validations: true, skip_guardian: true)
    topic = p.topic
    puts "  [topic] Created ##{topic.id} (#{category.slug}): #{topic.title}"
  else
    puts "  [topic] Exists ##{topic.id}: #{topic.title}"
  end
  DiscourseTagging.tag_topic_by_names(topic, Guardian.new(tag_user), tags) if tags.any?
  posts = [topic.first_post]
  replies.each do |r|
    existing = topic.posts.where("raw LIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(r[:marker])}%").first
    if existing
      posts << existing
    else
      rp = PostCreator.create!(r[:user], topic_id: topic.id, raw: r[:raw], skip_validations: true, skip_guardian: true)
      puts "  [reply] Topic##{topic.id} post##{rp.post_number} by @#{r[:user].username}"
      posts << rp
    end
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

def seed_votes(post, map)
  poll = Poll.find_by(post_id: post.id)
  return unless poll
  opts = poll.poll_options.order(:id).to_a
  map.each do |u, idxs|
    Array(idxs).each do |idx|
      next unless opts[idx]
      PollVote.find_or_create_by!(poll_id: poll.id, poll_option_id: opts[idx].id, user_id: u.id)
    end
  end
end

# ------------------------------------------------------------------------------
# 1. Create 8 More National Boards + 8 Strictly-Isolated Local Community Members
# ------------------------------------------------------------------------------
puts "\n==> 1. Creating 16 new ESN accounts (8 NOs + 8 isolated Local Community members)..."
g_ta    = Group.find_by!(name: "community_ta")
g_bfc   = Group.find_by!(name: "community_bfc")
g_it    = Group.find_by!(name: "community_it")
g_comms = Group.find_by!(name: "community_comms")
g_edu   = Group.find_by!(name: "community_education")
g_hrn   = Group.find_by!(name: "community_hrn")

u_dk = upsert_user_w2(username: "nb_demo_denmark", name: "Mikkel Hygge-Andersen (Demo)", email: "nb.denmark@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Denmark", uf_role: uf_role, role_val: "President", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_no = upsert_user_w2(username: "nb_demo_norway", name: "Ingrid Fjord-Solberg (Demo)", email: "nb.norway@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Norway", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ch = upsert_user_w2(username: "nb_demo_switzerland", name: "Lukas Fondue-Keller (Demo)", email: "nb.switzerland@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Switzerland", uf_role: uf_role, role_val: "Treasurer", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_hr = upsert_user_w2(username: "nb_demo_croatia", name: "Ivana Dubrovnik-Kovač (Demo)", email: "nb.croatia@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Croatia", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ro = upsert_user_w2(username: "nb_demo_romania", name: "Andrei Sarmale-Popescu (Demo)", email: "nb.romania@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Romania", uf_role: uf_role, role_val: "Vice President", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_lt = upsert_user_w2(username: "nb_demo_lithuania", name: "Ieva Amber-Kazlauskaitė (Demo)", email: "nb.lithuania@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Lithuania", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_si = upsert_user_w2(username: "nb_demo_slovenia", name: "Miha Bled-Novak (Demo)", email: "nb.slovenia@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Slovenia", uf_role: uf_role, role_val: "Communication Manager", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_tr = upsert_user_w2(username: "nb_demo_turkiye", name: "Elif Baklava-Yılmaz (Demo)", email: "nb.turkiye@localhost.test", groups: [nb_group], primary_group: nb_group, uf_no: uf_no, no_val: "ESN Türkiye", uf_role: uf_role, role_val: "National Representative", uf_pronouns: uf_pronouns, pronouns_val: "she/her")

u_ta_pt  = upsert_user_w2(username: "local_ta_lisbon", name: "Beatriz Fado-Trainer (Local Demo)", email: "local.ta.lisbon@localhost.test", groups: [g_ta], primary_group: g_ta, uf_no: uf_no, no_val: "ESN Lisboa (Local Section)", uf_role: uf_role, role_val: "Local Trainer (T&A)", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ta_at  = upsert_user_w2(username: "local_ta_vienna", name: "Felix Waltz-Events (Local Demo)", email: "local.ta.vienna@localhost.test", groups: [g_ta], primary_group: g_ta, uf_no: uf_no, no_val: "ESN Uni Wien (Local Section)", uf_role: uf_role, role_val: "Local Events Coordinator (T&A)", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_bfc_de = upsert_user_w2(username: "local_bfc_munich", name: "Max Brezel-Budget (Local Demo)", email: "local.bfc.munich@localhost.test", groups: [g_bfc], primary_group: g_bfc, uf_no: uf_no, no_val: "ESN TUMi München (Local Section)", uf_role: uf_role, role_val: "Local Treasurer (BFC)", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_bfc_cz = upsert_user_w2(username: "local_bfc_prague", name: "Tereza Vltava-Partners (Local Demo)", email: "local.bfc.prague@localhost.test", groups: [g_bfc], primary_group: g_bfc, uf_no: uf_no, no_val: "ESN Charles University (Local Section)", uf_role: uf_role, role_val: "Local Partnerships Officer (BFC)", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_it_fr  = upsert_user_w2(username: "local_it_lyon", name: "Théo Croissant-Dev (Local Demo)", email: "local.it.lyon@localhost.test", groups: [g_it], primary_group: g_it, uf_no: uf_no, no_val: "ESN CosmoLyon (Local Section)", uf_role: uf_role, role_val: "Local Webmaster (IT)", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_cm_pt  = upsert_user_w2(username: "local_comms_porto", name: "Inês Azulejo-Design (Local Demo)", email: "local.comms.porto@localhost.test", groups: [g_comms], primary_group: g_comms, uf_no: uf_no, no_val: "ESN Porto (Local Section)", uf_role: uf_role, role_val: "Local Graphic Designer (Comms)", uf_pronouns: uf_pronouns, pronouns_val: "she/her")
u_ed_fi  = upsert_user_w2(username: "local_edu_helsinki", name: "Olli Aurora-Mobility (Local Demo)", email: "local.edu.helsinki@localhost.test", groups: [g_edu], primary_group: g_edu, uf_no: uf_no, no_val: "ESN Uni Helsinki (Local Section)", uf_role: uf_role, role_val: "Local Mobility Advocate (EduCom)", uf_pronouns: uf_pronouns, pronouns_val: "he/him")
u_hr_hr  = upsert_user_w2(username: "local_hrn_zagreb", name: "Petra Plitvice-Care (Local Demo)", email: "local.hrn.zagreb@localhost.test", groups: [g_hrn], primary_group: g_hrn, uf_no: uf_no, no_val: "ESN Zagreb (Local Section)", uf_role: uf_role, role_val: "Local HR & Care Officer (HRN)", uf_pronouns: uf_pronouns, pronouns_val: "she/her")

# Allow community members to create informal polls inside their own community categories
existing_poll_groups = SiteSetting.poll_create_allowed_groups.to_s.split("|").map(&:to_i)
new_poll_groups = (existing_poll_groups + [g_ta.id, g_bfc.id, g_it.id, g_comms.id, g_edu.id, g_hrn.id]).uniq.join("|")
SiteSetting.poll_create_allowed_groups = new_poll_groups

# ------------------------------------------------------------------------------
# 2. Six Bustling Community Subcategory Threads (One Per Strict Community!)
# ------------------------------------------------------------------------------
puts "\n==> 2. Seeding threads across all 6 strict ESN Communities subcategories..."

t_hrn, p_hrn = upsert_topic_w2(
  title: "HRN Exchange: Volunteer Burnout Prevention & Mid-Semester Check-In Rituals",
  category: cat_hrn, user: u_hr_hr, tags: %w[between-ga recommendations], tag_user: admin_user,
  raw: <<~MD,
    Hi HRN Community! :green_heart:

    In **ESN Zagreb**, we noticed volunteer energy dips sharply right after Welcome Week. How do your sections run low-pressure mid-semester check-ins without feeling like another formal meeting?

    [poll name=hrn_checkin_poll type=regular results=always chartType=bar]
    # Which volunteer-care ritual worked best in your section this term?
    * 1-on-1 coffee buddies across teams
    * Anonymous 3-question mid-semester pulse survey
    * Mandatory "no-ESN-work" social weekend
    * Rotating team-lead shadows so nobody carries everything alone
    [/poll]
  MD
  replies: [
    { user: u_loc_nl, marker: "3-question pulse survey", raw: "At **ESN Utrecht**, our **3-question pulse survey** plus 1-on-1 coffee chats caught two overwhelmed event coordinators early so we could redistribute tasks before exam season!" },
    { user: demo_de, marker: "shared workload thermometer", raw: "In ESN Germany we share a **shared workload thermometer** at the start of every board meeting (1 to 5 energy check) — takes 90 seconds and normalises asking for help! :clap:" },
    { user: demo_pl, marker: "no-ESN-work social", raw: "Big fan of the **no-ESN-work social** night — zero agenda, zero spreadsheets, just pizza and board games!" }
  ]
)
seed_votes(p_hrn[0], { u_hr_hr => 0, u_loc_nl => 1, demo_de => 0, demo_pl => 2 })

t_ta, p_ta = upsert_topic_w2(
  title: "T&A Showcase: Favourite Inclusive Icebreakers for 100+ Erasmus Students?",
  category: cat_ta, user: u_ta_pt, tags: %w[between-ga guidelines], tag_user: admin_user,
  raw: <<~MD,
    Olá T&A Community! :tada:

    We are planning Welcome Days for 180 incoming Erasmus students at **ESN Lisboa** and want energisers that are 100% accessible (no loud shouting games or mandatory running around).

    [details="ESN Lisboa's Top 2 Accessible Icebreakers"]
    1. **Human Bingo (Seated/Standing Friendly):** Cards with prompts like "speaks 3+ languages" or "took a train to get here" — works in wheelchair-accessible rooms and quieter spaces!
    2. **Two Truths & One Travel Dream:** Small groups of 5, super easy for introverts and non-native English speakers.
    [/details]
  MD
  replies: [
    { user: u_ta_at, marker: "visual map of Europe", raw: "At **ESN Uni Wien**, we lay out a giant **visual map of Europe** with tape on the floor and ask students to stand where they were born, then where they want to travel — zero language barrier and instant conversations!" },
    { user: demo_es, marker: "quiet table option", raw: "Adding a clearly signposted **quiet table option** during Welcome Week speed-friending was our biggest inclusion win last semester! :bulb:" },
    { user: demo_gr, marker: "Greek coffee tasting", raw: "In Greece we pair small-group icebreakers with a **Greek coffee tasting** station — food breaks the ice faster than any game!" }
  ]
)

t_bfc, p_bfc = upsert_topic_w2(
  title: "BFC Pitch Clinic: What Local ESNcard Partnerships Work Best for Sections?",
  category: cat_bfc, user: u_bfc_de, tags: %w[between-ga recommendations], tag_user: admin_user,
  raw: <<~MD,
    Servus BFC Community! :moneybag:

    Comparing what actually gets signed when local sections approach city partners for **ESNcard** discounts:

    | Partner Type | Typical Discount | Conversion Effort | Student Usage |
    |---|---|---|---|
    | Local cafés & bakeries | 10–15% off | Low | Very High |
    | Fitness / bouldering gyms | Free trial + 20% off | Medium | High |
    | Regional bus / bike share | 10–25% off semester pass | High | Very High |
  MD
  replies: [
    { user: u_bfc_cz, marker: "bouldering gyms", raw: "Confirming from **ESN Charles University** in Prague: **bouldering gyms** and independent coffee shops sign within a week when you show them last semester's incoming student numbers!" },
    { user: u_fico, marker: "one-page impact sheet", raw: "Top FICO tip: bring a **one-page impact sheet** (student count, Instagram reach, ESNcard.org visibility) rather than a 15-slide deck — local business owners love clarity!" },
    { user: demo_nl, marker: "bike-repair workshops", raw: "In the Netherlands, partnering with **bike-repair workshops** and second-hand bike shops is our #1 most redeemed ESNcard perk every September! :bicycle:" }
  ]
)

t_it2, p_it2 = upsert_topic_w2(
  title: "IT Community: Local Section Website Accessibility & Dark-Mode Checklist (WCAG AA)",
  category: cat_it, user: u_it_fr, tags: %w[between-ga guidelines], tag_user: admin_user,
  raw: <<~MD,
    Salut IT Community! :computer:

    At **ESN CosmoLyon** we just ran a Chrome Lighthouse accessibility audit on our local section website (as recommended in the *ESN Inclusive Communication Manual*, p. 26)^[Lighthouse caught 4 contrast issues on ESN Cyan buttons immediately!] and bumped our score from 74 to 98.

    - [x] Switched light-mode primary buttons from `#00aeef` to **ESN Dark Blue `#2e3192`** (11.15:1 contrast)
    - [x] Added visible `:focus-visible` keyboard outlines on all navigation links
    - [x] Added concise alt-text (`< 125` chars) to event banners
  MD
  replies: [
    { user: u_loc_it, marker: "ESN Dark Blue fix", raw: "That **ESN Dark Blue fix** is so clean — we just copied the exact same contrast token on ESN Bologna's Satellite site and passed WCAG AA on the first check!" },
    { user: u_wpa, marker: "shared CSS variable snippet", raw: "Love seeing local Webmasters share Lighthouse wins here! Let's pin a **shared CSS variable snippet** for the 5 official VIM colours + WCAG-safe pairings right here in IT Community! :rocket:" }
  ]
)

t_cm2, p_cm2 = upsert_topic_w2(
  title: "Comms Community: Short-Form Video & Reels Templates That Stay 100% VIM Compliant",
  category: cat_comms, user: u_cm_pt, tags: %w[between-ga guidelines], tag_user: admin_user,
  raw: <<~MD,
    Olá Communication Community! :clapper:

    At **ESN Porto** we built reusable Canva/CapCut Reels templates using **Lato** captions, clean **ESN Dark Blue** text boxes, and the standalone **ESN Star** intro bumper (*Visual Identity Manual*, p. 7).

    [spoiler]Confession: our first draft accidentally used Work Sans for the video subtitles until someone checked VIM p. 6 and reminded us Work Sans is strictly for the logo descriptor only! :sweat_smile:[/spoiler]
  MD
  replies: [
    { user: u_loc_pl, marker: "burned-in high-contrast captions", raw: "Huge fan of **burned-in high-contrast captions** on Reels — helps both accessibility and the 70% of students watching Instagram on mute during lectures!" },
    { user: u_comcom, marker: "ESN Brand Package on ESN Wiki", raw: "Amazing VIM catch on Work Sans, @local_comms_porto! Always pull fresh vectors and fonts from the **ESN Brand Package on ESN Wiki** (*VIM*, p. 24). :art:" }
  ]
)

t_ed2, p_ed2 = upsert_topic_w2(
  title: "EduCom: Collecting Local Student Mobility Stories for 2028–2035 Erasmus+ Advocacy",
  category: cat_edu, user: u_ed_fi, tags: %w[between-ga consultation], tag_user: admin_user,
  raw: <<~MD,
    Moi Education Community! :books:

    At **ESN Uni Helsinki**, we are gathering short 3-sentence testimonials from incoming and outgoing Erasmus+ students on grant adequacy, credit recognition, and green travel top-ups to feed into ESN's 2028–2035 Erasmus+ consultation. How are other local sections collecting real student voices?
  MD
  replies: [
    { user: u_loc_es, marker: "QR code on event wristbands", raw: "Putting a **QR code on event wristbands** linking to a 60-second anonymous feedback form got us 90+ genuine student quotes in one week at **ESN Madrid**!" },
    { user: u_edu_cm, marker: "compile a Europe-wide digest", raw: "Keep these coming — Education Community will **compile a Europe-wide digest** ahead of the next European Student Card Initiative workshop! :mortar_board:" }
  ]
)

# ------------------------------------------------------------------------------
# 3. Six Brand-New Lively GA & National Boards Threads
# ------------------------------------------------------------------------------
puts "\n==> 3. Seeding 6 brand-new GA & National Boards threads..."

t_ga1, p_ga1 = upsert_topic_w2(
  title: "Pre-GA Idea: Standardising Small-Session Note-Taking Templates for GA Reports",
  category: cat_proposals, user: u_dk, tags: %w[guidelines ga-spring-2027 draft], tag_user: admin_user,
  raw: <<~MD,
    Hej National Boards!

    Under *Events Policy.pdf* (p. 13), the 30-day post-GA written report includes outcomes of all **small sessions**. Sometimes small-session notes vary wildly in detail depending on who took minutes. ESN Denmark proposes a light 1-page template (Key Takeaways, Open Questions, Suggested Follow-Ups) so every NO — including delegates who attended a different parallel track — gets the same clarity!

    [poll name=small_session_tpl type=regular results=always chartType=bar]
    # Would a standard 1-page small-session summary template improve post-GA reporting?
    * Yes — makes catching up on parallel sessions much easier
    * Yes, as long as it stays short and optional
    * No — current free-form notes work fine
    [/poll]
  MD
  replies: [
    { user: u_no, marker: "parallel tracks", raw: "Big yes from ESN Norway! With only 3 delegates per NO, we can never cover all 5 **parallel tracks**, so uniform 1-page summaries would be gold." },
    { user: u_hr, marker: "actionable takeaways", raw: "ESN Croatia agrees — highlighting 3 **actionable takeaways** at the top of each small-session note makes handover to our local sections effortless!" },
    { user: u_ga_sec, marker: "include this in our Spring GA 2027 toolkit", raw: "Love this, @nb_demo_denmark! The GA CT is very happy to **include this in our Spring GA 2027 toolkit** for session facilitators. :clap:" }
  ]
)
seed_votes(p_ga1[0], { u_dk => 0, u_no => 0, u_hr => 0, u_ch => 1, u_ro => 0, u_lt => 0, u_si => 1, u_tr => 0 })

t_ga2, p_ga2 = upsert_topic_w2(
  title: "Regional Platforms Autumn 2026 Takeaways: What Should Carry Into Spring GA 2027?",
  category: cat_consultations, user: u_ro, tags: %w[consultation between-ga strategy], tag_user: admin_user,
  raw: <<~MD,
    Hello everyone! :earth_africa:

    Across ESN's five regions (**CEP, NEP, SEEP, SWEP, WEP** — *Events Policy.pdf*, pp. 13–17), Regional Platforms surfaced a lot of shared themes from local sections. Let's pool the top regional insights here so National Boards can align before Spring GA 2027!

    | Region | Top Recurring Section Theme | Potential GA Follow-Up |
    |---|---|---|
    | **SEEP** | Travel costs & grant delays for outgoing students | Travel Fund update (`/t/29`) & Erasmus+ advocacy |
    | **NEP** | Volunteer retention & hybrid NA formats | Handover Kit Concept Note (`/t/24`) |
    | **CEP** | Cross-border rail & sustainable events | Green Rail Guide (`/t/78`) |
  MD
  replies: [
    { user: u_lt, marker: "NEP sections", raw: "From **NEP sections** in Lithuania: digital tools consolidation (ESN Accounts + fewer fragmented mailing lists) was the #1 recurring wish!" },
    { user: u_tr, marker: "SEEP visa challenges", raw: "Adding from ESN Türkiye: **SEEP visa challenges** for volunteers attending international statutory events deserve an early logistics checklist well before the 90-day GA registration close!" },
    { user: u_rst, marker: "RST regional summary", raw: "The Regional Support Team will publish our full **RST regional summary** ahead of the GA CT's pre-GA report deadline (*Support Structures Policy.pdf*, p. 10) and link it right here!" }
  ]
)

t_ga3, p_ga3 = upsert_topic_w2(
  title: "Travel Fund Eligibility: What If a Delegate Must Leave Early on Sunday Morning?",
  category: cat_logistics, user: u_hr, tags: %w[travel-fund ga-spring-2027], tag_user: admin_user,
  raw: <<~MD,
    **National Organisation (NO):** ESN Croatia
    **Topic Area:** Travel Fund Attendance Rules

    ### Question
    Our Voting Delegate has only one affordable return flight on Sunday afternoon (missing the final 2 hours of plenary) unless they pay 240 EUR extra for Monday. How does partial attendance affect GA Travel Fund eligibility?
  MD
  replies: [
    {
      user: admin_user,
      marker: "notify the GA CT at the earliest opportunity",
      raw: <<~MD
        Good question, @nb_demo_croatia! Under *Financial/Travel Fund Rules - GA 2022.pdf* (p. 6):

        - Travel Fund recipients are expected to attend the **entire event physically**.
        - If a representative cannot attend part of the event, they must **notify the GA CT at the earliest opportunity** stating the **reasons, duration of absence, and vote delegation** — and **the GA CT decides whether to accept the justification** (*TFR*, p. 6).
        - Make sure your NO's vote is properly delegated (to another attending delegate from your NO or via written proxy under *Statutes* Art. 38.4) for any Sunday afternoon votes!

        Marking this as **Solved** for other NOs facing tricky Sunday/Monday flight schedules.
      MD
    },
    { user: u_tr, marker: "notify GA CT before booking", raw: "Super helpful — we will always **notify GA CT before booking** if a flight schedule forces an early departure!" }
  ]
)
if defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!) && p_ga3[1]
  DiscourseSolved.accept_answer!(p_ga3[1], admin_user)
end

t_nb1, p_nb1 = upsert_topic_w2(
  title: "National Board Retreats: 2-Day Strategy Sprint vs. 4-Day Deep Dive?",
  category: cat_nb_exchange, user: u_ch, tags: %w[between-ga recommendations], tag_user: admin_user,
  raw: <<~MD,
    Grüezi National Boards! :mountain:

    ESN Switzerland is planning our incoming National Board summer retreat. Do you get better results from a focused **2-day strategy sprint** (Friday evening to Sunday) or a **4-day deep dive** with team-building?

    [poll name=nb_retreat_poll type=regular results=always chartType=bar]
    # Ideal length for an incoming National Board handover & strategy retreat?
    * 2 days (intense, easier for working/studying board members)
    * 3 days (sweet spot: 1 day bonding + 2 days strategy)
    * 4+ days (deep dive + full Action Plan drafting)
    [/poll]
  MD
  replies: [
    { user: u_dk, marker: "3-day sweet spot", raw: "ESN Denmark votes firmly for the **3-day sweet spot**! Day 1 pure team bonding & expectations, Day 2 Action Plan, Day 3 calendar & budgets — zero burnout." },
    { user: u_no, marker: "cabin in the mountains", raw: "Same in ESN Norway — a 3-day **cabin in the mountains** with shared cooking builds trust that carries the whole mandate! :evergreen_tree:" },
    { user: u_si, marker: "pre-reading pack", raw: "Pro tip from ESN Slovenia: send a 15-minute **pre-reading pack** a week before so you spend retreat hours deciding, not reading!" }
  ]
)
seed_votes(p_nb1[0], { u_ch => 1, u_dk => 1, u_no => 1, u_si => 1, u_ro => 2, u_lt => 0, u_hr => 1, u_tr => 2, demo_nl => 1 })

t_nb2, p_nb2 = upsert_topic_w2(
  title: "How Does Your NO Celebrate International Volunteer Day Across Local Sections?",
  category: cat_nb_exchange, user: u_tr, tags: %w[between-ga], tag_user: admin_user,
  raw: <<~MD,
    Merhaba National Boards! :sparkles:

    We want to make next year's **International Volunteer Day** extra special for our local volunteers in ESN Türkiye. Share the most memorable appreciation campaigns or awards your NO has run!
  MD
  replies: [
    { user: u_si, marker: "thank-you postcard swap", raw: "ESN Slovenia ran a **thank-you postcard swap** where local sections wrote handwritten appreciation cards to volunteers in another city — super low-budget and people still keep them on their desks!" },
    { user: u_hr, marker: "Unsung Hero spotlights", raw: "In ESN Croatia, **Unsung Hero spotlights** on Instagram celebrating behind-the-scenes volunteers (not just Presidents!) got our highest engagement of the entire year! :heart:" },
    { user: demo_fr, marker: "national volunteer certificates", raw: "ESN France also pairs shout-outs with downloadable **national volunteer certificates** recognising transferable skills for CVs and universities!" }
  ]
)

t_nb3, p_nb3 = upsert_topic_w2(
  title: "Practical Tips for Translating National Statutes Into English (Statutes Art. 20.1 v))?",
  category: cat_nb_exchange, user: u_lt, tags: %w[between-ga no-compliance], tag_user: admin_user,
  raw: <<~MD,
    Labas everyone!

    Under *Statutes_ESN_July2026.pdf* (Article 20.1 v), pp. 14–15), NOs submit English copies of national statutes and any amendments to the GA CT. How do smaller NOs handle accurate legal translation into English without spending half the national budget on sworn translators?
  MD
  replies: [
    { user: u_ro, marker: "bilingual two-column table", raw: "In ESN Romania we keep our national statutes in a **bilingual two-column table** (Romanian left, English right) — whenever our NA amends 3 articles, we only have to translate those 3 rows!" },
    { user: demo_cz, marker: "law-student alumni", raw: "Asking **law-student alumni** in our network to review our draft English translation once a year has kept terminology rock-solid for zero cost!" },
    { user: demo_nl, marker: "glossaries of legal terms", raw: "Seconding the two-column table! Keeping consistent **glossaries of legal terms** across mandates also makes the Action 3.15 compliance check effortless." }
  ]
)

# ------------------------------------------------------------------------------
# 4. Add Extra Replies & Likes on Existing Flagship Threads (#18, #29, #33, #89)
# ------------------------------------------------------------------------------
puts "\n==> 4. Adding extra pan-European voices and likes to existing flagship threads..."
if (t18 = Topic.find_by(id: 18))
  rp = PostCreator.create!(u_dk, topic_id: t18.id, skip_validations: true, skip_guardian: true, raw: "ESN Denmark just reviewed the full Wiki revision history on Post #5 — love seeing 5 transparent iterations instead of 12 Word attachments! Count us in as a supporter! :clap:")
  [u_no, u_ch, u_hr].each { |u| safe_like(u, rp) }
end
if (t29 = Topic.find_by(id: 29))
  rp = PostCreator.create!(u_tr, topic_id: t29.id, skip_validations: true, skip_guardian: true, raw: "Strong support from ESN Türkiye for the Two-Pillar Compromise in Post #12 — balancing green rail with realistic distance/inconvenience caps makes GA participation genuinely inclusive across all of Europe! :airplane: :train:")
  [u_ro, u_hr, u_lt, demo_gr].each { |u| safe_like(u, rp) }
end
if (t33 = Topic.find_by(id: 33))
  rp = PostCreator.create!(u_no, topic_id: t33.id, skip_validations: true, skip_guardian: true, raw: "Honestly, as a newly elected National Representative, being able to browse `/t/18`, `/t/29`, and `/t/90` in one calm place beats digging through 6 months of forwarded emails by a mile! :tada:")
  [u_dk, u_si, u_ch, u_tr].each { |u| safe_like(u, rp) }
end
if (t89 = Topic.find_by(id: 89))
  rp = PostCreator.create!(u_ch, topic_id: t89.id, skip_validations: true, skip_guardian: true, raw: "As ESN Switzerland's Treasurer, seeing the 2026 vs. 2027 variance table and Audit Commission confirmation in one thread is a dream for pre-GA prep! :bar_chart:")
  [demo_nl, demo_cz, u_fico].each { |u| safe_like(u, rp) }
end

puts "\n==> Wave 2 Alive Expansion complete!"
puts "    Total active users: #{User.where('id > 0').count}"
puts "    Total regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
puts "    Total regular posts: #{Post.where(deleted_at: nil).joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }).count}"
