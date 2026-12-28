# frozen_string_literal: true
# Wave 4 (Part 2): Double all remaining forum metrics with rich, realistic ESN discussions:
#   - +120 new topics (117 -> 237)
#   - +410+ new posts (368 -> 780+)
#   - +30 new polls (26 -> 56)
#   - +8 new collaborative Wiki posts (6 -> 14)
# Strictly respects every category's real permissions (skip_validations: false).

def u(username)
  User.find_by!(username: username)
end

def cat(slug)
  Category.find_by!(slug: slug)
end

def create_thread(category_slug:, author:, title:, body:, tags: [], wiki: false, replies: [])
  existing = Topic.find_by(title: title, deleted_at: nil)
  if existing
    puts "  [skip] #{title} (##{existing.id})"
    return existing
  end

  creator = PostCreator.new(
    u(author),
    title: title,
    raw: body,
    category: cat(category_slug).id,
    tags: tags,
    skip_validations: false
  )
  post = creator.create
  unless post && post.persisted?
    raise "Failed topic '#{title}' in #{category_slug} as @#{author}: #{creator.errors.full_messages.join(', ')}"
  end

  post.update!(wiki: true) if wiki
  topic = post.topic

  replies.each do |r|
    rc = PostCreator.new(
      u(r[:author]),
      topic_id: topic.id,
      raw: r[:body],
      skip_validations: false
    )
    rp = rc.create
    unless rp && rp.persisted?
      raise "Failed reply on ##{topic.id} as @#{r[:author]}: #{rc.errors.full_messages.join(', ')}"
    end
  end

  puts "  [+] ##{topic.id} [#{category_slug}]#{wiki ? ' [WIKI]' : ''} (#{1 + replies.size} posts) #{title}"
  topic
end

# Actor pools per category (all verified members of each category's permitted groups)
POOLS = {
  "community-education" => %w[
    ss_edu_cm nb_demo_belgium nb_demo_sweden nb_demo_bulgaria nb_demo_luxembourg nb_demo_ukraine
    local_comm_madrid local_edu_helsinki local_edu_ghent local_edu_graz local_edu_leuven
    local_edu_tallinn local_edu_bordeaux local_edu_thess
  ],
  "community-bfc" => %w[
    cm_bfc ss_fico_chair nb_demo_netherlands nb_demo_greece nb_demo_iceland nb_demo_liecht nb_demo_slovakia
    local_bfc_munich local_bfc_prague local_bfc_palermo local_bfc_gdansk local_bfc_coimbra
    local_bfc_bratislava local_bfc_ljubljana
  ],
  "community-hrn" => %w[
    cm_hrn nb_demo_germany nb_demo_poland nb_demo_latvia nb_demo_mkd nb_demo_bosnia
    local_comm_utrecht local_hrn_zagreb local_hrn_belgrade local_hrn_brno local_hrn_uppsala
    local_hrn_aarhus local_hrn_zurich
  ],
  "community-ta" => %w[
    cm_ta ss_ice_chair nb_demo_spain nb_demo_greece nb_demo_cyprus nb_demo_serbia nb_demo_armenia
    local_ta_lisbon local_ta_vienna local_ta_cork local_ta_debrecen local_ta_sofia
    local_ta_tartu local_ta_seville
  ],
  "community-communication" => %w[
    cm_comms ss_comcom_chair nb_demo_belgium nb_demo_italy nb_demo_georgia nb_demo_malta nb_demo_azerbaijan
    local_comm_krakow local_comms_porto local_comms_antwerp local_comms_cologne local_comms_milan
    local_comms_warsaw local_comms_tampere
  ],
  "community-it" => %w[
    cm_it sir_pixelot nb_demo_netherlands nb_demo_uk
    local_comm_bologna local_it_lyon local_it_bucharest local_it_vilnius local_it_ankara
    local_it_split local_it_riga local_it_reykjavik
  ],
  "it-community" => %w[
    cm_it sir_pixelot nb_demo_netherlands nb_demo_uk
    local_comm_bologna local_it_lyon local_it_bucharest local_it_vilnius local_it_ankara
    local_it_split local_it_riga local_it_reykjavik
  ],
  "ga-proposals" => %w[
    nb_demo_belgium nb_demo_germany nb_demo_spain nb_demo_poland nb_demo_netherlands nb_demo_italy
    nb_demo_sweden nb_demo_greece nb_demo_france nb_demo_portugal nb_demo_czechia nb_demo_finland
    nb_demo_austria nb_demo_ireland nb_demo_hungary nb_demo_estonia nb_demo_denmark nb_demo_norway
    nb_demo_switzerland nb_demo_croatia nb_demo_romania nb_demo_lithuania nb_demo_slovenia nb_demo_turkiye
    nb_demo_bulgaria nb_demo_cyprus nb_demo_georgia nb_demo_iceland nb_demo_latvia nb_demo_liecht
    nb_demo_luxembourg nb_demo_malta nb_demo_mkd nb_demo_serbia nb_demo_slovakia nb_demo_ukraine
    nb_demo_uk nb_demo_azerbaijan nb_demo_armenia nb_demo_bosnia nb_demo_albania nb_demo_moldova
  ],
  "consultations" => %w[
    nb_demo_bulgaria nb_demo_cyprus nb_demo_georgia nb_demo_iceland nb_demo_latvia nb_demo_liecht
    nb_demo_luxembourg nb_demo_malta nb_demo_mkd nb_demo_serbia nb_demo_slovakia nb_demo_ukraine
    nb_demo_uk nb_demo_azerbaijan nb_demo_armenia nb_demo_bosnia nb_demo_albania nb_demo_moldova
    nb_demo_belgium nb_demo_germany nb_demo_spain nb_demo_netherlands nb_demo_sweden nb_demo_france
  ],
  "ga-logistics-qa" => %w[
    nb_demo_albania nb_demo_moldova nb_demo_bosnia nb_demo_armenia nb_demo_azerbaijan nb_demo_georgia
    nb_demo_iceland nb_demo_cyprus nb_demo_malta nb_demo_ukraine nb_demo_serbia nb_demo_mkd
    nb_demo_bulgaria nb_demo_slovakia nb_demo_latvia nb_demo_luxembourg nb_demo_uk nb_demo_liecht
    ga_administrator ga_secretary
  ],
  "national-boards-exchange" => %w[
    nb_demo_uk nb_demo_ukraine nb_demo_serbia nb_demo_slovakia nb_demo_malta nb_demo_luxembourg
    nb_demo_liecht nb_demo_latvia nb_demo_iceland nb_demo_georgia nb_demo_cyprus nb_demo_bulgaria
    nb_demo_azerbaijan nb_demo_armenia nb_demo_bosnia nb_demo_albania nb_demo_moldova nb_demo_mkd
    nb_demo_ireland nb_demo_hungary nb_demo_estonia nb_demo_portugal nb_demo_czechia nb_demo_finland
  ]
}

# Build rich, varied topic specs across all 11 categories (120 topics total, 30 polls, 8 Wikis)
specs = []

# Helper to add a category's topics cleanly
def add_specs(specs, category_slug, tag_base, items)
  pool = POOLS[category_slug]
  items.each_with_index do |item, idx|
    author = item[:author] || pool[idx % pool.size]
    other_actors = pool.reject { |a| a == author }
    r1 = other_actors[(idx * 3) % other_actors.size]
    r2 = other_actors[(idx * 3 + 1) % other_actors.size]
    r3 = other_actors[(idx * 3 + 2) % other_actors.size]

    poll_block = if item[:poll]
      opts = item[:poll][:options].map { |o| "* #{o}" }.join("\n")
      "\n\n[poll name=#{item[:poll][:name]} type=#{item[:poll][:type] || 'regular'} public=true]\n#{opts}\n[/poll]"
    else
      ""
    end

    extra_block = if item[:table]
      "\n\n#{item[:table]}"
    elsif item[:details]
      "\n\n[details=\"#{item[:details][:summary]}\"]\n#{item[:details][:content]}\n[/details]"
    elsif item[:checklist]
      "\n\n" + item[:checklist].map { |c| "- [ ] #{c}" }.join("\n")
    else
      ""
    end

    body = "#{item[:lead]}#{extra_block}#{poll_block}\n\n#{item[:prompt]}"

    replies = [
      { author: r1, body: item[:r1] },
      { author: r2, body: item[:r2] },
      { author: r3, body: item[:r3] }
    ]

    specs << {
      category_slug: category_slug,
      author: author,
      title: item[:title],
      body: body,
      tags: ([tag_base] + (item[:tags] || [])).uniq,
      wiki: !!item[:wiki],
      replies: replies
    }
  end
end

# ===========================================================================
# 1. EDUCATION COMMUNITY (EduCom) — 15 topics (4 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-education", "educom", [
  {
    title: "EduCom Wiki: University IRO Collaboration Models & MoU Clauses That Work",
    wiki: true, tags: ["handbook"],
    lead: "Hi EduCom! :books: Many local sections are renewing their Memoranda of Understanding (MoUs) with university International Relations Offices this spring. Let's co-edit a reference table of clauses that actually guarantee office space, welcome-week slots, and GDPR-safe student outreach.",
    table: "| Clause Area | Recommended Wording Focus | Common Pitfall |\n| :--- | :--- | :--- |\n| **Welcome Week Access** | Guaranteed 30-min ESN slot during official orientation | Being relegated to an optional flyer table |\n| **Data & Outreach** | IRO forwards ESN welcome email to incoming list | Asking IRO for raw student email CSVs (GDPR no-go) |\n| **Physical Desk** | Shared campus desk 4 hrs/week | Unclear key/access handover between boards |",
    prompt: "Edit the table above with clauses from your own university MoU or share tips below!",
    r1: "Adding a clause for **guaranteed printing quota & classroom booking** saved our section €600/year in Ghent! Universities rarely say no to in-kind support even when cash grants are tight.",
    r2: "In Graz our MoU also explicitly mentions **Buddy System recognition (2 ECTS)** for local mentors — that single line doubled our local student sign-ups.",
    r3: "Brilliant resource! We will link this Wiki directly in the next EduCom quarterly briefing for National Education Officers."
  },
  {
    title: "Green Travel Top-Up Awareness: Are Incoming Students Actually Claiming It?",
    tags: ["consultation"],
    lead: "We polled 80 incoming students in Leuven last month and nearly **half had no idea** they could claim the Erasmus+ Green Travel top-up and extra travel days for taking the train or bus.",
    poll: { name: "edu_green_travel", options: ["Most students know & claim it", "Some know, but paperwork confuses them", "Almost nobody knows before arriving", "We run a pre-arrival Green Travel campaign"] },
    prompt: "How early do you reach students before they book flights?",
    r1: "The biggest bottleneck is timing — students book flights in May/June before they even follow our Instagram! Getting a 2-sentence blurb into the **acceptance letter** is the only thing that moved the needle for us.",
    r2: "Totally agree! We built a simple train-vs-flight route card for the top 8 origin cities (Paris, Amsterdam, Munich, Prague...) and sent it to our IRO to attach to admission packs.",
    r3: "In ESN Ukraine and neighbouring NOs, clear info on overnight train passes and Interrail Erasmus+ discounts made a huge difference for first-time travellers."
  },
  {
    title: "Buddy System Matching Algorithms: Spreadsheets vs Papaya vs Custom Forms?",
    tags: ["guidelines"],
    lead: "With 400+ incoming students every September, manual spreadsheet matching in our section takes three sleepless nights. What tools are other sections using to pair buddies cleanly without GDPR headaches?",
    poll: { name: "edu_buddy_tool", options: ["Papaya app", "Google Forms + automated Sheet formula", "University-hosted portal", "Manual matching by faculty"] },
    prompt: "Share your favourite matching criteria (faculty, hobbies, language, arrival date)!",
    r1: "We match primarily by **arrival week + study faculty**, and only secondarily by hobbies. A buddy who is actually in town when the student lands beats a perfect hobby match who is still on holiday!",
    r2: "We switched to Papaya last autumn and loved the in-app chat, though we still run a quick human sanity check so no local buddy accidentally gets assigned 6 incoming students.",
    r3: "Tip from Tallinn: always keep a **'floating rescue buddy' pool of 10 volunteers** for late arrivals and unresponsive matches."
  },
  {
    title: "Language Tandem Nights: Keeping Conversation Balanced Between Local & Erasmus Students",
    tags: ["community-meeting"],
    lead: "Our Language Tandem nights are super popular, except 80% of attendees are Erasmus students wanting to practise the local language and only 20% are native speakers. How do you attract more local students?",
    details: { summary: "What we already tried in Bordeaux", content: "- Free coffee voucher for local students\n- Posters in the humanities faculty\n- Partnering with the university language centre" },
    prompt: "Any clever hooks that bring local students through the door?",
    r1: "Partnering with **foreign language departments** (Spanish, Italian, German philology) worked magic for us — professors even gave bonus participation points for attending 3 Tandem evenings!",
    r2: "We rebranded from *'Erasmus Tandem'* to *'International Café: Practise 8 Languages for Free'* so local students didn't assume it was an Erasmus-only club.",
    r3: "Also: rotating tables every 25 minutes with fun prompt cards stops shy local students from getting stuck in one awkward corner!"
  },
  {
    title: "Supporting Non-EU & Visa-Required Exchange Students During Their First Two Weeks",
    tags: ["recommendations"],
    lead: "While EU students can open a bank account and register in a day, our non-EU mobility students face residence permit queues, apostille translations, and blocked bank accounts. How is your section bridging that gap?",
    checklist: ["Dedicated residence-permit appointment walkthrough", "Pre-arrival WhatsApp/Telegram Q&A for visa holders", "List of banks that accept temporary student visas", "Emergency housing contact if arrival is delayed by visa processing"],
    prompt: "What local guide or IRO partnership helped your non-EU students most?",
    r1: "In Thessaloniki we pair every non-EU student with a **senior international student** who already survived the exact same municipality office queue — practical empathy beats any PDF!",
    r2: "At ESN Bulgaria we compiled a 2-page bilingual glossary of municipal & police registration forms so students know which box is 'surname' vs 'place of birth'.",
    r3: "Huge +1 for flagging banks that accept temporary visas! That single FAQ item saves 50+ panicked DMs every September."
  },
  {
    title: "ESNsurvey Promotion: How to Hit High Response Rates Without Spamming Students",
    tags: ["consultation"],
    lead: "Every ESNsurvey cycle we want strong data from our city so our National Agency listens, but students suffer from survey fatigue by week 4. What promotion tactics actually convert?",
    poll: { name: "edu_esnsurvey_promo", options: ["QR code during Welcome Week / events", "Shared via university IRO email", "Small raffle / ESNcard perk for participants", "Dedicated 5-minute pause at a big event"] },
    prompt: "Share your best conversion trick!",
    r1: "Putting a giant **QR code on screen during the 5-minute break at our Welcome Pub Quiz** got us 180 completed surveys in a single evening!",
    r2: "Framing *why* it matters works too: we show one concrete win from the last ESNsurvey (e.g. increased national grant top-up) right above the link.",
    r3: "In ESN Luxembourg, asking the IRO to include the ESNsurvey link in their mid-semester check-in email tripled our reach beyond just active ESN event-goers."
  },
  {
    title: "Erasmus in Schools: Practical Guide to Contacting Primary & Secondary Schools",
    tags: ["guidelines"],
    lead: "We want to restart **Erasmus in Schools** in Ghent this semester, but cold-emailing school principals has a pretty low reply rate. Who is the best entry point inside local schools?",
    prompt: "Would love to hear how active sections land their first 5 school visits!",
    r1: "Skip the general `info@school` inbox and email **foreign language teachers or geography teachers** directly — they love bringing native speakers into class!",
    r2: "We also asked our university's **Teacher Training Faculty** to connect us with alumni teachers. Four schools signed up within 48 hours.",
    r3: "Don't forget a simple 1-page safeguarding & consent briefing for international volunteers before they step into a classroom!"
  },
  {
    title: "Academic Integrity & Exam Culture Shock: Running a 'How Exams Work Here' Session",
    tags: ["recommendations"],
    lead: "Many incoming students are completely blindsided by local exam norms — e.g. oral exams in Italy/Austria/Belgium, continuous assessment in Sweden, or strict attendance rules in Spain. Does your section run an academic orientation?",
    prompt: "What surprised incoming students most at your university?",
    r1: "Oral exams in front of a professor! In Graz we run a playful 45-minute **'Surviving Austrian Academia' Q&A** with 3 local students from different faculties — huge relief for newcomers.",
    r2: "In Sweden, calling professors by their first name and group-work grading rubrics always shock students from more hierarchical university systems!",
    r3: "Adding a 1-slide 'Academic Culture Shock' box into our Welcome Presentation took 10 minutes and sparked the best Q&A of the entire orientation."
  },
  {
    title: "Promoting Outgoing Mobility: Turning Returned Erasmus Students Into Campus Ambassadors",
    tags: ["community-meeting"],
    lead: "Most local sections focus 90% on incoming students, yet our universities are desperate to boost **outgoing Erasmus+ numbers** (especially among STEM and vocational students). How do you engage returned students?",
    prompt: "Share your best outgoing mobility fair ideas!",
    r1: "We run a **'Speed-Dating Your Next Destination'** evening where returned students sit at country tables and answer honest questions about budgets, housing, and grants.",
    r2: "Pairing up with our university's STEM student unions helped reach engineering students who mistakenly thought Erasmus would delay their graduation.",
    r3: "Bonus perk: outgoing mobility fairs are also our #1 recruitment pipeline for next year's ESN volunteers!"
  },
  {
    title: "First-Generation & Low-Income Students: Removing Hidden Financial Barriers to Mobility",
    tags: ["consultation"],
    lead: "Even with the Erasmus+ inclusion top-up, students often have to pay **housing deposits and flights 2 months before the first grant instalment arrives**. Are any NOs lobbying for pre-departure grant advances?",
    prompt: "Let's collect concrete national examples we can cite in our advocacy briefs!",
    r1: "In Belgium some universities now release **80% of the grant 2 weeks before departure** once the Learning Agreement is signed — that single policy change was huge for first-gen students.",
    r2: "At local level in Madrid, we also partner with the student union to run a free **'Lend a Duvet & Kettle' library** so students don't spend €150 on basics on Day 1.",
    r3: "Collecting these national grant-timing differences across NOs would make a killer comparative table for our 2027 Erasmus+ position paper!"
  },
  {
    title: "Short-Term Doctoral & Traineeship Mobility: Are Trainees Falling Through the Cracks?",
    tags: ["recommendations"],
    lead: "Erasmus+ traineeship students don't attend university orientation weeks and often arrive in random months (March, June, November). How do you make sure trainees still find ESN?",
    prompt: "How do trainees discover your section?",
    r1: "We asked our city's international welcome centre and big research labs to hand out our **ESNcard + WhatsApp QR flyer** year-round, not just in September/February.",
    r2: "Running a monthly **'New in Town Coffee'** on the first Sunday of every month gives off-cycle trainees an immediate landing pad.",
    r3: "Great reminder — trainees are often the loneliest mobility group because they don't have classmates!"
  },
  {
    title: "Digital Learning Agreements (OLA) Glitch Log: What Is Still Breaking in 2026?",
    tags: ["consultation"],
    lead: "The Erasmus Without Paper (EWP) network has improved a lot, yet students still report OLA signature loops and mismatched course catalogues. Let's log the most common glitches sections are seeing this semester.",
    prompt: "Drop the top 1–2 OLA headaches students ask you about!",
    r1: "Students editing a course during the 'Changes' window and accidentally wiping the home coordinator's signature — happens at least 10 times a semester!",
    r2: "Some receiving faculties still ask for a signed PDF *in addition* to the OLA, which completely defeats the paperless promise.",
    r3: "Passing these exact real-world examples straight to our EWP student consultation group — keep them coming!"
  },
  {
    title: "Mental Health & Homesickness Workshops: Collaborating With University Counselling Services",
    tags: ["guidelines"],
    lead: "November (when the honeymoon phase wears off and days get dark) is peak homesickness season. How are sections partnering with professional university counsellors without volunteers overstepping into therapy?",
    prompt: "Share healthy boundary practices and co-hosted session formats!",
    r1: "Key rule in Helsinki: **ESN volunteers are peer listeners, never therapists**. We invite a licensed university psychologist to lead a 1-hour 'Culture Shock & Winter Blues' café while ESN provides the cinnamon buns and warm welcome.",
    r2: "We also pin a clear **'24/7 Free Student Support & Crisis Contacts in English'** card at the top of every WhatsApp community.",
    r3: "Love that framing — knowing exactly when and where to signpost students keeps both students and volunteers safe."
  },
  {
    title: "Study Buddy & Exam Prep Cafés: Low-Cost Academic Events During Finals",
    tags: ["community-meeting"],
    lead: "During exam month, party attendance drops to zero — so we started hosting **Pomodoro Study Cafés** (50 min quiet focus + 10 min coffee/biscuits) in a booked lecture hall. 45 students showed up on a Tuesday!",
    prompt: "Has your section tried academic/study-focused socials?",
    r1: "Yes! In Leuven our 'Thesis & Finals Co-Working Nights' with free tea are honestly our highest-rated event of the entire semester.",
    r2: "Adding a quiet corner for students who just want body-doubling accountability without small talk made it super neurodivergent-friendly too.",
    r3: "Stealing the Pomodoro format for our May exam week in Sofia!"
  },
  {
    title: "National Education Officer Sync: Priority Topics for the Next EduCom Community Call",
    tags: ["community-meeting"],
    lead: "We are drafting the agenda for next month's **EduCom Community Call**. Vote on the top 2 deep-dive topics you want us to prioritise!",
    poll: { name: "edu_next_call_agenda", type: "multiple", options: ["Housing crisis & local advocacy toolkits", "Blended Intensive Programmes (BIPs) inclusion", "ESNsurvey local promotion playbook", "University MoU & ECTS recognition templates"] },
    prompt: "Feel free to propose a 5-minute lightning showcase from your section below!",
    r1: "Voted for Housing + BIPs! Happy to do a 5-minute lightning share on our Ghent MoU renewal if helpful.",
    r2: "Would love a short update on the Erasmus+ 2028–2035 consultation timeline too so NOs can align their national advocacy.",
    r3: "Noted! I will slot both into the agenda and circulate the slides 48 hours beforehand."
  }
])

# ===========================================================================
# 2. BUSINESS AND FINANCE COMMUNITY (BFC) — 15 topics (4 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-bfc", "bfc", [
  {
    title: "BFC Wiki: European NGO Banking & Free/Discounted Accounting Tools Directory",
    wiki: true, tags: ["handbook"],
    lead: "Hello BFC! :bank: Finding a bank account for a student NGO that doesn't charge €25/month in fees — and doesn't require 4 board members to visit a branch in person every July — is a universal ESN struggle. Let's build a country-by-country Wiki directory!",
    table: "| Country | NGO-Friendly Bank / Fintech | Accounting Tool Used | Signatory Handover Pain (1–5) |\n| :--- | :--- | :--- | :---: |\n| **Netherlands** | Rabobank / Triodos | e-Boekhouden / Exact | 2 |\n| **Germany** | GLS / Sparkasse Vereins-Konto | WISO MeinVerein / GnuCash | 4 |\n| **Czechia** | Fio banka (free NGO account!) | Pohoda / Google Sheets | 2 |\n| **Slovakia** | *(add yours!)* | — | — |",
    prompt: "Edit the Wiki table directly or comment your country's setup below!",
    r1: "In Slovakia, Fio banka is also zero-fee for student associations and lets us update signatories with notarised GA minutes in under a week!",
    r2: "Added Poland (mBank / Nest Bank + free NGO Wave/Fakturownia setup) — switching to cloud accounting saved our treasurer 6 hours every month.",
    r3: "This Wiki is going to save incoming treasurers across 40+ countries so much pain every summer. Pinning it to our BFC onboarding list!"
  },
  {
    title: "Pricing Weekend Trips Fairly: Building a Transparent Break-Even Calculator",
    tags: ["guidelines"],
    lead: "Every semester we debate how much buffer to build into weekend trip tickets (5% vs 10%) so one unexpected bus surcharge doesn't wipe out a small section's reserve. How do you structure trip pricing?",
    poll: { name: "bfc_trip_buffer", options: ["0–3% buffer (strict break-even)", "5–8% contingency buffer", "10%+ buffer (funds free Causes events)", "Tiered ESNcard vs non-ESNcard pricing"] },
    prompt: "Share your go-to spreadsheet columns or cancellation policy!",
    r1: "We budget on **85% bus occupancy** (not 100%) + a 5% contingency buffer. If the bus fills to 100%, the surplus funds our free Mental Health & Sustainability events!",
    r2: "Clear written **refund/name-transfer rules** before checkout are essential — allowing students to transfer their ticket to another ESNcard holder up to 48 hours before departure cut refund disputes to almost zero.",
    r3: "In Palermo we also keep a separate line for **accessibility adjustments** (e.g. wheelchair-accessible transfer or dietary meal surcharge) so no student ever pays extra for accessibility."
  },
  {
    title: "ESNcard Pricing & Margin Strategy: Physical Cards vs Digital Onboarding",
    tags: ["consultation"],
    lead: "With postage and welcome-pack printing costs rising, several sections are reviewing their local ESNcard retail price (typically €10–€15). How are you communicating the value of the ESNcard on Day 1?",
    prompt: "What single discount convinces students to buy an ESNcard immediately?",
    r1: "In Coimbra, **Ryanair + FlixBus discounts** alone pay back the €12 card on their very first weekend trip — we literally put a 'Pays for itself in 1 trip' graphic at the desk!",
    r2: "In Ljubljana we bundle the ESNcard with a **free local SIM starter + city map** so students feel immediate value before they even log onto `esncard.org`.",
    r3: "Important reminder from BFC: make sure your section tracks **card stock inventory** monthly so physical stock always matches cash/Stripe receipts!"
  },
  {
    title: "Applying for Municipal Youth & Culture Grants: Tips for First-Time Local Sections",
    tags: ["recommendations"],
    lead: "Many sections rely 100% on event tickets and ESNcards, leaving thousands of euros in **local city council & university student-union grants** untouched. Who has won a municipal grant recently?",
    checklist: ["Check city council 'Youth & Intercultural Dialogue' annual deadlines", "Quantify local community impact (e.g. Erasmus in Schools, clean-ups)", "Attach previous year's clean financial report & annual activity summary", "Ask university IRO for a 1-page Letter of Support"],
    prompt: "What was the easiest local grant your section ever won?",
    r1: "Our city council in Gdańsk had a €2,500 micro-grant for **intercultural neighbourhood events** — we funded our entire International Dinner + Folk Music Night with it!",
    r2: "Pro tip from Bratislava: municipal reviewers love **measurable KPIs** (number of local residents reached, not just Erasmus students) and clean receipts sorted by budget line.",
    r3: "FICO is collecting 5 anonymised winning local grant applications to share as templates — DM `@cm_bfc` if you'd like to contribute yours!"
  },
  {
    title: "Expense Reimbursement Speed: How Fast Does Your Section Pay Volunteers Back?",
    tags: ["cm-qa"],
    lead: "Nothing kills volunteer morale faster than a student fronting €120 for welcome snacks and waiting 6 weeks for reimbursement. What is your target turnaround time?",
    poll: { name: "bfc_reimb_speed", options: ["Within 48 hours", "Within 1 week (weekly payment batch)", "Within 2–4 weeks", "We use a section debit card so volunteers rarely front cash"] },
    prompt: "How do you prevent volunteers from having to front large amounts?",
    r1: "Switching to a **prepaid section debit card (with per-transaction limits + instant receipt upload)** meant volunteers almost never use their personal bank accounts anymore!",
    r2: "We run a fixed **'Reimbursement Wednesday'** every single week — submit your receipt photo by Tuesday 20:00, money hits your account Wednesday afternoon.",
    r3: "Also remember ESN International's own reimbursement principle: pre-approval in writing before spending above €50 avoids awkward surprises later."
  },
  {
    title: "Sponsoring Welcome Bags Without Plastic Junk: Sustainable Merchandise Partners",
    tags: ["recommendations"],
    lead: "We are ditching cheap plastic pens and flyers in our Welcome Bags this autumn. Which local sponsors have been happy to provide **actually useful, sustainable items**?",
    prompt: "Share your best sustainable welcome-bag wins!",
    r1: "A local bakery chain in Munich sponsored **reusable cotton tote bags** + a free pretzel voucher — zero waste and 100% of students actually kept the bag!",
    r2: "In Iceland our local public transport authority gave us recycled-cardboard transit card sleeves with the night-bus map printed inside.",
    r3: "Local coffee roasters giving a discount when you bring a reusable cup is another super popular BFC + Sustainability crossover!"
  },
  {
    title: "Handling Multi-Currency Trips (EUR / CZK / PLN / HUF / CHF) Without Losing 5% on FX",
    tags: ["cm-qa"],
    lead: "For non-Eurozone sections organising cross-border trips (e.g. Prague → Vienna or Warsaw → Berlin), traditional bank wire FX fees are brutal. What low-fee multi-currency setups work for NGOs?",
    prompt: "Are Wise Business / Revolut Business accounts working smoothly for your NGO legal form?",
    r1: "In Czechia, **Fio EUR sub-account + Wise Business** cut our cross-border hostel wire fees from €35 per transfer to under €2!",
    r2: "Watch out for compliance checks: Wise/Revolut will ask for your official **NGO registry extract + list of statutory board signatories** every time your board changes — start that verification 3 weeks early!",
    r3: "Great heads-up, `@local_bfc_prague` — documenting the exact KYC PDFs needed in your treasurer handover folder saves weeks."
  },
  {
    title: "Annual Internal Audit Checklist: Preparing Clean Books for Your Section GA",
    tags: ["guidelines"],
    lead: "Our section's annual General Assembly is in 6 weeks and I want our financial report to be 100% crystal clear for non-finance volunteers. What should every section financial audit include?",
    details: { summary: "Our 5-item pre-audit folder structure", content: "1. Opening vs closing bank & cash balance reconciliation\n2. Budget vs Actuals table (with explanations for >15% variance)\n3. Numbered receipt archive matching every outgoing transaction\n4. ESNcard stock & merchandise inventory sheet\n5. Outstanding receivables / unpaid partner invoices" },
    prompt: "Any visual tricks for presenting budgets to a room of 50 volunteers without putting everyone to sleep?",
    r1: "A **3-slice pie chart** (*Where our money came from* vs *Where it went*) plus 3 plain-language bullet points before showing the full Excel sheet keeps everyone engaged!",
    r2: "Always invite your **incoming treasurer** to shadow the internal audit — it is the fastest possible crash course in how the section's finances actually work.",
    r3: "Adding a 'Reserves & Continuity' line showing how many months of fixed costs the section can cover is also a great governance habit."
  },
  {
    title: "Nightlife vs Daytime Partnerships: Diversifying Section Revenue Safely",
    tags: ["consultation"],
    lead: "Historically many sections relied heavily on club/bar partnerships, which creates reputational risk and drops sharply whenever alcohol-free events grow. How are you diversifying local revenue?",
    poll: { name: "bfc_revenue_mix", type: "multiple", options: ["Cultural & day-trip ticket margins", "Local lifestyle/retail ESNcard partners", "University / municipal grants", "Corporate career-fair / employer partnerships"] },
    prompt: "Which non-nightlife partner surprised you with the best ROI?",
    r1: "**Local gyms, climbing halls, and bike-rental shops** have been huge for us — students stay all semester and partners love the recurring footfall!",
    r2: "Partnering with a local **language school** for a small referral commission funded 40% of our section's annual budget in Palermo.",
    r3: "Diversifying also makes your section way more resilient when a single partner venue changes management mid-year."
  },
  {
    title: "Insurance & Liability for Local Trips: What Coverage Does Your NO Negotiate?",
    tags: ["recommendations"],
    lead: "Booking a 50-person ski or hiking trip always raises the same nervous question: what happens if a student twists an ankle or a bus breaks down? Does your NO have a national group insurance deal?",
    prompt: "Share how your NO or section handles trip liability and insurance!",
    r1: "In ESN Netherlands we negotiated a **national volunteer liability & accident policy** that covers all local sections for a tiny per-member fee — massive peace of mind.",
    r2: "We also require every trip participant to confirm they hold **valid EHIC or private travel health insurance** at ticket checkout.",
    r3: "Reminder from BFC: never book a charter bus without confirming the bus company's own passenger liability certificate in writing!"
  },
  {
    title: "In-Kind Sponsorship Valuation: How Should Sections Record Free Venues & Catering?",
    tags: ["cm-qa"],
    lead: "Our university gives us free lecture halls worth ~€4,000/year and a local café donates coffee for our Tandem nights. Should treasurers track in-kind value in the annual financial report?",
    prompt: "Do you record in-kind support in a separate note or inside the main budget?",
    r1: "Keep it in a **separate 'In-Kind Contributions' table** in the annual report (never mixed into cash flow!), because grant evaluators *love* seeing matched in-kind support!",
    r2: "Exact same approach in Liechtenstein and Austria — it shows real economic scale without distorting your actual cash balance.",
    r3: "Super clean distinction! Adding an 'In-Kind Value' tab to our BFC reporting template."
  },
  {
    title: "Treasurer Handover Nightmares (And How to Prevent Them With a 1-Page Runbook)",
    tags: ["handbook"],
    lead: "Every July, half of Europe's local treasurers discover an auto-renewing SaaS subscription nobody knew existed. What are your top 3 items on a Treasurer Handover Runbook?",
    prompt: "Drop your favourite save-the-day tip!",
    r1: "A single **'Recurring Subscriptions & Annual Deadlines'** calendar (domain, hosting, insurance, tax filing, chamber of commerce update) shared with both President and Treasurer!",
    r2: "Never leave a single personal email as the billing contact — always use `treasurer@section.esn.org` so invoices never vanish when someone graduates.",
    r3: "Do a **joint bank-branch visit in June** (not September!) while both outgoing and incoming treasurers are still in the same city."
  },
  {
    title: "Negotiating Group Hostel & Bus Discounts: Scripts That Actually Lower Quotes",
    tags: ["recommendations"],
    lead: "Bus and hostel prices jumped 25% over the past two years. What negotiation levers have helped your section bring quotes back down to student-friendly budgets?",
    prompt: "Share your best negotiation tips!",
    r1: "Always ask for **shoulder-season / Sunday-to-Tuesday rates** and mention that you run **3–4 trips per year** — multi-trip volume discounts easily knock 12–15% off.",
    r2: "Getting **3 competing written quotes** before replying to your favourite bus company works almost every time.",
    r3: "In Greece, offering a free shout-out on our 15k-follower Instagram + ESNcard partner listing got us a complimentary driver's room and 10% off!"
  },
  {
    title: "VAT & Tax-Exempt Status for Student NGOs: Quick Country Comparison",
    tags: ["consultation"],
    lead: "Several growing sections are crossing national turnover thresholds where VAT registration suddenly becomes a question. How does your NO support local sections with basic tax compliance?",
    prompt: "Does your NO offer an annual Q&A with an NGO accountant?",
    r1: "Yes! ESN Netherlands hosts a **90-minute annual 'NGO Finance & Tax Clinic'** every October with a volunteer CPA — best €0 investment we make.",
    r2: "In Slovakia our National Treasurer maintains a simple 2-page cheat sheet on when commercial sponsorship triggers income tax vs exempt membership activities.",
    r3: "Would love to see a short BFC webinar comparing the main NGO tax pitfalls across EU and non-EU ESN countries!"
  },
  {
    title: "BFC Community Call: Vote on Next Month's Deep-Dive Workshop",
    tags: ["community-meeting"],
    lead: "Hey BFC! We are locking in next month's live community workshop. Which topic would help your section or NO most right now?",
    poll: { name: "bfc_next_workshop", options: ["Local Corporate Pitching & Cold Outreach Live Clinic", "NGO Accounting & Audit Prep for New Treasurers", "Erasmus+ & Municipal Grant Writing 101", "Cashless Ticketing & GDPR-Safe Invoicing"] },
    prompt: "Vote above and drop any specific questions you want covered!",
    r1: "Voted for Grant Writing 101 — would love to see a real sample budget from a successful municipal grant!",
    r2: "Pitching & Cold Outreach gets my vote! A 10-minute live roleplay of a partner coffee meeting would be gold for new partnership officers.",
    r3: "Awesome — we will run the winning workshop next Wednesday at 19:00 CET and post the recording + slides right here."
  }
])

# ===========================================================================
# 3. HR & NETWORK COMMUNITY (HRN) — 15 topics (4 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-hrn", "hrn", [
  {
    title: "HRN Wiki: Volunteer Recognition & University ECTS Credit Models Across ESN",
    wiki: true, tags: ["handbook"],
    lead: "Hi HRN! :seedling: Recognising volunteers' hard work — whether through official certificates, university ECTS credits, or Europass Youthpass — massively boosts retention. Let's co-edit a living Wiki of recognition schemes across ESN!",
    table: "| Country / Section | Recognition Type | Requirements | University Sign-Off? |\n| :--- | :--- | :--- | :---: |\n| **ESN MUNI Brno** | Official Volunteer Certificate + LinkedIn badge | Active 1 semester (min 3 events) | Signed by Section President |\n| **ESN Uppsala** | 3 ECTS 'Intercultural Leadership' elective | Board/Coordinator role + reflection essay | Yes (Faculty of Arts) |\n| **ESN Germany** | National ESN Volunteer Certificate | Verified via NO HR portal | Co-signed by National Board |",
    prompt: "Add your section's or NO's volunteer recognition model directly into the Wiki!",
    r1: "Added **ESN Aarhus** — our university includes ESN board service on the official **Diploma Supplement**, which students love showing to future employers!",
    r2: "In Belgrade we also host an annual **'Volunteer Appreciation Gala'** with funny awards (*Most Likely to Carry 3 Powerbanks*, *Spreadsheet Wizard*) — costs almost nothing and means the world to the team.",
    r3: "Compiling all of these into our HRN Volunteer Recognition Playbook for the autumn semester!"
  },
  {
    title: "Preventing Mid-Board-Term Slump (January–March): What Keeps Teams Energised?",
    tags: ["community-meeting"],
    lead: "By February, the initial excitement of being elected has faded, exams just ended, and Welcome Week 2.0 is looming. What rituals keep your board connected and motivated?",
    poll: { name: "hrn_midterm_slump", options: ["Mid-term team retreat / cabin weekend", "1-on-1 wellbeing coffee chats with HR/President", "Shuffling or rotating repetitive tasks", "Celebrating small wins visibly at every meeting"] },
    prompt: "What saved your board's energy last winter?",
    r1: "A **1-day mid-term retreat** with ZERO operational agenda for the first 3 hours — just cooking lunch together, reflecting on what we are proud of, and dropping 2 things that aren't working.",
    r2: "Short **15-minute 1-on-1 check-ins** every 6 weeks caught quiet frustration way before anyone thought about resigning.",
    r3: "Starting every board meeting with a 2-minute **'Shout-Out Round'** (thanking one teammate for something specific) completely changed the vibe in Zurich!"
  },
  {
    title: "Handling Volunteer Conflict Constructively: When to Mediate vs Escalate",
    tags: ["guidelines"],
    lead: "Even in the friendliest sections, misunderstandings happen — missed deadlines, clashing communication styles, or uneven workload. How do you address friction early before it turns into drama?",
    details: { summary: "3-step de-escalation script we use in ESN Utrecht", content: "1. **Private, curiosity-first chat** ('I noticed X, how are you feeling about the workload?')\n2. **Focus on roles & expectations**, never personal labels\n3. **Neutral third-party HR/Board mediator** if both sides feel stuck" },
    prompt: "What mediation resource or Code of Conduct reminder helped your team most?",
    r1: "Moving tough conversations **out of group chats and into a 10-minute voice call or coffee** resolves 90% of misunderstandings instantly — text tone is way too easy to misread!",
    r2: "Having a clearly named **Safe Space / Wellbeing contact** who is *not* the Section President gives volunteers a low-barrier person to talk to early.",
    r3: "Reminder from HRN: for serious ethical breaches, ESN's official **Code of Conduct** and **Arbitration Board** exist precisely so local volunteers never have to shoulder heavy cases alone."
  },
  {
    title: "Alumni Engagement Without Backseat Driving: Healthy Ways to Keep Alumni Involved",
    tags: ["recommendations"],
    lead: "Experienced alumni are a treasure trove of institutional memory — unless they accidentally overshadow the newly elected board! How does your section keep alumni warmly engaged with healthy boundaries?",
    poll: { name: "hrn_alumni_role", options: ["Advisory / Mentoring only (on request)", "Invited to 2 big social/anniversary events per year", "Formal Alumni Network / Friends of ESN club", "Guest trainers at onboarding weekends"] },
    prompt: "Share your best alumni boundary tip!",
    r1: "Our golden rule in Brno: **alumni give advice when asked, never vote in operational chats**. They love mentoring new treasurers and hosting the annual Alumni Pub Quiz!",
    r2: "Creating a separate **'ESN Alumni & Friends'** group kept the main volunteer chat focused on current students while preserving those lifelong friendships.",
    r3: "In ESN Latvia, inviting alumni as **neutral election chairs** during section GAs has been a huge success!"
  },
  {
    title: "Onboarding Neurodivergent & Introverted Volunteers: Beyond Loud Icebreakers",
    tags: ["guidelines"],
    lead: "ESN is famous for high-energy socials, which can accidentally intimidate quieter or neurodivergent students who would make *incredible* treasurers, designers, webmasters, or buddy coordinators. How do you make onboarding welcoming for everyone?",
    checklist: ["Offer 1-on-1 coffee onboarding alongside group recruitment nights", "Share meeting agendas 24 hours ahead so people can prepare thoughts", "Include written/async ways to contribute (like this forum!)", "Value behind-the-scenes roles as loudly as stage/party hosts"],
    prompt: "What small tweak made your section noticeably more inclusive for quieter volunteers?",
    r1: "Adding a **'Prefer to help behind the scenes? Design, IT, Finance & Buddy matching need you!'** slide at our recruitment evening brought in 8 amazing volunteers who never would have joined for party-hosting.",
    r2: "Sharing the agenda in advance + allowing people to drop ideas in writing before a meeting made our board discussions 10x more thoughtful in Aarhus.",
    r3: "Love this thread — async forums like Discourse are literally an accessibility superpower for neurodivergent volunteers!"
  },
  {
    title: "Meeting Hygiene: Cutting Weekly Board Meetings From 3 Hours to 60 Minutes",
    tags: ["recommendations"],
    lead: "Raise your hand if your section has ever had a 3.5-hour Tuesday night board meeting that ended with everyone exhausted and half the action items still unclear. :raising_hand: How did you fix meeting bloat?",
    prompt: "Share your favourite meeting hack!",
    r1: "**Async status updates before the meeting!** Everyone writes 3 bullets in the agenda doc by noon — the live meeting is *only* for decisions, blockers, and laughs. Cut our meetings from 2.5 hrs to 55 minutes.",
    r2: "Assigning a rotating **Timekeeper** with a friendly 2-minute chime works wonders (and takes the pressure off the President to play 'bad cop').",
    r3: "Every agenda item gets a tag: `[INFO]`, `[DISCUSS]`, or `[DECIDE]`. No more 20-minute debates on an `[INFO]` item!"
  },
  {
    title: "Recruiting Local Board Candidates: Overcoming 'I Don't Have Enough Experience' Fear",
    tags: ["community-meeting"],
    lead: "Election season is coming up and great active members keep saying *'Maybe next year, I'm not ready to be on the Board yet.'* How do you demystify board roles ahead of elections?",
    prompt: "What encouraged *you* to run for your first board role?",
    r1: "We started running a casual **'Shadow a Board Member for a Week'** mini-programme in April — once volunteers saw that board work is totally learnable, applications doubled!",
    r2: "Publishing honest **'Real Weekly Hours & Biggest Fun Moments'** cards for each role removed the myth that you have to drop out of university to be a local board member.",
    r3: "Personal shoulder-tapping matters hugely too — telling someone *'You'd be an awesome Treasurer because of how calm and organised you were on the Prague trip'* changes everything."
  },
  {
    title: "Small Section Survival: Running a Thriving ESN Section With Only 8–12 Active Volunteers",
    tags: ["recommendations"],
    lead: "Not every city has 80 active ESNers! In smaller university towns (like ours in Bosnia & Herzegovina and Liechtenstein), a core team of 10 people runs everything. What are the smartest ways to avoid overstretching?",
    prompt: "Share your best 'small but mighty' section strategies!",
    r1: "**Fewer, higher-quality events!** Running 1 signature event per week + 1 monthly trip with 10 happy volunteers beats burning out trying to copy a 100-member capital-city section.",
    r2: "Co-hosting events with other student clubs (hiking club, cinema society, sports union) splits the logistics in half and brings local students straight into the room.",
    r3: "At NO level in ESN North Macedonia, we pair smaller sections with a bigger 'sister section' for joint weekend trips — everyone wins!"
  },
  {
    title: "National HR Check-Ins: How Often Should NOs Pulse-Check Local Section Health?",
    tags: ["consultation"],
    lead: "At national level, we sometimes only find out a local section is struggling when their entire board resigns in May. What lightweight health check-in cadence actually helps without feeling like micromanagement?",
    poll: { name: "hrn_no_checkins", options: ["Monthly 15-min friendly coffee call", "Twice per semester structured health check", "Quick anonymous 3-question traffic-light form", "Buddy NO board member assigned to each section"] },
    prompt: "Local sections: what kind of check-in from your National Board feels supportive rather than bureaucratic?",
    r1: "A **casual 15-minute coffee call with a dedicated National Board buddy** twice a semester — framed as *'How can we help you?'* rather than *'Fill in this compliance audit'*!",
    r2: "In ESN Germany our regional buddy calls caught two sections with low volunteer numbers in November, and we sent a trainer weekend in January that completely turned them around.",
    r3: "Keeping the check-in notes in one continuity log also means incoming National Boards don't ask the exact same questions every August!"
  },
  {
    title: "Volunteer Exit Interviews: Learning Why Great People Step Down",
    tags: ["guidelines"],
    lead: "When a dedicated volunteer leaves after 1–2 semesters, we usually just say 'thanks and good luck!' and miss the chance to learn what could be improved. Does your section run gentle 10-minute exit chats?",
    prompt: "What is the most valuable insight you ever got from an exit chat?",
    r1: "We learned that 4 people left simply because **nobody clearly told them what their next step or growth path could be** after helping at Welcome Week — easy fix once we knew!",
    r2: "Using a short optional 4-question form (with an option for an informal coffee) kept it super warm and non-awkward in Uppsala.",
    r3: "Also a lovely moment to hand them their official volunteer certificate and invite them to the Alumni group!"
  },
  {
    title: "Balancing Studies, Part-Time Jobs & ESN: Realistic Expectations Charter",
    tags: ["recommendations"],
    lead: "More students than ever are working part-time jobs alongside full-time degrees. Let's co-design a short **'Healthy Volunteering Charter'** sections can adopt at their first meeting of the semester.",
    prompt: "What 1–2 principles belong at the top of a Healthy Volunteering Charter?",
    r1: "1) **Studies, health, and paid work always come first** — saying 'I need to step back for 2 weeks' is celebrated, never guilted. 2) **No expectation to reply to ESN messages after 21:00 or on Sundays.**",
    r2: "3) **Every task has a backup buddy** so nobody feels irreplaceable if they get sick before an event.",
    r3: "Love these three! Turning them into a 1-page printable poster for local ESN offices."
  },
  {
    title: "Diversity in Local Recruitment: Reaching Beyond Erasmus Alumni",
    tags: ["consultation"],
    lead: "Many sections recruit almost exclusively from returned Erasmus students, which is awesome — but students who couldn't afford to go abroad often bring fresh local networks and huge enthusiasm. How do you reach them?",
    prompt: "How do you pitch ESN to local students who haven't been on exchange?",
    r1: "**'Experience Erasmus at home!'** — that single tagline brought in 15 local first-year students in Belgrade who wanted international friends and language practice before going abroad themselves.",
    r2: "Showing up at first-year university orientation fairs (not just Erasmus fairs) opens a completely new talent pool!",
    r3: "And half of those 'internationalisation at home' volunteers end up going on Erasmus in Year 3 anyway!"
  },
  {
    title: "Team-Building Ideas Under €10 Per Person (Zero Alcohol Required)",
    tags: ["community-meeting"],
    lead: "Looking for fresh team-building ideas for our 25-volunteer onboarding day in Zagreb that are budget-friendly, accessible, and fun for everyone!",
    prompt: "Drop your all-time favourite low-cost team-building activity!",
    r1: "**Board-game café + DIY Taco Bar** — €6 per person, huge laughs, and super easy for introverts and extroverts alike to mingle!",
    r2: "A **'Taskmaster' style photo/video challenge** around campus in mixed teams of 4 (e.g. *'Recreate a famous painting using only office supplies'*) — costs €0 and produces legendary memories!",
    r3: "Seconding ESN Taskmaster! We did it in Zurich last autumn and people are still quoting the videos."
  },
  {
    title: "Managing Section Chat Overload: Moving Decisions Out of 500-Message WhatsApp Groups",
    tags: ["guidelines"],
    lead: "New volunteers join our section, get added to 7 WhatsApp groups with 300 unread messages a day, and quietly mute everything within a week. How are you taming chat fatigue?",
    prompt: "What channel rules actually stick?",
    r1: "One **read-only Announcements channel** for dates/deadlines, one casual memes/social chat, and structured topic threads (like Discourse!) for anything that needs a real decision.",
    r2: "Banning `@all` mentions unless a deadline is within 24 hours immediately cut notification burnout in half!",
    r3: "Exactly why testing a forum like this for structured ESN discussions makes so much sense — decisions stay searchable instead of drowning under memes."
  },
  {
    title: "HRN Community Call: Vote on Our Next Peer-Learning Theme",
    tags: ["community-meeting"],
    lead: "Hey HRN! Time to pick our next monthly peer-learning theme. Vote below for what your sections need most this quarter!",
    poll: { name: "hrn_next_theme", options: ["Summer Board Handover & Continuity Playbook", "Volunteer Wellbeing & Burnout Early Warning Signs", "Inclusive Recruitment & Onboarding Beyond Welcome Week", "Small Section Growth & Sister-Section Pairing"] },
    prompt: "Add any local case studies you'd like to share during the call!",
    r1: "Voted for Summer Handover Playbook — starting prep in spring is the only way to avoid July chaos!",
    r2: "Small Section Growth gets my vote — would love to hear how other NOs pair small and large sections.",
    r3: "Great — we will host the top-voted session next Tuesday at 18:30 CET and share the summary here!"
  }
])

# ===========================================================================
# 4. TRAINING & ACTIVITIES COMMUNITY (T&A) — 15 topics (4 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-ta", "training-activities", [
  {
    title: "T&A Wiki: Open-Source Energiser, Icebreaker & Debrief Bank (Accessible Edition)",
    wiki: true, tags: ["handbook"],
    lead: "Welcome to our collaborative **T&A Energiser & Debrief Bank**! :sparkles: Every activity listed here must include an **accessibility note** (seated/low-mobility option, sensory level, and group size) so trainers and event leads can run inclusive sessions anywhere.",
    table: "| Activity Name | Group Size | Duration | Accessibility Note |\n| :--- | :---: | :---: | :--- |\n| **Two Truths & a Wish** | 10–40 | 10 min | Fully seated, works in pairs or small circles |\n| **Invisible Ball Pass** | 12–30 | 5 min | Adaptable for seated circle; eye-contact optional |\n| **Weather Report Check-In** | 5–60 | 5 min | Verbal or chat/card option; zero physical contact |",
    prompt: "Hit Edit on this Wiki to add your favourite inclusive energiser or debrief method!",
    r1: "Added **'Common Ground Triangles'** (works brilliantly for 15–100 people and can be done seated around tables with zero shouting!).",
    r2: "Love that every single row has an accessibility note — no more surprise 'jump on one leg' energisers that exclude participants!",
    r3: "Added **'Rose, Thorn & Bud'** for 5-minute workshop debriefs — super easy for non-native English speakers too."
  },
  {
    title: "Alcohol-Free Flagship Events: Proving Non-Party Socials Can Sell Out Too",
    tags: ["community-meeting"],
    lead: "There is still a myth that only pub crawls and club nights bring 100+ Erasmus students together. Let's prove it wrong! What is your section's biggest **alcohol-free flagship event**?",
    poll: { name: "ta_alcohol_free", options: ["International Dinner / Cultural Potluck", "Day Hike / Nature Escape", "Trivia, Board Games & Karaoke Night", "Sports Tournament (Futsal, Volleyball, Running Club)"] },
    prompt: "Share your attendance numbers and secret sauce!",
    r1: "Our **International Dinner in Cork** hit 190 students last semester — zero alcohol, 24 countries represented, and students still talk about the homemade baklava and pierogi!",
    r2: "In Sofia our **Vitosha Mountain Sunday Hikes** routinely get 70–90 sign-ups (we split into 'Chill Scenic Walk' and 'Fast Summit' paces so everyone feels welcome).",
    r3: "Our **Silent Disco / Board-Game Café** in Tartu sold out 120 tickets in 3 hours — students genuinely crave spaces where they can actually hear each other talk!"
  },
  {
    title: "Safe Space & Welfare Officers at Large Events: Practical Vest & Protocol Setup",
    tags: ["guidelines"],
    lead: "Following ESN's Events Policy and Code of Conduct, we introduced trained **Event Welfare Officers** at every event over 80 people in Seville. Here is what worked smoothly on the ground:",
    checklist: ["Clearly visible lanyard/badge (distinct from security)", "Sober 2-person rotation (max 2-hour shifts)", "Quiet rest corner with water & phone charger", "Written escalation flow for medical/harassment incidents"],
    prompt: "How does your section train and brief welfare volunteers before big events?",
    r1: "Keeping shifts to **max 2 hours** and pairing a veteran with a newer volunteer made people actually *enjoy* taking welfare shifts instead of dreading them!",
    r2: "Announcing the Welfare Officers clearly at the start of the event (and putting their photo on the event Instagram story) removes any awkwardness about approaching them.",
    r3: "In ESN Serbia we run a quick 20-minute scenario briefing before every National Event — super effective and aligns 100% with the ESN Code of Conduct."
  },
  {
    title: "International Erasmus Games (IEG) Prep: Running Inclusive Local Sports Qualifiers",
    tags: ["community-meeting"],
    lead: "IEG season is approaching! How do you structure local futsal, volleyball, basketball, and athletics qualifiers so both competitive athletes *and* casual students have a blast?",
    prompt: "Share your tournament bracket and mixed-team tips!",
    r1: "We run **two tracks** on the same day: Competitive Qualifiers on Court A, and 'Just-for-Fun Mixed Shuffle Teams' on Court B — doubled turnout and created an amazing cheering crowd!",
    r2: "Providing **free fruit, refillable water jugs, and a first-aid volunteer** makes a huge difference in perceived event quality.",
    r3: "From the international events side: remember to verify student eligibility & ESNcard status early so your winning squad doesn't face last-minute registration stress!"
  },
  {
    title: "Sustainability in Action: Cutting Single-Use Waste at International Dinners",
    tags: ["recommendations"],
    lead: "International Dinners are awesome, except the mountain of disposable plates and forks afterwards always breaks our hearts. How did your section go zero-waste without renting an industrial dishwasher?",
    details: { summary: "Our BYO-Plate system in Debrecen", content: "- Students bring their own plate, mug & fork (or pay a €2 refundable deposit for a reusable hard-plastic set)\n- Washing station with eco-soap at the exit\n- Cut landfill waste by 92%!" },
    prompt: "Did BYO cutlery work for your students?",
    r1: "YES! The €2 refundable reusable cup/plate deposit worked like magic in Vienna — 95% of students brought their own mug when we reminded them twice on Instagram!",
    r2: "We also partnered with our university canteen to borrow 150 real plates and run them through their industrial dishwasher for €20.",
    r3: "Labeling every dish with **vegan / vegetarian / allergen cards** also drastically reduced food waste because people only took what they could actually eat!"
  },
  {
    title: "Social Inclusion & Civic Engagement: Partnering With Local NGOs & Animal Shelters",
    tags: ["recommendations"],
    lead: "Erasmus students love giving back to their host city, but short 1-semester stays can make traditional volunteering hard. What **one-off civic engagement activities** work best for international students?",
    poll: { name: "ta_civic_events", options: ["Dog-walking / animal shelter support day", "City park or beach clean-up", "Cooking / food-bank packing with local NGO", "Intergenerational tea / digital skills with local seniors"] },
    prompt: "Share a local NGO partnership that genuinely helped both sides!",
    r1: "Our monthly **Dog-Walking Morning at the local shelter in Cork** fills up in 4 minutes every single time — and the shelter gets 30 extra pairs of hands!",
    r2: "In Cyprus our sections partnered with a coastal conservation NGO for a **turtle-nesting beach clean-up** — educational, active, and super memorable.",
    r3: "Key ethical tip: always ask the local NGO *what they actually need* rather than inventing a photo-op activity that creates extra work for their staff!"
  },
  {
    title: "Evaluating Trainings Beyond 'Happy Sheets': Measuring Real Skill Transfer",
    tags: ["guidelines"],
    lead: "Every training ends with a 1–5 smiley-face form where everyone clicks 5/5 because the coffee was nice. How do trainers in T&A check whether participants *actually* applied what they learned 4 weeks later?",
    prompt: "Share your favourite follow-up evaluation habit!",
    r1: "At the end of every session in Tartu, participants write a **'Postcard to Myself in 30 Days'** with 1 concrete action they will try — we email/hand it back a month later with a 2-question check-in!",
    r2: "We ask trainers to include a **live 15-minute 'Apply It to Your Real Section' work block** before the workshop ends so people leave with an actual draft, not just notes.",
    r3: "Love the 30-day postcard idea! Adopting that for our next National Training Event in Armenia."
  },
  {
    title: "Cultural Trips That Go Deeper Than Tourist Checklists: Local Storytelling Tips",
    tags: ["community-meeting"],
    lead: "Instead of rushing 50 students past 4 landmarks for selfies, we started hiring **local student historians and grassroots tour guides** for our weekend trips in Seville. The feedback scores skyrocketed!",
    prompt: "How do you make day trips feel authentic and locally grounded?",
    r1: "Building in **90 minutes of unscheduled free exploration** + a curated local food map (not tourist traps!) makes trips feel way less like a school excursion.",
    r2: "In Greece we pair every archaeological trip with a **mini traditional dance or pottery workshop** run by a local artisan cooperative.",
    r3: "Sharing a short 5-bullet 'Cultural Context & Local Etiquette' card on the bus ride over also gets students super engaged before arriving!"
  },
  {
    title: "Co-Designing Online Workshops That Don't Feel Like a 90-Minute Lecture",
    tags: ["guidelines"],
    lead: "Many cross-NO trainings happen on Zoom/Meet where cameras turn off after 12 minutes. What interactive online facilitation tricks keep participants genuinely awake and participating?",
    prompt: "Drop your favourite online training tool or format!",
    r1: "**Never talk for more than 8 minutes without an interaction** (quick chat waterfall, 2-person breakout for 4 minutes, or a live Mentimeter/Miro board).",
    r2: "Small **3-person breakout rooms** beat 8-person rooms every single time — nobody can hide in silence, and introverts feel much safer speaking up!",
    r3: "Playing upbeat music for the first 3 minutes while people join + starting with a funny 30-second chat prompt sets an immediate warm tone."
  },
  {
    title: "Event Risk Assessment Template: Making Safety Planning Quick (Not Bureaucratic)",
    tags: ["handbook"],
    lead: "New event coordinators often skip risk planning because a 10-page form feels overwhelming. We shrunk ours to a **1-page 'Top 5 What-Ifs' card** (weather, transport delay, injury, overcrowding, accessibility) and 100% of teams actually use it now!",
    prompt: "What is the #1 'What-If' that saved one of your events recently?",
    r1: "**Rain backup venue!** Having a pre-booked university atrium saved our 120-person Welcome Picnic when a surprise thunderstorm hit 2 hours before start.",
    r2: "A **printed emergency contact card** in the lead organiser's pocket (in case phone battery dies on a mountain hike with no signal!).",
    r3: "Pre-checking the **last public transport departure** from rural venues so no student gets stranded at midnight!"
  },
  {
    title: "Running Accessible City Rallies & Treasure Hunts for Mixed-Mobility Groups",
    tags: ["recommendations"],
    lead: "City rallies are a Welcome Week staple, yet timed running races exclude students with mobility aids or chronic fatigue. How did you redesign your city rally to be 100% inclusive?",
    prompt: "Share your best non-speed-based rally mechanics!",
    r1: "Score on **creativity & teamwork points** instead of finishing fastest — plus verify every checkpoint is step-free and within a comfortable 2 km radius!",
    r2: "Include a mix of photo, trivia, audio, and local-conversation challenges so every personality type gets to shine.",
    r3: "Adding a clearly marked **accessible café stop** halfway through turned our rally into our highest-rated Welcome Week event!"
  },
  {
    title: "Pool of Trainers (PoT) Recruitment: Preparing Local Volunteers for National Training",
    tags: ["community-meeting"],
    lead: "How do NOs spot and nurture local volunteers who would make brilliant trainers before their first Training for Trainers (T4T)?",
    prompt: "What stepping-stone opportunities work best?",
    r1: "Invite enthusiastic local coordinators to **co-facilitate a 30-minute session** at a Regional Platform alongside an experienced PoT trainer — low pressure, huge learning!",
    r2: "In ESN Spain our 'Mini-T4T' weekend (just Saturday–Sunday) gives 15 local volunteers basic facilitation skills they can immediately use in their own sections.",
    r3: "Pairing every new PoT member with a **training mentor** for their first two events keeps quality high and prevents impostor syndrome!"
  },
  {
    title: "Weather-Proof Autumn & Winter Events: Best Indoor Socials on a Tight Budget",
    tags: ["community-meeting"],
    lead: "When it is dark at 16:00 and raining sideways, outdoor picnics are off the table. What are your top indoor events that cost under €30 to organise?",
    prompt: "Share your winter crowd-pleasers!",
    r1: "**DIY Origami / Tote-Bag Painting + Hot Chocolate Night** — super cosy, great conversation starter, and students leave with a souvenir!",
    r2: "**International Movie Night with Subtitles + 15-Minute Post-Film Chat** in a booked university lecture theatre (free venue!).",
    r3: "**Speed-Friending + Board Games** with warm spiced apple juice — always fills the room in November!"
  },
  {
    title: "Measuring Causes Impact: Simple Post-Event Metrics Beyond Headcount",
    tags: ["consultation"],
    lead: "Counting '45 attendees' is easy, but how do we show universities and ESN International the *real* impact of our Causes events (Skills, Culture, Sustainability, Inclusion)?",
    prompt: "What 2-question post-event pulse works best?",
    r1: "A single QR code at the exit with 2 questions: *'1 thing you learned or experienced today'* + *'Did you meet someone from another country/local community?'* — takes 20 seconds!",
    r2: "Tracking **concrete outputs** (kg of litter collected, number of school pupils reached, number of local students attending) makes annual reports sparkle.",
    r3: "Short 1-sentence student quotes (anonymised or with consent) alongside the numbers always win over university rectors!"
  },
  {
    title: "T&A Community Call: Vote on Next Month's Hands-On Facilitation Lab",
    tags: ["community-meeting"],
    lead: "Hey T&A! For next month's live session we want to do a **45-minute hands-on Facilitation Lab** where we test a technique live together. Pick your favourite!",
    poll: { name: "ta_next_lab", options: ["Designing High-Impact 30-Minute Micro-Workshops", "Handling Tough Questions & Dominant Voices in Debates", "Running Accessible Causes Events on a €0–€50 Budget", "Building a Local Pool of Trainers From Scratch"] },
    prompt: "Vote above and tell us if you want to co-facilitate a 10-minute demo!",
    r1: "Voted for Handling Dominant Voices — super relevant for both local workshops and National Assemblies!",
    r2: "Accessible Causes on €0–€50 gets my vote — happy to share our Debrecen zero-waste template live.",
    r3: "Awesome — calendar invite and prep link going out here on Monday!"
  }
])

# ===========================================================================
# 5. COMMUNICATION COMMUNITY — 15 topics (4 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-communication", "communication", [
  {
    title: "Comms Wiki: VIM-Compliant Canva & Figma Starter Templates Directory",
    wiki: true, tags: ["handbook"],
    lead: "Hello Communication Community! :art: Every autumn, brand-new local Communication Managers spend hours recreating the exact same event posters and Instagram carousels from scratch. Let's maintain a shared **VIM-compliant template directory** right here!",
    table: "| Template Pack | Format | VIM Fonts / Colours Checked? | Maintained By |\n| :--- | :--- | :---: | :--- |\n| **Welcome Week Schedule Carousel** | 1080×1350 (4:5) | Yes (`Oswald` / `Lato`, `#2e3192`) | ESN Porto |\n| **Meet the Board Reels Cover** | 1080×1920 (9:16) | Yes (safe-zone margins included) | ESN Antwerp |\n| **Event Poster + QR Print Flyer** | A4 / A3 PDF | Yes (WCAG AA contrast) | ESN Köln |",
    prompt: "Edit this Wiki to add links/descriptions of your NO's reusable templates!",
    r1: "Added our **ESN Poland Bilingual Event Carousel Pack** (includes a pre-built alt-text prompt box right in the Canva notes!).",
    r2: "Having the **4:5 portrait ratio** (1080×1350) pre-set saves so many new designers from accidentally posting tiny 1:1 squares that get cropped in the feed!",
    r3: "Verified all three packs against the Visual Identity Manual — zero ESN Star distortions and crisp contrast throughout. :white_check_mark:"
  },
  {
    title: "Short-Form Video Strategy (Reels & TikTok): What Hooks Students in the First 2 Seconds?",
    tags: ["community-meeting"],
    lead: "Our polished event aftermovies get 400 views, while a 9-second shaky clip of students trying local pastries gets 12,000 views. What video formats are working best for your section right now?",
    poll: { name: "comms_video_hooks", options: ["POV / Relatable Erasmus humour", "Quick '3 Things to Know in [City]' utility tips", "Fast-cut event recap with bold Oswald captions", "Student street interviews (30 seconds)"] },
    prompt: "Share your best low-effort Reel win from this semester!",
    r1: "**30-second student street interviews** (*'What surprised you most about Milan in Week 1?'*) take 15 minutes to film with a phone and consistently outperform everything else!",
    r2: "Adding **burned-in high-contrast Lato subtitles** + keeping clips under 18 seconds boosted our completion rate by 45% in Antwerp.",
    r3: "Pro tip from Georgia: film 3 quick Reels in a single afternoon during Welcome Week so you have a 3-week buffer when exams hit!"
  },
  {
    title: "Photography Consent at Events: Practical Opt-Out Wristbands & Signage",
    tags: ["guidelines"],
    lead: "GDPR & respectful photography matter hugely — not every student wants their face on a 20,000-follower Instagram page. How does your section handle photo consent smoothly at big events?",
    checklist: ["Clear 'Photography in progress' poster at event entrance", "Opt-out coloured wristband or sticker for students who prefer not to be photographed", "Photographers briefed to honour opt-out wristbands & delete on request", "Simple 'Request Photo Removal' link in Instagram bio / website footer"],
    prompt: "Have opt-out stickers/wristbands worked smoothly in your city?",
    r1: "Yes! Bright neon dot stickers on the shoulder in Milan made it effortless for our photographer to spot who wanted to stay off camera — zero awkwardness.",
    r2: "We also remind photographers to **ask directly before taking close-up portraits** (wide crowd shots are fine, close-ups always get a quick thumbs-up first).",
    r3: "Great practice! Aligning with the ESN Inclusive Communication Manual means representing diverse students authentically *and* respectfully."
  },
  {
    title: "Tone of Voice Audit: Balancing Fun Student Energy With Professional Advocacy",
    tags: ["recommendations"],
    lead: "On Instagram we want to sound warm, witty, and approachable; on LinkedIn and university press releases we need to sound credible to rectors and National Agencies. How do you manage two tones without feeling split-personality?",
    prompt: "Share your channel-by-channel tone cheat sheet!",
    r1: "Same ESN values everywhere, just different volume knobs: **Instagram/TikTok** = friendly peer mentor; **LinkedIn/Website** = proud youth-policy partner; **WhatsApp** = ultra-clear logistics (bullet points + exact times!).",
    r2: "In ESN Malta we also avoid insider ESN acronyms (*GA, NR, VIM, FICO, EWP*) on public student channels — always spell it out in plain English!",
    r3: "Banning internal ESN jargon on student-facing channels is the single biggest clarity upgrade any Comms team can make!"
  },
  {
    title: "ESN Colour Contrast Cheat Sheet: Using Cyan, Magenta, Green & Orange Safely",
    tags: ["guidelines"],
    lead: "The ESN VIM palette is gorgeous, but **ESN Cyan (`#00aeef`), Green (`#7ac143`), and Orange (`#f47b20`) fail WCAG AA contrast as small text on white**! Here is the quick pairing card we pin in our Köln design workspace:",
    table: "| Background | Safe Text Colour | Use Case |\n| :--- | :--- | :--- |\n| **White (`#ffffff`)** | ESN Dark Blue (`#2e3192`) or Black (`#000000`) | Body copy, links, captions |\n| **ESN Dark Blue (`#2e3192`)** | White (`#ffffff`) or Cyan (`#00aeef`) large headings | Hero banners, dark cards |\n| **ESN Cyan / Green / Orange** | Black (`#000000`) bold large text only | Accent pills, badges, dividers |",
    prompt: "What contrast checker plugin do your designers use?",
    r1: "We installed the free **Stark / Able contrast checker** in Figma and Canva — takes 2 seconds before exporting any poster!",
    r2: "Using ESN Dark Blue `#2e3192` as our default text/button colour instantly made our website and Instagram carousels look 10x cleaner and more legible.",
    r3: "Pinning this pairing card in the ComCom VIM Clinic too — crystal clear!"
  },
  {
    title: "LinkedIn for Local Sections & NOs: What Actually Attracts Sponsors & Universities?",
    tags: ["community-meeting"],
    lead: "Most sections ignore LinkedIn completely, yet it is the #1 platform where **university rectors, Erasmus+ National Agencies, and corporate sponsors** check whether ESN is legit. What works on LinkedIn?",
    poll: { name: "comms_linkedin_focus", options: ["Highlighting volunteer impact & alumni stories", "Sharing Erasmus+ advocacy & ESNsurvey stats", "Thanking university & corporate partners publicly", "We don't have a LinkedIn page yet"] },
    prompt: "How often do you realistically post on LinkedIn?",
    r1: "Just **2 quality posts a month** (e.g. a Welcome Week impact recap with 3 clear numbers + a thank-you to our IRO) got us invited to speak at our university's annual leadership forum!",
    r2: "Tagging the university's official page and local partner companies multiplies organic reach massively — their comms teams almost always reshare!",
    r3: "Bonus: local board members love sharing LinkedIn posts that showcase their leadership skills to future employers!"
  },
  {
    title: "Crisis Communication 101: Handling Last-Minute Event Cancellations Calmly",
    tags: ["guidelines"],
    lead: "When a train strike or severe storm forces you to cancel a 100-person trip 12 hours before departure, clear communication prevents panic. What is your section's rapid-response checklist?",
    details: { summary: "Our 15-minute cancellation protocol in Warsaw", content: "1. Confirm exact refund/reschedule facts with Treasurer first\n2. Post one clear pinned message in WhatsApp + email ticket holders\n3. Update Instagram story & event page immediately\n4. Assign 1 person to answer DMs calmly with the exact same FAQ text" },
    prompt: "Any lessons learned from a tough last-minute reschedule?",
    r1: "Always communicate **what happens to their money in the very first paragraph** — 90% of angry DMs vanish the second students see a clear refund/reschedule date!",
    r2: "Pre-writing a calm, empathetic 4-line template *before* an emergency happens stops anyone from firing off a stressed message at midnight.",
    r3: "In Azerbaijan we also post a clear follow-up once refunds are processed so trust actually ends up *higher* than before!"
  },
  {
    title: "Bilingual & Multilingual Captions: Keeping Posts Clean Without Walls of Text",
    tags: ["recommendations"],
    lead: "For recruitment posts aimed at local students *and* international events aimed at Erasmus students, cramming two full languages into one Instagram caption can get messy. How do you format bilingual posts?",
    prompt: "Flags, clear dividers, or separate slides?",
    r1: "**English first** for Erasmus events (with a neat `---` divider and local language below for local-student recruitment). Never mix two languages inside the same sentence!",
    r2: "Use clean text tags like `[EN]` / `[PL]` instead of country flags — flags confuse screen readers and don't always match languages cleanly (e.g. Belgium, Switzerland, Austria!).",
    r3: "Huge +1 on `[EN]` / `[NL]` / `[FR]` text tags — straight out of the ESN Inclusive Communication Manual!"
  },
  {
    title: "Email Newsletters in 2026: Are Students Still Opening Them?",
    tags: ["consultation"],
    lead: "Everyone says students only read Instagram, yet our monthly **'5 Things Happening This Month in Tampere'** email still hits a 52% open rate! Is anyone else seeing a newsletter comeback?",
    poll: { name: "comms_newsletter", options: ["Yes — weekly/biweekly digest works great", "Monthly roundup only", "Only for Welcome Week & major announcements", "We stopped email newsletters completely"] },
    prompt: "What keeps your newsletter open rate above 40%?",
    r1: "Short, scannable, **zero walls of text**: 5 bulleted events with direct ticket links + 1 useful local tip (e.g. how to buy a student bus pass). Takes 30 seconds to read!",
    r2: "Students who deleted Instagram during exams *still* check their university email — newsletters reach a whole audience social algorithms hide!",
    r3: "And sending from a clean domain with an obvious 1-click unsubscribe keeps GDPR compliance spotless."
  },
  {
    title: "Designing Event Posters That Work Both on Phone Screens AND Campus Noticeboards",
    tags: ["guidelines"],
    lead: "A poster with 9-point font looks unreadable on Instagram, while a minimalist Reel cover misses key info when printed on an A4 campus noticeboard. How do your designers handle both without doing double work?",
    prompt: "Share your quick 2-format workflow!",
    r1: "Design the **4:5 Instagram graphic clean** (Title + Date + Visual hook only — put full details in the caption!), then duplicate the artboard and add a **bottom strip with venue + QR code** for print!",
    r2: "Rule of 3 on any graphic: **What, When, Where** readable from 2 metres away. Everything else belongs in the caption or link-in-bio!",
    r3: "Using Canva Magic Resize + locked VIM brand kit styles cut our weekly design time in Milan from 4 hours to 45 minutes."
  },
  {
    title: "Storytelling Without Stereotypes: Covering Cultural Nights Respectfully",
    tags: ["recommendations"],
    lead: "When promoting cultural events (Country Presentations, International Dinners), how do we celebrate heritage authentically while avoiding cliché stereotypes or caricatures?",
    prompt: "Share your best respectful storytelling habit!",
    r1: "**Let students tell their own stories!** Ask the presenting students to pick the photos, facts, and music they want featured instead of pulling generic stock photos.",
    r2: "Highlight everyday contemporary culture (local music, street food, student humour, nature) alongside history — feels way more genuine and respectful.",
    r3: "Straight out of the ESN Inclusive Communication Manual — 'nothing about us without us' applies to cultural storytelling too!"
  },
  {
    title: "Managing Shared Photo Libraries: Google Drive vs Nextcloud vs Immich",
    tags: ["cm-qa"],
    lead: "After every Welcome Week we have 2,000 raw photos scattered across 4 photographers' phones and nobody can find a single clean picture 6 months later. How do you organise your section's media archive?",
    prompt: "Share your folder naming convention!",
    r1: "Strict folder naming: `YYYY-MM-DD_EventName_Photographer` + a **`BEST_OF_20` subfolder** inside every event so social media managers don't have to scroll through 400 blurry shots!",
    r2: "We also maintain a single **`VIM_Approved_Hero_Photos`** folder of 30 high-res, consent-cleared photos for press releases, sponsorship decks, and annual reports.",
    r3: "Adding a 1-word tag (`consent-ok`) to hero photos saves so much second-guessing a year later!"
  },
  {
    title: "Onboarding Non-Designers to Comms: 30-Minute VIM Crash Course",
    tags: ["handbook"],
    lead: "Smaller sections rarely have a professional graphic designer on the board — usually an enthusiastic volunteer steps up to learn Canva from scratch. What are the **5 absolute VIM non-negotiables** to teach in 30 minutes?",
    prompt: "What belongs in the 30-minute VIM starter pack?",
    r1: "1) Never stretch/recolour the ESN Star. 2) `Oswald` for headings, `Lato` for body. 3) Keep Star clear space. 4) Dark Blue `#2e3192` for readable text on white. 5) Always write alt-text!",
    r2: "Give them **5 locked Canva templates** on Day 1 where the logo and fonts are already fixed — confidence skyrockets immediately!",
    r3: "ComCom is turning those exact 5 rules into a 1-page printable cheat sheet for every local section!"
  },
  {
    title: "Collaborative Cross-Section Campaigns: Syncing Social Posts for Erasmus Days",
    tags: ["community-meeting"],
    lead: "Erasmus Days is always louder when all sections in an NO (or across Europe!) drop coordinated visuals in the same week. How early should NO Comms teams share campaign toolkits?",
    prompt: "What is the sweet spot — 2 weeks or 4 weeks ahead?",
    r1: "**3–4 weeks ahead** with editable templates + suggested copy! Anything under 7 days gets missed by busy local volunteers during midterms.",
    r2: "Include 1 super-easy **Story Sticker / 'Add Yours' prompt** so even tiny sections with zero design time can join in 30 seconds!",
    r3: "Great tip — scheduling our next Erasmus Days toolkit drop 4 weeks in advance!"
  },
  {
    title: "Comms Community Call: Pick Next Month's Live Design & Copy Clinic",
    tags: ["community-meeting"],
    lead: "Hey Comms Community! Vote on what you want to tackle together in next month's live clinic!",
    poll: { name: "comms_next_clinic", options: ["Live Poster & Carousel Critique (Bring Your Drafts!)", "Short-Form Video Scripting & Subtitling Speedrun", "Inclusive Communication & Alt-Text Hands-On Audit", "Building a Zero-Stress Semester Content Calendar"] },
    prompt: "Vote above and drop any draft links you'd like reviewed!",
    r1: "Live Poster Critique gets my vote — seeing real before/after tweaks in 5 minutes teaches way more than reading a manual!",
    r2: "Inclusive Comms & Alt-Text Audit +1! Would love to test our recruitment captions live.",
    r3: "Awesome — we will run the top-voted clinic next Thursday at 19:00 CET!"
  }
])

# ===========================================================================
# 6. IT COMMUNITY — 12 topics (3 polls, 1 Wiki)
# ===========================================================================
add_specs(specs, "community-it", "it-community", [
  {
    title: "IT Wiki: Local Section Tech Stack & Open-Source Tools Comparison (2026)",
    wiki: true, tags: ["handbook"],
    lead: "Welcome to our shared **ESN IT Community Tech Stack Wiki**! :computer: Whether you run a 10-person section or a 40-section NO, let's document lightweight, handover-friendly tools that actually survive board transitions.",
    table: "| Category | Recommended ESN / Open-Source Tool | Hosting Effort | Notes |\n| :--- | :--- | :---: | :--- |\n| **Section Website** | ESN Satellite (Drupal) | Low (managed) | VIM-compliant out of the box |\n| **Ticketing** | Pretix / Tally + Stripe | Low–Medium | Clean CSV exports for treasurers |\n| **Auth / SSO** | ESN Accounts (OAuth 2.0 / OIDC) | Low | Auto-revokes access on board change |\n| **Monitoring** | Uptime Kuma | Low | Instant Telegram/Discord alerts |",
    prompt: "Edit this Wiki to add tools your section swears by (and tools to avoid!).",
    r1: "Added **Uptime Kuma** (5-minute Docker setup) — knowing our registration form is down 2 minutes *before* 200 students message Instagram is priceless!",
    r2: "Added **Cloudflare Free DNS + Pages** for static event microsites — zero server maintenance and instant HTTPS.",
    r3: "Great living reference! Let's keep flagging handover complexity so small sections don't get stuck maintaining Kubernetes clusters."
  },
  {
    title: "DNS, Domains & SSL Handover: Preventing the Annual 'Our Website Expired!' Panic",
    tags: ["guidelines"],
    lead: "Every summer at least three local sections accidentally let their `.org` domain expire because it was registered under a 2022 webmaster's personal GoDaddy account. How does your NO centralise domain management?",
    poll: { name: "it_domain_mgmt", options: ["NO holds all section subdomains (*.esn.xx)", "Section owns domain under shared org registrar account", "University hosts section subdomain", "Still figuring out who owns our domain!"] },
    prompt: "Share your domain governance setup!",
    r1: "Centralising under **`*.esn.xx` subdomains managed by the National Webmaster** solved expired domains permanently for us — local sections get free DNS records and zero registrar bills!",
    r2: "Where sections own a custom domain, we require `it@section.esn.org` as the registrant email + registrar billing linked to the section's finance card.",
    r3: "Also: enable **auto-renew + registrar transfer lock** and add a calendar reminder 60 days before expiry!"
  },
  {
    title: "Automating Welcome Week Check-In With QR Codes (Without Paid Enterprise Apps)",
    tags: ["feature-request"],
    lead: "Checking 300 students off a printed alphabetical spreadsheet at the door creates a 40-minute queue. Has anyone built a lightweight **QR check-in flow** using Pretix, Google Sheets, or a tiny web app?",
    details: { summary: "What we need in Bucharest", content: "- Offline-tolerant (basement venues have terrible 4G!)\n- Works on 3 volunteers' phones simultaneously\n- Flags duplicate scans immediately" },
    prompt: "What worked smoothly at your last 200+ person event?",
    r1: "**PretixSCAN** (free mobile app with Pretix) syncs across multiple phones and works offline in basement venues — literally scans 40 people per minute!",
    r2: "For free events without ticketing, we generated unique QR codes in a tiny script and used a PWA scanner backed by PocketBase — took 1 evening to build!",
    r3: "Pro tip from Split: always keep **2 volunteers scanning + 1 separate 'Problem Desk' volunteer** so one missing ticket never blocks the entire queue!"
  },
  {
    title: "GitHub Organisation Hygiene for ESN Sections & NOs: Repos, Secrets & Permissions",
    tags: ["github"],
    lead: "We are cleaning up our NO's GitHub org ahead of board transition and found 14 alumni with Owner permissions and 2 archived repos with old API keys in commit history. What is your baseline GitHub hygiene checklist?",
    checklist: ["Require 2FA for all GitHub organisation members", "Use GitHub Teams (e.g. `webmasters`, `alumni-readonly`) instead of per-user grants", "Enable secret scanning & Dependabot security updates", "Rotate any exposed API tokens immediately via `.env.example` patterns"],
    prompt: "Any favourite GitHub Actions templates for section websites?",
    r1: "We run a 10-line GitHub Action that lints Markdown, checks broken links, and deploys static docs to GitHub Pages on every PR merge — zero manual FTP uploads!",
    r2: "Using **GitHub Environments with required reviewers** stopped accidental pushes straight to production right before Welcome Week.",
    r3: "Also: keep a pinned `HANDOVER.md` in every repo explaining *how to run locally in 3 commands* and *where the deployment lives*!"
  },
  {
    title: "GDPR-Friendly Analytics for Section Websites: Plausible vs Umami vs Matomo",
    tags: ["rfc"],
    lead: "We want to drop Google Analytics from our section website so we can ditch the annoying cookie banner and respect student privacy. Which lightweight privacy-first analytics tool do you prefer?",
    poll: { name: "it_analytics_tool", options: ["Umami (self-hosted or cloud)", "Plausible Analytics", "Matomo", "Server logs / Cloudflare Web Analytics (zero cookies)"] },
    prompt: "How much RAM/effort does your setup take?",
    r1: "**Cloudflare Web Analytics** is completely free, zero cookies, zero server maintenance, and gives us everything our Comms team actually checks (top pages + mobile vs desktop)!",
    r2: "We self-host **Umami** on a tiny €4/month VPS alongside Uptime Kuma — uses ~80 MB RAM and gives clean per-campaign UTM tracking for Welcome Week.",
    r3: "Ditching cookie pop-ups also noticeably improved our mobile Lighthouse performance score in Riga!"
  },
  {
    title: "Email Deliverability (SPF, DKIM, DMARC): Why Section Emails Land in Gmail Spam",
    tags: ["bug-report"],
    lead: "Half of our Welcome Week confirmation emails landed in Gmail's Spam folder this September! Turns out our DNS had no **DMARC** record and our newsletter tool wasn't in our **SPF** record. Quick PSA for all webmasters:",
    details: { summary: "3 DNS records every ESN domain should check in 5 minutes", content: "1. `SPF` (TXT): authorise Google Workspace + any transactional mailer (Brevo/Postmark)\n2. `DKIM` (TXT/CNAME): enable signing in your mail admin panel\n3. `DMARC` (TXT at `_dmarc`): start with `v=DMARC1; p=none;` then move to `p=quarantine;`" },
    prompt: "Has Gmail/Yahoo's 2024–2026 sender enforcement bitten any other sections?",
    r1: "YES! Setting up DKIM + DMARC + testing with `mail-tester.com` bumped our score from 5.5/10 to 10/10 in 15 minutes!",
    r2: "Also watch out for sending 400 BCC emails from a normal Gmail inbox — use a proper transactional/newsletter tool so your whole domain doesn't get rate-limited.",
    r3: "Adding an automated DNS health check for all NO domains to our IT Committee quarterly audit!"
  },
  {
    title: "Satellite CMS Tips: Speeding Up Image Uploads & Mobile Page Load",
    tags: ["satellite"],
    lead: "Comms volunteers love uploading 8 MB raw DSLR photos straight into Satellite news articles, making mobile pages crawl on campus Wi-Fi. How are you handling automatic image optimisation?",
    prompt: "Share your Satellite image workflow!",
    r1: "We added a 2-line reminder right above the upload box: *'Resize to max 1600px wide or drop into Squoosh.app first'* — cut average page weight from 11 MB to 900 KB!",
    r2: "Converting hero banners to **WebP** with responsive `srcset` cut our mobile Largest Contentful Paint (LCP) in half in Vilnius.",
    r3: "Good news: Satellite's media pipeline already supports WebP conversion cleanly — happy to share the config snippet if anyone needs it!"
  },
  {
    title: "Backup & Restore Drills: Have You Actually Tested Restoring Your Database?",
    tags: ["guidelines"],
    lead: "Reminder from painful experience: **an untested backup is not a backup!** In Reykjavík we started doing a 15-minute 'Restore Drill' every August during board handover.",
    prompt: "How do you automate off-site backups cheaply?",
    r1: "Nightly `pg_dump` encrypted with `restic` straight to a €1/month Backblaze B2 / Hetzner Storage Box — takes 30 lines of bash and restores cleanly in 2 minutes!",
    r2: "Just like we did for this exact Discourse demo repo — `pg_dump -Fc` + `uploads.tar.gz` makes moving or recovering a whole forum dead simple!",
    r3: "Adding a 1-line Telegram alert whenever a nightly backup fails so silent cron failures never go unnoticed."
  },
  {
    title: "Building Lightweight Internal Forms: Tally vs Nextcloud Forms vs Google Forms",
    tags: ["community-meeting"],
    lead: "What form builder does your section use for event sign-ups, volunteer applications, and reimbursement claims? Looking for something GDPR-clean with conditional logic and webhook support.",
    poll: { name: "it_forms_tool", options: ["Google Forms (via ESN Workspace)", "Tally.so", "Nextcloud Forms / LimeSurvey", "Pretix / custom form"] },
    prompt: "Bonus points if it integrates cleanly with spreadsheets or Discord/Slack alerts!",
    r1: "**Tally** has been a game-changer for us in Ankara — free conditional logic, clean mobile UX, and native webhooks straight to our Treasurer sheet!",
    r2: "For sensitive HR/Wellbeing forms we stick strictly to our **self-hosted LimeSurvey / Nextcloud Forms** so zero personal data leaves EU servers.",
    r3: "Agreeing on a simple data-retention rule (auto-delete event sign-up sheets 60 days after the event) is even more important than which tool you pick!"
  },
  {
    title: "Dark Mode & Accessibility Testing for Custom Section Apps",
    tags: ["rfc"],
    lead: "We just added an ESN Dark Mode palette (`#00aeef` primary accents on `#111827` dark slate) to our local Buddy Portal in Split — sharing a quick CSS variable starter snippet for anyone building ESN web apps:",
    details: { summary: "ESN VIM Light + Dark CSS custom properties", content: "```css\n:root { --esn-primary: #2e3192; --esn-bg: #ffffff; --esn-fg: #111827; }\n@media (prefers-color-scheme: dark) { :root { --esn-primary: #00aeef; --esn-bg: #111827; --esn-fg: #f9fafb; } }\n```" },
    prompt: "Anyone else using CSS tokens aligned with the ESN Visual Identity Manual?",
    r1: "Stealing those exact tokens for our ESN UK web portal! Switching `#2e3192` → `#00aeef` in dark mode keeps WCAG AAA readability in *both* modes.",
    r2: "Don't forget `prefers-reduced-motion: reduce` for any animated carousels or star spinners too!",
    r3: "That exact dual-palette approach is what powers this Discourse forum's ESN Light & Dark themes — super clean!"
  },
  {
    title: "Recruiting Local Webmasters: You Don't Need a CS Degree to Run Section IT",
    tags: ["community-meeting"],
    lead: "Half of our sections leave the Webmaster seat empty because students assume they need to be a senior full-stack engineer. How do you pitch the Local IT role realistically?",
    prompt: "What skills actually matter most for a Local Webmaster?",
    r1: "Honesty! 80% of local IT is **managing Google Workspace/ESN Accounts, updating Satellite pages, and keeping tidy documentation** — you can learn it in one weekend!",
    r2: "Mentioning that ESN IT volunteers get hands-on experience with OAuth, DNS, Linux, and GitHub (real CV gold!) attracted 3 informatics freshmen in Bucharest.",
    r3: "And having an active IT Community forum right here means no new webmaster ever has to debug alone at midnight!"
  },
  {
    title: "IT Community Monthly Sync: Vote on Next Technical Deep-Dive",
    tags: ["community-meeting"],
    lead: "Hey IT Community! Which 45-minute technical demo should we host on our next monthly community call?",
    poll: { name: "it_next_sync", options: ["ESN Accounts OAuth 2.0 Integration Walkthrough", "Satellite Performance & Accessibility Audit Live", "Docker Compose & Automated Backups for Beginners", "Pretix + Stripe Cashless Event Setup"] },
    prompt: "Vote above and feel free to volunteer a 10-minute lightning demo!",
    r1: "ESN Accounts OAuth 2.0 walkthrough gets my vote — especially mapping userinfo claims cleanly!",
    r2: "Docker Compose & Backups for Beginners +1 — super helpful for brand-new local webmasters.",
    r3: "Awesome — I will prep a live sandbox demo and post the repo link right here beforehand!"
  }
])

# ===========================================================================
# 7. IT COMMUNITY & DIGITAL TOOLS (standalone id 21) — 5 topics (1 poll)
# ===========================================================================
add_specs(specs, "it-community", "ga-app", [
  {
    title: "Discourse Demo Deployment Guide: Running This Repo Locally via Docker Compose",
    tags: ["github", "rfc"],
    lead: "We published the full reproducible snapshot of this ESN GA Discourse demo on GitHub (`Piratepie/esn-ga-discourse-demo`). Sharing quick onboarding notes for anyone spinning it up on Windows, macOS, or Linux:",
    details: { summary: "3-step local startup checklist", content: "1. Clone the repo and verify Docker Desktop / WSL2 is running\n2. Restore `backup/discourse_development.dump` + `backup/uploads.tar.gz`\n3. Sign in with `admin@localhost.test` or any of the 110 fictional `@localhost.test` demo accounts" },
    prompt: "Drop any OS-specific quirks you hit during setup so we can patch the README!",
    r1: "Tested on Ubuntu 24.04 — restored in under 45 seconds! Having pre-seeded isolated communities makes testing role permissions effortless.",
    r2: "On Windows WSL2, remember to restart `discourse_dev` from inside `wsl` if Docker Desktop restarts after a Windows Update so `/src` mounts cleanly.",
    r3: "Adding a 1-line troubleshooting note for WSL2 mounts to the repo README!"
  },
  {
    title: "Automating Group Sync Between ESN Accounts & Discourse (Webhook vs Nightly Cron)",
    tags: ["esn-accounts", "rfc"],
    lead: "Once ESN Accounts OAuth 2.0 is live in production, we need a clean way to keep Discourse groups (`national_boards`, `community_it`, `community_bfc`, etc.) in sync when boards transition every July.",
    poll: { name: "it_role_sync_arch", options: ["Sync roles on every OAuth login (zero cron needed)", "Nightly cron job pulling ESN Accounts API", "Event-driven webhook from ESN Accounts", "Hybrid: sync on login + nightly cleanup of expired roles"] },
    prompt: "What edge cases should we handle (e.g. outgoing NRs during the 2-week GA handover)?",
    r1: "**Hybrid (sync on login + nightly expiry cleanup)** is the cleanest — new NRs get instant access the second they log in, and expired mandates are tidied up even if they never log back in.",
    r2: "Crucial governance detail: add a **14-day grace period** (or manual GA CT override group) so outgoing NRs can finish handover discussions without getting cut off mid-sentence!",
    r3: "Agreed! Zero hard-coded group IDs — map cleanly by ESN Accounts role slugs in a single JSON config."
  },
  {
    title: "Discourse Mobile Experience & Push Notifications: Testing DiscourseHub App",
    tags: ["feature-request"],
    lead: "A big argument for Discourse over email lists is mobile usability. We tested the official **DiscourseHub** iOS/Android app + PWA push notifications — sharing quick findings on battery, digest emails, and offline reading.",
    prompt: "Do delegates prefer mobile push notifications or weekly email digests?",
    r1: "For GA topics, **Watching First Post + Weekly Summary Email** keeps inbox noise near zero while still surfacing every statutory notice immediately!",
    r2: "PWA install on Android felt indistinguishable from a native app — and dark mode respected the phone's system theme automatically.",
    r3: "Great data point to include in the GA Pilot feedback survey!"
  },
  {
    title: "Discourse Upgrade & Maintenance Runbook: How Much Admin Time Does It Really Take?",
    tags: ["guidelines"],
    lead: "National Boards and the IB rightly ask: *'Who maintains this after the pilot?'* Based on standard Discourse Docker production installs, here is the realistic monthly maintenance budget:",
    table: "| Task | Frequency | Typical Time |\n| :--- | :--- | :---: |\n| **One-click Web UI security/minor upgrade** | Monthly | 10 min |\n| **CLI `./launcher rebuild app` (major/OS update)** | Quarterly | 15 min |\n| **Automated S3 backup + restore check** | Automated / Semi-annual test | 15 min |",
    prompt: "Anything else we should factor into the IT Committee SLA for a GA pilot?",
    r1: "Pinning to Discourse's `stable` or `tests-passed` branch with automated off-site S3 backups keeps maintenance well under **1 hour per month**.",
    r2: "We should also ensure **at least 3 IT Committee / GA CT admins** hold SSH & backup keys so there is zero single-point-of-failure.",
    r3: "Super reassuring numbers — well within ESN IT's existing Docker maintenance footprint!"
  },
  {
    title: "API & Webhook Ideas: Surfacing New Statutory Notices in GA Telegram / Slack Channels",
    tags: ["feature-request", "github"],
    lead: "Even if the forum is our source of truth, many delegates live in Telegram/WhatsApp/Slack. Discourse has built-in **category RSS feeds and webhooks** so every new topic in *Statutory Notices* can automatically post a 1-line alert with a link!",
    prompt: "Would a read-only Telegram announcement bridge help bridge adoption during the pilot?",
    r1: "100% yes! A read-only bot posting `📢 New Statutory Notice: [Title] — read & reply on the GA Forum` drives delegates straight into the forum without duplicating discussions!",
    r2: "Keep the bot strictly **one-way** (notifications only) so debates actually happen in threaded Discourse topics instead of splitting across two platforms.",
    r3: "I can spin up a 40-line Cloudflare Worker webhook bridge for that in 20 minutes if the pilot gets approved!"
  }
])

# ===========================================================================
# 8. GA PROPOSALS, AMENDMENTS & ELECTIONS — 7 topics (1 poll, 1 Wiki)
# ===========================================================================
add_specs(specs, "ga-proposals", "ga-autumn-2026", [
  {
    title: "Wiki: Co-Drafting Friendly Amendments on Remote Voting Fallback Procedures",
    wiki: true, tags: ["statutory-amendment", "open-for-amendments"],
    lead: "Dear National Boards, following the pre-GA consultation on hybrid/online voting resilience, let's co-draft a clean set of **friendly amendments** to the Internal Rules in this shared Wiki before the formal submission deadline.",
    table: "| Section | Current Ambiguity | Proposed Clarification |\n| :--- | :--- | :--- |\n| **Connectivity Drop** | Unclear grace window if a voting delegate disconnects | 3-minute technical pause verified by GA CT before closing ballot |\n| **Proxy Handover** | Late proxy forms emailed during plenary | Digital proxy transfer logged with GA Administrator 30 min pre-vote |",
    prompt: "Edit the table directly or add your NO's legal feedback below!",
    r1: "ESN Bulgaria supports the 3-minute verified technical pause — we experienced a 90-second Wi-Fi drop at an online GA two years ago and having a clear rule avoids procedural stress.",
    r2: "From ESN UK: let's make sure the wording explicitly states that the GA Chair announces the pause aloud so all NOs know the ballot window is extended equally.",
    r3: "ESN Ukraine +1! Also worth adding a clear fallback protocol if an NO's main delegate loses power completely and their designated deputy takes over."
  },
  {
    title: "Proposal Discussion: Standardising Pre-GA Consultation Windows to Minimum 21 Days",
    tags: ["consultation", "internal-rules"],
    lead: "Several NOs with bi-weekly National Board meetings struggle to gather genuine local section input when a major policy proposal lands only 10 days before the deadline. Should we propose a standard **21-day minimum consultation window** for major strategic proposals?",
    poll: { name: "ga_consultation_window", options: ["Yes — 21 days minimum for major proposals", "14 days is sufficient if posted on the forum early", "Tiered: 28 days for Statutes, 14 days for Internal Rules", "Keep flexible based on IB/GA CT timeline"] },
    prompt: "How many days does your NO realistically need to consult local sections?",
    r1: "ESN Cyprus votes for the **tiered model (28 days Statutes / 14 days Internal Rules)** — statutory changes genuinely need a full local-section feedback loop!",
    r2: "From ESN Serbia: having proposals posted early on a forum like this *already* doubles our effective consultation time because we can ask clarifying questions immediately instead of waiting for a live Q&A call.",
    r3: "ESN Slovakia agrees — predictable consultation timelines also help smaller NOs plan their National Platform agendas months ahead."
  },
  {
    title: "GA Elections Q&A Format: Should Candidates Answer Written Forum Questions Before Plenary?",
    tags: ["elections", "recommendations"],
    lead: "During live GA plenaries, election Q&As are always tight on time and delegates with tricky follow-up questions often run out of microphone slots. What if every candidate had a dedicated **written Q&A thread** here 10 days before the GA?",
    prompt: "Would written pre-GA candidate threads improve election quality for your NO?",
    r1: "Huge yes from ESN Iceland! Reading thoughtful written answers ahead of time lets National Boards discuss candidates properly *before* flying to the GA.",
    r2: "ESN Malta agrees — plus written Q&As are much fairer to non-native English speakers who can take 5 minutes to formulate a nuanced answer rather than improvising under a 60-second timer!",
    r3: "From ESN Georgia: we should just set a fair cap (e.g. max 2 questions per NO per candidate) so candidates aren't buried under 150 questions overnight."
  },
  {
    title: "Proposal Review: Clarifying Travel Fund Eligibility for Multi-Leg Train Journeys",
    tags: ["travel-fund", "open-for-amendments"],
    lead: "In line with ESN's sustainability priorities, several NOs want to ensure that **multi-leg green train itineraries** (including night-train couchette supplements) are explicitly eligible under the Travel Fund Rules without penalising delegates for choosing rail over budget flights.",
    prompt: "Has any NO faced reimbursement friction on night-train seat/couchette reservations?",
    r1: "ESN Austria & ESN Slovakia both hit this last year — a €39 night-train couchette was cheaper than a hotel + flight, yet needed manual exception approval!",
    r2: "ESN Luxembourg strongly supports clarifying this explicitly in the updated Travel Fund Rules so green travel is the *easiest* option to reimburse, not the hardest.",
    r3: "ESN Moldova notes that for distant NOs where rail takes 30+ hours, we should keep reasonable flight eligibility intact while rewarding green travel wherever practical."
  },
  {
    title: "Statutory Compliance Check: Simplifying Annual NO Activity & Financial Filings",
    tags: ["no-compliance", "draft"],
    lead: "Every year NOs fill in overlapping data across the Annual Report, Compliance Check, and National Board handover forms. Could we propose a **'Tell Us Once' unified NO compliance portal**?",
    prompt: "Which duplicate reporting field wastes the most time in your NO?",
    r1: "Section counts and board contact details! ESN Latvia enters the exact same 4 numbers into three separate forms every autumn.",
    r2: "ESN Albania seconds this — a single pre-filled annual form where you only update what changed would save smaller NOs days of admin work.",
    r3: "ESN Bosnia and Herzegovina: agreed! Let's co-author a short Concept Note for the next GA."
  },
  {
    title: "Motion Idea: Creating an Official 'Plain-Language Executive Summary' Requirement for Long Proposals",
    tags: ["guidelines", "draft"],
    lead: "Some GA proposals arrive as 25-page dense legal documents. Requiring a mandatory **1-page Plain-Language Summary** (What changes? Why now? Financial impact? Affected NOs?) at the top of every proposal would make preparation vastly more accessible.",
    prompt: "Would your NO co-sponsor this Internal Rules amendment?",
    r1: "ESN Armenia will happily co-sponsor! New National Representatives especially benefit from seeing the practical impact before diving into legal redlines.",
    r2: "ESN Azerbaijan +1 — adding a mandatory 'Impact on Small vs Large NOs' bullet makes debates way more constructive too.",
    r3: "ESN Liechtenstein loves this — crisp summaries mean less confusion on the plenary floor and faster, better-informed votes!"
  },
  {
    title: "Pre-GA Agenda Prioritisation: Avoiding 23:00 Plenary Fatigue on Day 3",
    tags: ["between-ga", "recommendations"],
    lead: "We have all survived a GA Saturday that ran past 22:30 when everyone was too tired to give important statutory items the attention they deserve. Moving routine Q&As and non-controversial clarifications to this forum **before** the GA could easily save 3–4 hours of plenary time!",
    prompt: "Which recurring GA agenda item would benefit most from pre-GA async Q&A?",
    r1: "Report Q&As! Reading reports and asking factual questions here 2 weeks early means plenary time goes purely to strategic debate and voting.",
    r2: "ESN North Macedonia agrees — also moving technical wording tweaks (typos, cross-references) to async friendly amendments saves hours of line-by-line plenary edits!",
    r3: "ESN Romania +1: fresher delegates on Saturday afternoon = dramatically better decisions for the entire network."
  }
])

# ===========================================================================
# 9. CONSULTATIONS & POLICY DISCUSSION — 7 topics (1 poll, 1 Wiki)
# ===========================================================================
add_specs(specs, "consultations", "consultation", [
  {
    title: "Policy Wiki: National Mobility Grant Top-Ups & Student Cost-of-Living Benchmark (2026)",
    wiki: true, tags: ["policy", "recommendations"],
    lead: "To strengthen ESN's European-level advocacy on adequate Erasmus+ grants, let's collect a **country-by-country benchmark** of national co-funding top-ups and average student room rents in this collaborative Wiki.",
    table: "| Country | Average Student Room Rent (Capital) | National Co-Funding Top-Up? | Key Advocacy Ask |\n| :--- | :---: | :---: | :--- |\n| **Ireland** | €950–€1,200 | Limited | Index grant to real urban rent |\n| **Netherlands** | €750–€1,000 | OV-studentenkaart compensation | Emergency housing guarantee |\n| **Bulgaria** | €280–€420 | None | Faster first-instalment payout |",
    prompt: "Edit the Wiki directly with your NO's current figures!",
    r1: "Added **ESN Luxembourg** and **ESN Malta** figures — in both countries student rent jumped ~18% in 24 months while Erasmus+ base grants barely moved.",
    r2: "Added **ESN Cyprus** — seasonal tourist rentals mean spring-semester students face 40% higher housing costs than autumn students!",
    r3: "Having all 42 NOs' figures in one live Wiki table gives our policy team instant evidence for every European Commission meeting."
  },
  {
    title: "Consultation: Shaping ESN's 2027–2028 Annual Action Plan Priorities",
    tags: ["strategy", "plan"],
    lead: "As we prepare inputs for the next annual Action Plan cycle under the 2025–2028 Three-Year Strategy, which **strategic priority** needs the strongest operational push from ESN International next year?",
    poll: { name: "ga_action_plan_2728", type: "multiple", options: ["Student housing & cost-of-living advocacy", "Volunteer retention, mental health & leadership training", "Digital infrastructure & ESN Accounts modernisation", "Strengthening smaller & non-EU National Organisations"] },
    prompt: "Share 1 concrete deliverable your NO would love to see in the 2027–2028 Action Plan!",
    r1: "From ESN Ukraine: concrete support for **resilience & digital inclusion** for non-EU and conflict-affected NOs, plus keeping online participation rights rock-solid.",
    r2: "ESN Georgia +1 on strengthening non-EU NOs — practical toolkits on Erasmus+ International Credit Mobility (ICM) would help our sections hugely!",
    r3: "ESN UK votes for Digital Infrastructure + Volunteer Retention — tools like this forum directly tackle both!"
  },
  {
    title: "Inclusive Communication Across 40+ Languages: Localising ESN Campaigns Effectively",
    tags: ["guidelines", "between-ga"],
    lead: "ESN International's English campaigns are super polished, yet local sections often need to translate them into national languages for universities and local media. What would make localisation 5x easier?",
    prompt: "Editable text layers, plain-English source copy, or glossary terms?",
    r1: "**Separating copy from locked graphics** (giving us editable Canva links + a plain Google Doc of the copy) saves our national comms team hours every campaign!",
    r2: "ESN Azerbaijan & ESN Armenia also note: always test whether the VIM fonts (`Oswald` / `Lato`) support **Cyrillic, Greek, Armenian, and extended Latin glyphs** cleanly!",
    r3: "Such an important technical + inclusion point — flagging font glyph coverage straight to ComCom!"
  },
  {
    title: "Environmental Sustainability Policy: Realistic Travel Guidelines for ESN International Events",
    tags: ["policy", "between-ga"],
    lead: "How do we encourage train travel for GA and Regional Platform delegates under 800 km without creating impossible 20-hour journeys for island or peripheral NOs (Iceland, Cyprus, Malta, Azerbaijan, Portugal)?",
    prompt: "What fair, nuanced sustainability threshold makes sense across our whole geography?",
    r1: "ESN Iceland & ESN Malta appreciate being explicitly considered! A **'train-first when direct/single-transfer rail is under 8 hours'** rule is super fair and avoids guilt-tripping island NOs.",
    r2: "ESN Serbia agrees — pairing green travel encouragement with **central, well-connected host cities** for statutory events cuts emissions more than anything else!",
    r3: "ESN Slovakia: also rewarding carpooling and group coach charters for neighbouring NOs is a great practical addition."
  },
  {
    title: "Digitalisation Consultation: What Single ESN Digital Tool Needs an Upgrade Most?",
    tags: ["consultation", "recommendations"],
    lead: "Before the next IT roadmap cycle, let's gather a clear, calm signal from National Boards on which digital touchpoint causes the most friction for your volunteers today.",
    prompt: "Name your #1 friction point and what 'fixed' would look like!",
    r1: "ESN Latvia: **role handover in ESN Accounts** — a single 'Transfer Board Mandate' wizard that updates mailing lists, Drive access, and forum roles together would be pure magic!",
    r2: "ESN Bosnia and Herzegovina: mobile-friendly ESNcard activation for students who don't own a laptop.",
    r3: "ESN Liechtenstein: a unified, searchable **Governance & Policy Library** (just like our Governance Reference category here!) instead of hunting across 4 websites."
  },
  {
    title: "Recognition of Volunteering Policy: Advocating With Ministries of Education Together",
    tags: ["policy", "recommendations"],
    lead: "Some countries already grant university ECTS credits or civic-service recognition for ESN volunteering, while others treat it purely as an extracurricular hobby. Should NOs share a common European policy template?",
    prompt: "Has your NO approached your Ministry of Education or National Youth Council on volunteer recognition?",
    r1: "Yes! ESN Croatia worked with our National Youth Council to get ESN leadership hours recognised in the national youth-pass framework — happy to share our policy brief!",
    r2: "ESN Moldova would love to adapt that template for our upcoming meeting with the Ministry of Education!",
    r3: "ESN Belgium: co-signing a joint European factsheet showing the 10 countries that *already* award ECTS credits is the strongest possible lever with hesitant ministries."
  },
  {
    title: "Feedback on Using This Discourse Forum for Between-GA Consultations",
    tags: ["consultation", "between-ga"],
    lead: "We have been testing this forum across 40+ NOs and all 6 ESN Communities. Before the International Board decides on a formal pilot, what is the **single biggest win** and the **single biggest concern** from your NO's perspective?",
    prompt: "Honest pros and cons welcome!",
    r1: "**Biggest win (ESN Albania):** Being able to see what 15 other NOs think in one clean thread instead of 40 fragmented 'Reply All' emails. **Concern:** Making sure new NRs get onboarded smoothly every July.",
    r2: "**Biggest win (ESN Luxembourg):** Searchable institutional memory! When I took over as NR, I couldn't see last year's email debates; here everything is organised by tag and category.",
    r3: "**Biggest win (ESN UK):** Strictly isolated Community spaces mean local volunteers can collaborate on IT/Comms/EduCom without cluttering GA statutory threads!"
  }
])

# ===========================================================================
# 10. GA LOGISTICS, TRAVEL FUND & Q&A — 6 topics (1 poll)
# ===========================================================================
add_specs(specs, "ga-logistics-qa", "travel-fund", [
  {
    title: "GA Autumn 2027 OC Bid Q&A: Venue Accessibility, Plenary Capacity & Budget Ranges",
    tags: ["oc-call", "ga-spring-2027"],
    lead: "For NOs considering submitting a bid for **OC GA Autumn 2027**, let's collect all practical logistics questions in one thread so every potential bidder sees the exact same answers from the GA Chairing Team and past OCs!",
    prompt: "Drop your venue, accommodation, or budget questions below!",
    r1: "Question from ESN Serbia: what is the minimum reliable **upload/download bandwidth** required in the main plenary hall for hybrid streaming + simultaneous voting?",
    r2: "From GA Administrator (`@ga_administrator`): plan for a **dedicated wired Ethernet line** (minimum 100 Mbps symmetric) for the Chairing Team desk + robust Wi-Fi rated for 250 concurrent devices!",
    r3: "ESN Bulgaria asks: are university-sponsored plenary halls acceptable if they are 15 minutes by tram from the delegate hotel? (Answer: Yes, as long as accessible step-free transit is factored into the schedule!)"
  },
  {
    title: "First-Time GA Delegate Survival Guide: What Do You Wish You Knew Before Your First GA?",
    tags: ["between-ga", "guidelines"],
    lead: "Every GA welcomes 30–40 brand-new National Representatives and delegates attending their very first international statutory meeting. Let's crowdsource the **ultimate friendly survival tips**!",
    prompt: "Drop your #1 tip for first-time GA delegates!",
    r1: "**Read the proposals 1 week early and bring a refillable water bottle + comfy shoes!** Also never be shy to ask a 'Point of Information' — half the room usually has the exact same question!",
    r2: "From ESN Armenia: talk to delegates from 3 NOs you have *never* met before during coffee breaks — those hallway conversations solve half of the toughest plenary debates.",
    r3: "From GA Secretary (`@ga_secretary`): bookmark the **Rules of Procedure cheat sheet** in *Governance Reference & Guides* before Day 1 — knowing Point of Order vs Direct Response makes plenary super fun!"
  },
  {
    title: "Travel Fund Application Walkthrough: Common Receipt Mistakes That Delay Payouts",
    tags: ["travel-fund", "guidelines"],
    lead: "To help everyone get their GA Travel Fund reimbursements paid smoothly on the first try, here are the top 4 slip-ups that usually cause back-and-forth emails:",
    checklist: ["Uploading a booking confirmation screenshot instead of the official invoice/boarding pass", "Missing bank IBAN / BIC or mismatched account holder name", "Forgetting to attach proof of cheapest reasonable fare if booking late", "Submitting receipts in local currency without the bank's EUR conversion line"],
    prompt: "Any edge-case questions about split tickets or local airport transfers?",
    r1: "Super clear! Question from ESN Georgia: if we book a return flight on two separate airlines because it's €110 cheaper, do we just upload both invoices in one PDF?",
    r2: "From GA Administrator (`@ga_administrator`): yes! Merging both invoices + boarding passes into a single labelled PDF makes processing super fast.",
    r3: "ESN Iceland appreciates the reminder about the bank's EUR conversion screenshot — saved us a week of back-and-forth last GA!"
  },
  {
    title: "Dietary, Accessibility & Prayer/Quiet Room Requests for Upcoming GA Meetings",
    tags: ["between-ga", "recommendations"],
    lead: "We want every delegate to feel genuinely comfortable and well-fed across 4 intense GA days. Vote on which **venue comfort detail** makes the biggest difference to your delegation's focus!",
    poll: { name: "ga_venue_comfort", options: ["Dedicated quiet/decompression room near plenary", "Clear allergen & vegan/halal labelling at every meal", "Power strips at every NO table", "Scheduled 15-min stretch & fresh-air breaks every 90 min"] },
    prompt: "Any additional accessibility tips for future GA Organising Committees?",
    r1: "Power strips at every NO table + clear allergen labels are absolute lifesavers — nothing kills focus faster than a dead laptop during amendments or guessing whether a dish contains nuts!",
    r2: "ESN Bosnia and Herzegovina seconds the **quiet/prayer & decompression room** — having a calm 10-minute reset space between intense plenaries helps everyone stay constructive.",
    r3: "Logged straight into the GA OC Logistics Checklist by `@ga_secretary`!"
  },
  {
    title: "Visa Invitation Letters for Non-Schengen Delegates: Starting the Timeline Early",
    tags: ["between-ga", "action-required"],
    lead: "For NOs travelling from non-Schengen countries (Armenia, Azerbaijan, Bosnia & Herzegovina, Georgia, Moldova, Türkiye, Ukraine, UK), embassy appointment wait times can hit 6–8 weeks. Let's make sure visa letters go out the **same week registration opens**!",
    prompt: "Which embassies currently have the longest appointment queues for your delegations?",
    r1: "ESN Azerbaijan: Schengen appointments in Baku routinely book out 5–6 weeks ahead — getting the signed OC invitation letter 8 weeks before the GA is essential!",
    r2: "ESN Armenia +1! Including the **hotel reservation confirmation + OC local phone number** inside the exact same PDF prevents embassy follow-up delays.",
    r3: "From `@ga_administrator`: we are adding a mandatory **'Visa Letter Priority Track (T-8 weeks)'** milestone to every future GA OC contract!"
  },
  {
    title: "Coordinating Airport Shuttles & Shared Train Arrivals for GA Delegates",
    tags: ["between-ga"],
    lead: "Instead of 40 separate taxis from the airport or central station, let's use a single arrival thread so NOs landing within 30 minutes of each other can share transit into town!",
    prompt: "Has shared-arrival coordination worked well at past Regional Platforms?",
    r1: "Yes! At our last Regional Platform, 18 delegates shared one pre-booked minibus for €6 each — instant icebreaker before even reaching the hotel!",
    r2: "ESN Cyprus & ESN Malta delegates often land on the exact same late-evening flights — having a pinned arrival thread here makes meeting up effortless.",
    r3: "Plus it cuts carbon footprint and saves Travel Fund budget — win-win!"
  }
])

# ===========================================================================
# 11. NATIONAL BOARDS EXCHANGE — 8 topics (1 poll)
# ===========================================================================
add_specs(specs, "national-boards-exchange", "between-ga", [
  {
    title: "National Board Retreats: Balancing Strategy Work With Genuine Team Bonding",
    tags: ["recommendations"],
    lead: "We are planning our mid-term National Board retreat in ESN Slovakia and want to avoid turning it into a 48-hour spreadsheet marathon. What is your ideal **work-to-bonding ratio**?",
    poll: { name: "no_retreat_ratio", options: ["70% strategy / 30% bonding", "50% strategy / 50% bonding", "Mornings focused work, afternoons outdoors & cooking", "Separate strategy weekend & pure social weekend"] },
    prompt: "Share your favourite National Board retreat ritual!",
    r1: "ESN Ireland swears by **focused mornings (09:30–13:30) + afternoon hike/cooking together** — our best strategic breakthroughs actually happen while chopping vegetables for dinner!",
    r2: "ESN Czechia: always invite an **external facilitator or alum** for the 2-hour mid-term feedback session so the National President can participate as an equal team member.",
    r3: "ESN Estonia +1 on cooking together — and banning laptops after 18:00!"
  },
  {
    title: "Handling Inactive or Hibernating Local Sections: Revival Playbook vs Graceful Closure",
    tags: ["no-compliance", "recommendations"],
    lead: "Every NO occasionally has a local section whose entire board graduates without finding successors. How do you decide when to invest in a **revival mission** vs pausing the section cleanly?",
    prompt: "Share a comeback story (or a respectful pause lesson) from your NO!",
    r1: "In ESN Hungary we sent two National Board members + a neighbouring section's President for a **'Restart Pop-Up Welcome Week'** with the university IRO — recruited 11 new students in 3 days!",
    r2: "ESN Portugal: key factor is **university IRO commitment**. If the IRO actively wants ESN back and promotes the recruitment night, revival almost always succeeds.",
    r3: "ESN Finland adds: when a section genuinely needs to hibernate, archiving their bank account, domain, and MoU cleanly makes restarting 2 years later 10x easier."
  },
  {
    title: "National Partnerships That Actually Benefit Small Rural Sections (Not Just Capitals)",
    tags: ["recommendations"],
    lead: "National sponsors love capital cities with 5,000 Erasmus students, leaving smaller regional sections feeling left out. Which national partner categories work equally well in *every* city?",
    prompt: "Share your best nationwide partner wins!",
    r1: "**Intercity rail/bus operators, national mobile SIM providers, and online banking/insurance apps** — students in a 20,000-person university town use them even *more* than capital-city students!",
    r2: "In ESN Serbia, our national bookstore & cinema chain partnership gave every single section the exact same discount code regardless of city size.",
    r3: "ESN Bulgaria also negotiates a small **national partner revenue share** redistributed to smaller sections as event micro-grants!"
  },
  {
    title: "National Platform Gamification & Plenary Engagement: Keeping 80 Local Delegates Awake",
    tags: ["community-meeting"],
    lead: "Our National Platform plenaries can get dry during long financial and statutory blocks. What creative formats have kept your local delegates actively debating instead of scrolling on their phones?",
    prompt: "Share your best National Platform engagement hack!",
    r1: "ESN Malta introduced **'World Café' 20-minute rotating topic tables** before formal voting — even shy first-time local delegates spoke up and brought killer amendments!",
    r2: "ESN Latvia runs a quick **3-question Kahoot warm-up on the Statutes** right after lunch — wakes the whole room up with laughs in 5 minutes!",
    r3: "ESN UK uses live anonymous Q&A boards so delegates who feel intimidated by the floor mic can still submit sharp questions."
  },
  {
    title: "Engaging National Erasmus+ Agencies: Turning One-Off Meetings Into Real Partnerships",
    tags: ["policy", "recommendations"],
    lead: "How does your NO maintain a year-round relationship with your **National Agency (NA)** beyond just sending an annual invitation to your National Platform?",
    prompt: "What joint project made your National Agency take ESN seriously as a key partner?",
    r1: "ESN Luxembourg invited our NA to co-host a **pre-departure workshop for outgoing students** — ever since, they call us first whenever a new Erasmus+ consultation opens!",
    r2: "ESN Cyprus shares a crisp **2-page annual ESN Impact Snapshot** (number of incoming students supported, Causes events, ESNsurvey highlights) every January — NAs love concrete local numbers.",
    r3: "ESN Romania also nominates active ESNers for NA youth advisory panels so student voices are in the room from Day 1."
  },
  {
    title: "National Board Legal Registration & Notarial Handover Hacks Across Europe",
    tags: ["no-compliance", "guidelines"],
    lead: "Updating statutory board signatories with the national NGO registry every single year is every National Secretary's favourite bureaucratic boss fight. How do you make annual legal handovers less painful?",
    prompt: "Any smart tips (e.g. 2-year overlapping terms or digital e-signatures)?",
    r1: "In ESN Estonia, **digital e-ID signing** lets us update the national NGO registry online in 15 minutes from our laptops — wish every country had this!",
    r2: "In ESN Bosnia and Herzegovina & ESN Moldova, we prepare a **pre-filled notary packet** the night *before* the National Assembly so outgoing and incoming presidents sign everything on Monday morning before anyone travels home!",
    r3: "ESN Albania seconds Monday-morning signing — chasing signatures across 4 cities in August is a nightmare we never want to repeat!"
  },
  {
    title: "Running Bilingual or Multi-Regional National Platforms Smoothly",
    tags: ["community-meeting"],
    lead: "For NOs with multiple official languages (Belgium, Switzerland, Luxembourg, Finland) or lots of international board members in local sections, how do you decide between national language vs English at National Platforms?",
    prompt: "What language policy feels most inclusive for your sections?",
    r1: "ESN Finland runs **slides in English + plenary in English** whenever even 1 non-Finnish-speaking local board member attends — immediately doubled international volunteer participation on local boards!",
    r2: "ESN Switzerland provides bilingual EN/DE/FR summary cards for all statutory motions while keeping informal workshops in English.",
    r3: "ESN Luxembourg runs 100% in English with friendly terminology glossaries — super welcoming for exchange alumni who stay on as local volunteers!"
  },
  {
    title: "Cross-NO Emergency Peer Support: Building a Friendly Hotline for New National Presidents",
    tags: ["between-ga", "recommendations"],
    lead: "Becoming National President for the first time can feel surprisingly lonely when a tricky HR, legal, or university crisis lands on your desk. Would other NOs love a peer-mentoring pair-up between experienced and first-time National Presidents?",
    prompt: "Who would be up for joining a lightweight peer-buddy circle right here?",
    r1: "100% yes from ESN North Macedonia! Having one peer President from another NO to sanity-check a tough decision over a 15-minute call is worth its weight in gold.",
    r2: "Count ESN Georgia and ESN Armenia in — especially helpful for non-EU NOs navigating similar university & grant landscapes!",
    r3: "ESN Moldova +1! Let's keep a dedicated thread right here in *National Boards Exchange* so nobody ever feels like they have to figure it all out alone."
  }
])

puts "=== Wave 4 Part 2: Seeding #{specs.size} Topics across Communities & GA ==="
RateLimiter.disable
begin
  specs.each { |s| create_thread(**s) }

  # Verify strict per-community Guardian isolation on one of our brand-new local users!
  it_user = u("local_it_reykjavik")
  g = Guardian.new(it_user)
  can_see_it = g.can_see?(cat("community-it"))
  can_see_bfc = g.can_see?(cat("community-bfc"))
  can_see_ga = g.can_see?(cat("ga-proposals"))
  puts "\n=== Isolation Spot-Check (@local_it_reykjavik) ==="
  puts "  Can see community-it?  #{can_see_it} (expected: true)"
  puts "  Can see community-bfc? #{can_see_bfc} (expected: false)"
  puts "  Can see ga-proposals?  #{can_see_ga} (expected: false)"

  puts "\n=== FINAL LIVE METRICS ==="
  puts "Active users:   #{User.where('id > 0').count}"
  puts "Regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
  puts "Regular posts:  #{Post.joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }, deleted_at: nil, post_type: Post.types[:regular]).count}"
  puts "Polls:          #{Poll.count}"
  puts "Wikis:          #{Post.where(wiki: true, deleted_at: nil).count}"
ensure
  RateLimiter.enable
end
