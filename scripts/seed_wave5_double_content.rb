# frozen_string_literal: true
# Wave 5: Double all forum content across all 12 active categories:
#   - +260 distinct topics (251 -> 511)
#   - +1,040 realistic posts (991 -> 2,031)
#   - +62 polls (59 -> 121)
#   - +16 collaborative Wikis (15 -> 31)
# Strictly respects real Discourse category permissions (skip_validations: false).

def u(username)
  @users ||= {}
  @users[username] ||= User.find_by!(username: username)
end

def cat(slug)
  @cats ||= {}
  @cats[slug] ||= Category.find_by!(slug: slug)
end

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
    nb_demo_belgium nb_demo_germany nb_demo_spain nb_demo_poland nb_demo_netherlands nb_demo_italy
    nb_demo_sweden nb_demo_greece nb_demo_france nb_demo_portugal nb_demo_czechia nb_demo_finland
    nb_demo_austria nb_demo_ireland nb_demo_hungary nb_demo_estonia nb_demo_denmark nb_demo_norway
    nb_demo_switzerland nb_demo_croatia nb_demo_romania nb_demo_lithuania nb_demo_slovenia nb_demo_turkiye
    nb_demo_bulgaria nb_demo_cyprus nb_demo_georgia nb_demo_iceland nb_demo_latvia nb_demo_liecht
    nb_demo_luxembourg nb_demo_malta nb_demo_mkd nb_demo_serbia nb_demo_slovakia nb_demo_ukraine
    nb_demo_uk nb_demo_azerbaijan nb_demo_armenia nb_demo_bosnia nb_demo_albania nb_demo_moldova
  ],
  "ga-logistics-qa" => %w[
    ga_administrator ga_secretary nb_demo_belgium nb_demo_iceland nb_demo_cyprus nb_demo_malta
    nb_demo_armenia nb_demo_azerbaijan nb_demo_georgia nb_demo_ukraine nb_demo_moldova nb_demo_serbia
    nb_demo_croatia nb_demo_slovenia nb_demo_bulgaria nb_demo_romania nb_demo_turkiye nb_demo_norway
    nb_demo_finland nb_demo_spain nb_demo_portugal nb_demo_uk nb_demo_ireland nb_demo_austria
  ],
  "national-boards-exchange" => %w[
    nb_demo_belgium nb_demo_germany nb_demo_spain nb_demo_poland nb_demo_netherlands nb_demo_italy
    nb_demo_sweden nb_demo_greece nb_demo_france nb_demo_portugal nb_demo_czechia nb_demo_finland
    nb_demo_austria nb_demo_ireland nb_demo_hungary nb_demo_estonia nb_demo_denmark nb_demo_norway
    nb_demo_switzerland nb_demo_croatia nb_demo_romania nb_demo_lithuania nb_demo_slovenia nb_demo_turkiye
    nb_demo_bulgaria nb_demo_cyprus nb_demo_georgia nb_demo_iceland nb_demo_latvia nb_demo_liecht
    nb_demo_luxembourg nb_demo_malta nb_demo_mkd nb_demo_serbia nb_demo_slovakia nb_demo_ukraine
    nb_demo_uk nb_demo_azerbaijan nb_demo_armenia nb_demo_bosnia nb_demo_albania nb_demo_moldova
  ],
  "general" => %w[
    admin ga_administrator ga_secretary ib_president ib_treasurer ib_comms ib_vp_dev
    sir_pixelot baroness_gavelina ac_main_auditor ac_procedural ab_main_arbitrator
    cm_bfc cm_comms cm_hrn cm_ta cm_it ss_edu_cm ss_comcom_chair ss_fico_chair ss_rst_coord ss_ice_chair
    local_comm_madrid local_edu_ghent local_bfc_prague local_hrn_zagreb local_ta_cork local_comms_milan
    local_it_reykjavik nb_demo_iceland nb_demo_portugal nb_demo_sweden nb_demo_croatia nb_demo_georgia
  ]
}

# Topic catalogue: 260 genuinely distinct ESN topics across all 12 categories
CATALOGUE = {
  "community-education" => {
    tag: "educom", polls: 7, wikis: 2,
    topics: [
      ["EduCom Wiki: Accessible Campus Maps & Disability Support Contacts Across Europe", "collecting verified accessibility office links and step-free campus maps for incoming students with disabilities"],
      ["EduCom Wiki: Erasmus+ Grant Delay Early-Warning Log (2026/2027)", "tracking universities where first Erasmus+ grant instalments arrive more than 45 days after arrival"],
      ["Supporting Students With Chronic Illnesses During Mobility: Practical IRO Checklists", "ensuring incoming students can register with local clinics and transfer prescriptions smoothly"],
      ["Joint Master's (Erasmus Mundus) Students: Why They Often Miss Local ESN Welcome Weeks", "bridging the onboarding gap for degree-seeking Erasmus Mundus cohorts rotating every semester"],
      ["Course Catalogue Transparency: Advocating for English Syllabi Published 6 Months Ahead", "pushing faculties to publish real English-taught course lists before Learning Agreements close"],
      ["Pre-Arrival Webinars: Best Timing, Slide Count & Live Q&A Moderation Tips", "running 45-minute online pre-arrival calls in June/July so incoming students arrive calm and informed"],
      ["Partnering With University Libraries for Quiet Study Spaces & Free Printing Perks", "negotiating exam-week study rooms and library orientation tours in English"],
      ["Vocational & Applied Sciences Mobility: Expanding ESN Presence Beyond Traditional Universities", "reaching polytechnic, art academy, and applied-science exchange students"],
      ["Housing Deposit Disputes: Free Student Legal Clinics That Actually Help Erasmus Students", "connecting students with university tenant unions before they lose €600+ deposits unfairly"],
      ["Language Course Waivers & Tandem Credits: Convincing Faculties to Award 2 ECTS", "building a one-page academic proposal for Language Centres to credit structured Tandem participation"],
      ["Reverse Culture Shock Workshops for Returning Outgoing Students", "helping students returning from Erasmus process re-entry and channel energy into ESN volunteering"],
      ["Digital Student IDs & European Student Card (ESC): What Works on Campus Today?", "comparing real campus adoption of the European Student Card alongside ESNcard"],
      ["Academic Mentoring Pairs: Matching Exchange Students With Senior Students in the Same Major", "complementing social buddies with subject-specific peer mentors for tough lab or seminar courses"],
      ["Supporting Student Parents & Carers Going on Short-Term or Full-Semester Mobility", "gathering practical childcare and family-housing resources for non-traditional mobility students"],
      ["University International Days: Designing an ESN Booth That Actually Starts Conversations", "moving beyond stacked flyers to interactive destination maps and live student Q&As"],
      ["Grade Conversion Transparency: Explaining Local Grading Curves to Incoming Students", "demystifying 1–5 vs 0–20 vs 0–30 grading scales so students don't panic after their first midterm"],
      ["Combating Housing Scams on Facebook & WhatsApp Groups: Rapid Alert Playbook", "spotting fake landlord wire requests and sharing verified warning checklists before arrival"],
      ["Co-Hosting Career & CV Workshops for International Students With University Career Centres", "highlighting intercultural mobility skills to local employers and internship coordinators"],
      ["Mid-Semester Academic Check-In: Catching Struggling Students Before Drop-Out Deadlines", "running a low-pressure October/March check-in coffee with IRO advisors"],
      ["Inclusivity in Buddy Matching: Opt-In LGBTQ+ Friendly & Accessibility-Aware Preferences", "adding optional, privacy-safe preference checkboxes to local Buddy registration forms"],
      ["Erasmus+ Inclusion Top-Up Awareness: Explaining Eligibility Without Stigma", "communicating the €250/month inclusion top-up clearly and respectfully during outgoing fairs"],
      ["Public Transport Student Discounts: Helping Incoming Students Navigate Local Transit Passes", "creating 1-page visual guides for semester tram, metro, and rail cards"],
      ["Temporary Emergency Accommodation: What to Do When a Student Lands With Nowhere to Sleep", "maintaining an emergency hostel partner list and university short-stay protocol"],
      ["Collaborating With Student Unions on National Higher Education Policy Consultations", "aligning ESN local & national advocacy with national student unions on housing and grants"],
      ["Hosting 'Coffee With Your IRO' Informal Drop-In Sessions on Campus", "breaking down bureaucracy by inviting international coordinators to an informal student café"],
      ["Promoting Green Mobility Through Peer-Led Train Route Guides", "building student-tested city-to-city train itineraries with realistic transfer times"],
      ["Evaluating Local Welcome Weeks: 5 Simple Questions That Reveal Real Gaps", "measuring housing stress, academic clarity, and social belonging 3 weeks after Welcome Week"],
      ["Supporting Incoming Students From Non-Latin Script Countries With Local Bureaucracy", "providing phonetic local-address cards and bilingual appointment prep sheets"],
      ["Cross-Faculty Communication: Reaching Engineering, Medicine & Law Exchange Students", "tailoring outreach to heavy-workload faculties that rarely attend general orientation"],
      ["EduCom End-of-Semester Reflection: Top 3 Local Advocacy Wins to Share With ESN International", "celebrating concrete university policy wins achieved by local sections this semester"]
    ]
  },
  "community-bfc" => {
    tag: "bfc", polls: 7, wikis: 2,
    topics: [
      ["BFC Wiki: Sample Local Partnership Contracts & Termination Clauses (Non-Legal Reference)", "collecting clean, volunteer-friendly partnership agreement structures across European sections"],
      ["BFC Wiki: Free & Discounted NGO Software Stack (Accounting, CRM, Ticketing, Cloud)", "maintaining a verified list of TechSoup, Google for Nonprofits, Canva, and accounting discounts"],
      ["Setting Up a Section Reserve Fund: How Many Months of Operating Costs Is Healthy?", "defining prudent financial reserves so a cancelled trip never bankrupts a local section"],
      ["Cold-Emailing Local Businesses: Subject Lines & Follow-Up Cadence That Get Replies", "testing short 4-sentence outreach emails vs in-person drop-ins for cafés and gyms"],
      ["Managing Shared Merchandise Inventory (Hoodies, Flags, Totes) Without Mystery Shrinkage", "tracking sizes, unit costs, and volunteer discounts in a simple inventory sheet"],
      ["Dual-Signature Approval Rules: Preventing Accidental Overspending on Big Events", "setting sensible €100 / €500 dual-approval thresholds between Event Lead and Treasurer"],
      ["Turning One-Off Event Sponsors Into Full-Year ESNcard Partners", "converting a Welcome Week coffee sponsor into a 12-month student discount partner"],
      ["Transparent Ticket Pricing Breakdowns: Should Sections Show Students Where Their €45 Goes?", "building student trust by sharing high-level cost breakdowns for weekend trips"],
      ["Handling Partner Non-Payment Politely: Friendly Invoice Reminder Templates", "following up on overdue 30-day sponsorship invoices without burning local relationships"],
      ["Fundraising Through Charity Pub Quizzes & Bake Sales: Accounting for Pass-Through Donations", "keeping charitable donations strictly ring-fenced from section operating revenue"],
      ["University Student-Activity Subsidies: How to Align Budgets With University Fiscal Years", "timing local grant applications around October/January university budget cycles"],
      ["Preventing Cash-Box Errors at Busy Welcome Desks: Two-Person Shift Reconciliation", "running quick 5-minute opening and closing float counts during peak card sales"],
      ["Evaluating Partner ROI: Simple Redemption Metrics Sponsors Actually Care About", "tracking QR code clicks, promo-code uses, and Instagram story taps for partner renewals"],
      ["Sponsoring National Platforms & Regional Events Without Over-Commercialising Plenaries", "keeping sponsor booths helpful and student-relevant while respecting ESN VIM rules"],
      ["Dealing With Sudden Bus or Venue Cancellation Fees: Force Majeure Clauses to Insist On", "negotiating fair 7-day / 14-day cancellation tiers before signing charter contracts"],
      ["Micro-Budgeting for New Sections Starting With €0 in the Bank", "launching your first semester using free university rooms, ESNcard margins, and zero-cost socials"],
      ["Splitting Joint Event Costs Cleanly Between Two Neighbouring ESN Sections", "drafting a 5-line MOU before co-hosting a regional trip or inter-city party"],
      ["Digital Receipt Scanning Apps for Treasurers: Ending the Shoebox of Faded Thermal Paper", "capturing thermal supermarket receipts immediately before the ink fades completely"],
      ["Ethical Screening of Crypto, Betting & Fast-Fashion Sponsors: Where Do Sections Draw the Line?", "applying ESN's values and Code of Conduct consistently when rejecting lucrative offers"],
      ["Running a Local Career & Internship Fair as a Sustainable Section Revenue Stream", "connecting multilingual exchange students with local international employers"],
      ["Managing Foreign-Currency Cash Left Over From Cross-Border Trips", "avoiding €150 of loose coins sitting in a desk drawer across three board terms"],
      ["Budget Forecasting for Uncertain Incoming Student Numbers (Autumn vs Spring Dip)", "building conservative Spring-semester budgets when exchange numbers drop by 25%"],
      ["Explaining Non-Profit Surpluses to New Volunteers ('Non-Profit Doesn't Mean Zero Reserves')", "educating boards on reinvesting modest surpluses into accessibility and free Causes events"],
      ["Tracking ESNcard Bulk Orders & Shipping Lead Times Ahead of September Rush", "ordering card stock 8 weeks early so Welcome Desk never runs dry on Day 2"],
      ["Negotiating Free or Discounted Printing With Local Copy Shops for Welcome Guides", "trading a small back-cover logo placement for 500 recycled-paper city maps"],
      ["Setting Fair Volunteer Discount Policies for Trips & Paid Events", "balancing appreciation for hard-working organisers with financial sustainability"],
      ["Auditing Recurring SaaS & Hosting Bills Before Summer Board Handover", "cancelling unused Zoom, Canva, or domain add-ons before they auto-renew in July"],
      ["Co-Financing Accessibility Measures (Sign-Language Interpreters, Step-Free Buses) in Event Budgets", "building a dedicated 3% accessibility line into every annual section budget"],
      ["Creating a 1-Page Monthly Financial Snapshot for Non-Finance Board Members", "giving Presidents and Event Leads a clear red/amber/green cash dashboard every month"],
      ["BFC End-of-Term Wins: Best New Local Partnership or Grant Your Section Landed This Year", "sharing inspiring financial resilience stories from across the BFC community"]
    ]
  },
  "community-hrn" => {
    tag: "hrn", polls: 7, wikis: 2,
    topics: [
      ["HRN Wiki: Section Onboarding Checklists & First-30-Days Volunteer Journeys", "co-editing a modular onboarding template for both 10-person and 100-person sections"],
      ["HRN Wiki: Anonymous Volunteer Satisfaction Survey Question Bank", "sharing 12 proven mid-semester wellbeing and belonging survey questions"],
      ["Spotting Quiet Burnout Early: Behavioural Signals Before a Volunteer Disappears", "recognising missed replies and over-apologising as signs someone needs support, not pressure"],
      ["Structuring Committees vs Working Groups: Avoiding 'Too Many Chiefs, Too Few Hands'", "right-sizing internal team structures so volunteers spend time doing fun work, not endless meetings"],
      ["Running Fair, Welcoming Local Board Elections With Zero Cliques", "ensuring newcomers understand election rules and feel genuinely encouraged to run"],
      ["Integrating International Exchange Students as Short-Term Active Volunteers", "giving 1-semester exchange students meaningful micro-roles when they want to help"],
      ["Healthy WhatsApp & Telegram Boundaries: Quiet Hours, Threading & Channel Rules", "protecting student sleep and study time without missing urgent event logistics"],
      ["Peer-to-Peer Feedback Rituals: Practising Kind, Specific & Actionable Feedback", "using 'Keep / Tweak / Celebrate' rounds so feedback feels safe rather than personal"],
      ["Managing 'Hero Syndrome': When One Board Member Tries to Do Everything Alone", "gently redistributing workload when a perfectionist officer refuses to delegate"],
      ["Re-Engaging Volunteers Who Took a Semester Off for Exams or an Internship", "creating a warm 'Welcome Back' ramp so returning volunteers don't feel out of the loop"],
      ["Designing Meaningful Volunteer Appreciation Without Spending a Fortune", "handwritten thank-you notes, LinkedIn recommendations, and shout-out walls that truly matter"],
      ["Handling Ghosting Gracefully: A Friendly 2-Step Check-In Before Removing Inactive Access", "keeping rosters accurate and GDPR-clean while staying compassionate toward busy students"],
      ["Creating Psychological Safety in Board Meetings So Newest Members Speak First", "reversing speaking order so veteran voices don't unintentionally dominate every debate"],
      ["Mentor-Mentee Pairing Between Outgoing & Incoming Local Officers", "setting up 3 structured coffee check-ins across July, September, and November"],
      ["Dealing With Impostor Syndrome Among Newly Elected Local & National Board Members", "normalising learning curves during the first 60 days of a mandate"],
      ["Inclusive Language Inside Volunteer Teams: Welcoming Non-Native English Speakers", "slowing down meeting pace and avoiding rapid slang so international volunteers feel equal"],
      ["Running a 2-Hour Annual Section Strategy Retreat That Volunteers Actually Enjoy", "combining playful visioning with 3 realistic semester goals"],
      ["Managing Hybrid Board Teams When Half the Board Is on Exchange or Internship", "keeping remote officers connected through clear async updates and rotating call times"],
      ["Building a Section Knowledge Base (Notion vs Google Drive vs Wiki) People Actually Read", "cutting 80 dusty folders down to 5 clear, searchable handover pages"],
      ["Supporting Local Presidents: Who Checks In on the Person Checking In on Everyone Else?", "creating peer check-in buddies between Presidents or with HR Coordinators"],
      ["Recruiting Technical & Creative Volunteers (IT, Design, Finance) Beyond Social Events", "tailoring recruitment booths at engineering, business, and art faculties"],
      ["Setting Up a Clear Code of Conduct & Safe Space Reporting Path at Local Level", "ensuring every volunteer knows two independent contacts if an incident ever happens"],
      ["Turning Casual Event Helpers Into Core Committee Members", "mapping a natural, low-pressure ladder from first event shift to full team ownership"],
      ["Hosting Inter-Section Volunteer Exchanges Between Neighbouring Cities", "swapping 3 volunteers for a weekend to share fresh ideas and build national camaraderie"],
      ["Managing Volunteer Expectations Around Free Event Perks Fairly", "writing a transparent 1-paragraph volunteer perk policy so nobody feels resentful"],
      ["Celebrating Volunteer Milestones (1st Event, 1st Semester, Graduation Send-Off)", "building small traditions that make volunteers feel genuinely seen"],
      ["Preventing Post-Welcome-Week Crash: Mandatory Rest Week After Orientation", "scheduling zero internal meetings for 7 days right after Welcome Week wraps"],
      ["Supporting Volunteers Through Tough Personal Semesters With 'Light-Duty' Roles", "offering low-energy async roles instead of forcing an all-or-nothing resignation"],
      ["Running Engaging Local General Assemblies With Quorum & Lively Debate", "making local statutory meetings clear, accessible, and genuinely participatory"],
      ["HRN Semester Retrospective: One People-Care Habit Your Section Will Never Drop", "sharing the highest-impact HR and wellbeing habits discovered across the network"]
    ]
  },
  "community-ta" => {
    tag: "training-activities", polls: 7, wikis: 2,
    topics: [
      ["T&A Wiki: Inclusive Event Accessibility Checklist for Venues, Trips & Workshops", "building a practical 1-page pre-event accessibility audit covering mobility, sensory, and dietary needs"],
      ["T&A Wiki: 60-Minute Workshop Outlines Ready for Local Sections to Reuse", "sharing plug-and-play session plans on teamwork, event planning, and intercultural dialogue"],
      ["Designing Cultural Exchange Nights That Go Beyond Food: Music, Crafts & Storytelling", "running hands-on folk dance, calligraphy, and local-film evenings"],
      ["Outdoor Adventure Safety: Weather Cut-Offs, Gear Checks & Group Pace Rules for Hikes", "keeping mountain and coastal hikes safe and fun for mixed-fitness groups"],
      ["Running Memorable Pub Quizzes That Don't Favour One Country's Pop Culture", "writing balanced music, geography, visual, and quirky-science rounds for 30+ nationalities"],
      ["Cooking Classes on a Shoestring: Partnering With Dorm Kitchens & Culinary Schools", "teaching students to cook affordable local classics together in small teams"],
      ["Board Game & Tabletop Nights: Top 10 Language-Independent Games for Mixed Groups", "picking games like Dixit, Codenames Pictures, and Azul that work across any language level"],
      ["Hosting Impactful Pride & LGBTQ+ Inclusion Events With Local Community Organisations", "co-organising educational panels, queer cinema nights, and safe-space socials"],
      ["Skill-Share Evenings: Let Erasmus Students Teach Each Other Salsa, Origami or Coding", "empowering incoming students as peer facilitators with zero speaker budget"],
      ["Facilitating Sensitive Intercultural Debates Without Awkward Tension", "setting clear ground rules and curiosity-first prompts for 'Culture Café' discussions"],
      ["Organising Multi-Section Regional Trips: Lessons Learned From 150-Student Weekends", "coordinating rooming lists, shared coaches, and clear group leaders across 3 sections"],
      ["Running Creative Sustainability Workshops: Upcycling, Clothing Swaps & Zero-Waste Cosmetics", "turning Environmental Sustainability into hands-on social afternoons"],
      ["Sensory-Friendly & Quiet Socials: Book Swaps, Tea Tastings & Botanical Garden Walks", "creating welcoming spaces for students who prefer calm conversation over loud music"],
      ["Training First-Time Event Coordinators: A 3-Step Shadowing Checklist", "pairing new event leads with an experienced buddy from venue booking to post-event tidy-up"],
      ["Partnering With Local Museums & Theatres for Discounted Student Cultural Evenings", "unlocking after-hours guided tours and subtitled theatre nights for €3–€5"],
      ["Designing Interactive Online Icebreakers That Don't Make People Turn Off Their Cameras", "testing quick visual prompts, Miro warm-ups, and 2-minute breakout quests"],
      ["Running Charity Sports Tournaments: Combining Health & Well-Being With Social Impact", "raising funds for local youth shelters through mixed-gender volleyball and charity runs"],
      ["Dealing With Event No-Shows on Free Activities: Refundable €2 Deposits vs Waitlists", "solving the classic 60-signups-but-20-showed-up dilemma fairly"],
      ["Creating Memorable Farewell Ceremonies & Memory Books at the End of the Semester", "giving departing students a heartfelt send-off with polaroids, awards, and open-mic stories"],
      ["Facilitating Retrospectives After Big Events While Lessons Are Still Fresh", "running a crisp 20-minute 'What Rocked / What to Tweak' debrief within 72 hours"],
      ["Adapting Physical Team-Building Games for Small University Classrooms", "running energetic workshops even when desks are bolted to the floor"],
      ["Collaborating With Local Senior Homes for Intergenerational Language & Games Afternoons", "bridging local elders and international students through chess, tea, and stories"],
      ["Running Safe & Inclusive Water/Beach Sports Days During Spring Semester", "checking lifeguard presence, non-swimmer alternatives, and sun/hydration stations"],
      ["Building a Reusable Event Equipment Kit (Speakers, First-Aid, Signage, Name Tags)", "stopping sections from re-buying markers and tape every single month"],
      ["Using Non-Formal Education Methods Inside Routine Section Meetings", "swapping boring status updates for 15-minute creative problem-solving sprints"],
      ["Co-Hosting Mental Health & Mindfulness Walks During Dark November Weeks", "normalising stress check-ins through relaxed Sunday park walks with warm tea"],
      ["Celebrating Lesser-Known Cultural Holidays From Across Our 42 ESN Countries", "highlighting Diwali, Nowruz, Lunar New Year, Midsummer, and local traditions inclusively"],
      ["Coaching Nervous First-Time Trainers Before Their Debut Session", "practical rehearsal tips, pacing cues, and backup-slide confidence boosters"],
      ["Measuring Student Belonging: Turning Post-Event Feedback Into Better Spring Programming", "using 3 quick pulse questions to evolve your semester calendar"],
      ["T&A Hall of Fame: The Single Most Memorable Activity Your Section Ever Ran", "sharing favourite student-loved events to inspire next semester's calendars"]
    ]
  },
  "community-communication" => {
    tag: "communication", polls: 7, wikis: 2,
    topics: [
      ["Comms Wiki: Inclusive Vocabulary & Gender-Neutral Phrasing Quick Reference", "summarising practical English and local-language swaps from the ESN Inclusive Communication Manual"],
      ["Comms Wiki: VIM Logo Usage, Clear Space & Co-Branding Do's and Don'ts Gallery", "documenting clean partner co-branding layouts so ESN's Star never gets crowded"],
      ["Instagram Stories vs Grid Posts vs Broadcast Channels: Where Do Students Actually Look?", "comparing real click-through rates for event tickets across Instagram surfaces"],
      ["Writing Scannable Event Captions: The 5-Line Formula Students Read in 10 Seconds", "putting What, When, Where, Price, and Accessibility info right at the top"],
      ["Smartphone Event Photography Tips: Getting Crisp Shots in Dim Venues Without a DSLR", "practical exposure, framing, and candid-moment tricks for volunteer photographers"],
      ["Creating Accessible Infographics for Housing, Transport & Visa Guides", "keeping text large, uncluttered, and high-contrast for phone screens"],
      ["Managing Section Instagram DMs Without Letting Messages Slip Through the Cracks", "setting up Saved Replies for the top 10 recurring Welcome Week questions"],
      ["TikTok Trends vs Evergreen Utility Videos: What Actually Grows Local Section Reach?", "balancing fun campus humour with high-save city survival guides"],
      ["Designing Printable Welcome Booklets & Pocket Maps That Follow ESN VIM", "setting up clean bleed margins, CMYK-safe ESN colours, and QR links"],
      ["Consistent Typography Across Canva, Figma & Google Slides (Oswald + Lato Tips)", "fixing line-height, weight hierarchy, and fallback fonts across devices"],
      ["Promoting Alcohol-Free & Causes Events With Just as Much Visual Hype as Parties", "upgrading visuals and storytelling so sustainability and inclusion events sell out fast"],
      ["Handling Negative Comments or Online Trolls Calmly & Professionally", "knowing when to reply constructively, when to move to DM, and when to moderate"],
      ["Building a 1-Page Media & Press Kit for Local Newspapers and University Newsrooms", "getting local press coverage for Erasmus Days, clean-ups, and international dinners"],
      ["Audio & Music Licensing for Reels/TikTok: Avoiding Muted Videos on Business Accounts", "navigating commercial audio libraries and royalty-free tracks cleanly"],
      ["Collaborative Student Takeovers: Letting Incoming Students Run Instagram Stories for a Day", "setting light brand & safety guidelines so authentic student voices shine"],
      ["Refreshing Your Section Website Copy Ahead of New Arrivals: 20-Minute Audit", "fixing broken links, outdated board photos, and buried ESNcard instructions"],
      ["Designing Event Merch (Tote Bags, Hoodies, Lanyards) Students Actually Wear After Erasmus", "pairing subtle ESN Star placement with tasteful city illustrations"],
      ["Using Alt-Text Generators as a Starting Point — And Why Human Review Still Matters", "writing concise, context-rich alt text in under 30 seconds per image"],
      ["Running Countdown Campaigns for Major Trips Without Annoying Followers", "pacing teaser, launch, reminder, and last-tickets posts cleanly"],
      ["Visual Storytelling for Annual Reports: Turning Dry Numbers Into Shareable Impact Cards", "designing 5-slide annual impact recaps for universities and National Agencies"],
      ["Coordinating Comms During Multi-Day National Platforms & Regional Events", "splitting live-story, photography, and recap roles so one volunteer doesn't burn out"],
      ["Colour-Blind-Safe Charts & Maps for ESNsurvey and Advocacy Graphics", "avoiding red/green-only legends and adding clear direct labels"],
      ["Creating Welcome Video Trailers Under 45 Seconds That Get Played at University Orientations", "scripting punchy, subtitled intro videos IROs love showing on the big screen"],
      ["Organising Your Canva Team Workspace So Templates Don't Get Accidentally Overwritten", "locking brand templates and using a clear 'Copy Before Editing' folder"],
      ["Writing Compelling Open Call Posts That Actually Attract Volunteer Applications", "focusing on what volunteers will learn and experience instead of a scary list of duties"],
      ["Cross-Posting Smartly Across Instagram, WhatsApp, Website & Email Without Copy-Paste Chaos", "adapting one core announcement cleanly for 4 channels in 10 minutes"],
      ["Archiving Past Campaign Assets for Next Year's Communication Manager", "leaving editable source files and top-performing post analytics in one handover folder"],
      ["Using Memes Tastefully Within ESN's Tone of Voice and Inclusive Guidelines", "keeping humour relatable, punchy, and 100% punch-up (never at students' expense)"],
      ["Tracking Simple Comms KPIs That Actually Matter (Saves, Shares, Ticket Clicks)", "moving past vanity likes to metrics that reflect real student engagement"],
      ["Comms Showcase: Share Your Proudly VIM-Compliant Favourite Graphic of the Semester!", "celebrating standout local design wins and exchanging constructive tips"]
    ]
  },
  "community-it" => {
    tag: "it-community", polls: 6, wikis: 2,
    topics: [
      ["IT Wiki: Shared Snippets & Boilerplates for ESN Accounts OAuth 2.0 (Node, Python, Ruby, PHP)", "collecting minimal, copy-paste-ready OAuth 2.0 / OIDC login examples matching accounts.esn.org"],
      ["IT Wiki: Annual Local Webmaster Handover Checklist (DNS, SSL, Backups, Vault, Workspace)", "keeping a concise 1-page handover runbook so zero infrastructure gets orphaned in July"],
      ["Setting Up Automated SSL Certificate Renewal Monitoring (Let's Encrypt / Caddy / Traefik)", "preventing silent Certbot cron failures before Welcome Week traffic spikes"],
      ["Google Workspace for Nonprofits Hygiene: Shared Drives, Alumni Offboarding & Role Aliases", "keeping `president@` and `treasurer@` aliases cleanly decoupled from personal accounts"],
      ["Lightweight Event Registration Micro-Apps: When to Build vs When to Use Pretix/Tally", "avoiding over-engineering when an off-the-shelf tool solves 95% of section needs"],
      ["Securing Section Admin Panels: Enforcing 2FA, SSH Keys & Fail2ban in 15 Minutes", "hardening small €5 VPS boxes cleanly without complex enterprise tooling"],
      ["Building Accessible, Mobile-First HTML Email Templates for Section Newsletters", "making sure announcements render cleanly in Gmail, Apple Mail, and Outlook dark mode"],
      ["Automating Buddy-System Exports Without Leaking Personal Data Into Public Sheets", "applying least-privilege sharing and automatic post-semester data deletion"],
      ["Using GitHub Projects & Issue Templates to Track Local Section IT Requests", "stopping webmaster requests from getting buried in midnight WhatsApp voice notes"],
      ["Docker Compose Best Practices for Small ESN Servers: Healthchecks, Logs & Watchtower", "keeping disk space clean and containers auto-recovering after reboots"],
      ["Integrating Stripe & Mollie Webhooks Safely Into Local Ticketing Workflows", "verifying webhook signatures and handling idempotent payment retries cleanly"],
      ["Performance Profiling Slow Drupal / Satellite Pages: Caching & Database Quick Wins", "cutting server response times from 2.5s down to under 300ms"],
      ["Setting Up Free Status Pages (Uptime Kuma / Cachet) for National IT Infrastructure", "giving local sections a live status URL during high-traffic registration launches"],
      ["Migrating Legacy WordPress Section Sites Cleanly to ESN Satellite", "mapping URL redirects and preserving SEO/event archives smoothly"],
      ["Managing Shared Secrets Across a 3-Person National IT Team (Bitwarden / Vaultwarden / SOPS)", "eliminating `.env` files passed around in Telegram DMs forever"],
      ["Automating ESNcard Expiry Checks & Membership Roster Syncs Safely", "respecting API rate limits and caching responses cleanly"],
      ["Zero-Downtime Static Sites on Cloudflare Pages / GitHub Pages for National Platforms", "launching lightning-fast event microsites for €0 hosting cost"],
      ["Writing Clear Bug Reports & RFCs That Non-Technical Board Members Can Understand", "bridging the gap between IT volunteers and National Boards"],
      ["Testing Keyboard Navigation & Screen-Reader Compatibility on Local Web Portals", "running a quick 10-minute Tab-key + NVDA/VoiceOver pass before launch"],
      ["Cost Optimisation for National ESN Cloud Bills: Right-Sizing Servers & Object Storage", "cutting monthly VPS and storage costs by 40% without sacrificing reliability"],
      ["Building Simple Telegram/Discord Announcement Bots Using Discourse Category RSS Feeds", "pushing statutory notices and IT alerts automatically without polling"],
      ["Handling GDPR Data Subject Access & Deletion Requests on Local Section Databases", "designing clean cascade-delete scripts so student data removal takes 1 minute"],
      ["Onboarding Non-CS Volunteers to Basic Git & Pull Requests in One 30-Minute Session", "empowering Comms and Board members to edit Markdown docs directly on GitHub"],
      ["IT Community Retrospective: Biggest Tech Win & Funniest Bug Fixed This Semester", "sharing war stories and reusable fixes across local and national webmasters"]
    ]
  },
  "it-community" => {
    tag: "ga-app", polls: 2, wikis: 0,
    topics: [
      ["Discourse Plugin Audit: Keeping Only Officially Supported Bundled Plugins for Safe Upgrades", "reviewing `discourse-assign`, `discourse-solved`, `discourse-policy`, `discourse-calendar`, and `discourse-oauth2-basic`"],
      ["Designing a Clean Production Docker Deployment Architecture for ESN GA Discourse", "sizing CPU, RAM, PostgreSQL, Redis, Mailgun/Postmark SMTP, and encrypted S3 backups"],
      ["Benchmarking Discourse Search Across 500+ Topics & PDF Governance References", "testing full-text search, tag filters, and in-topic search speed for delegates"],
      ["Configuring Custom Email Digest Defaults So National Boards Never Feel Spammed", "tuning daily/weekly summary defaults and Mailing List Mode for email-loyal NRs"],
      ["Staging vs Production Environments: Testing Discourse Major Upgrades Before Rolling Out", "running a quick restore-and-upgrade smoke test before each GA cycle"],
      ["Automated Role-Isolation Regression Tests: Verifying Zero Cross-Community Leakage on CI", "writing a 30-line Ruby `Guardian` assertion suite that runs after every group change"],
      ["Integrating Discourse Webhooks With GA-App & Calendar Feeds (.ics Subscriptions)", "allowing delegates to subscribe to GA consultation calls directly in Google Calendar"],
      ["Dark Mode & WCAG AAA Contrast Audit on Custom ESN Discourse Theme CSS", "verifying focus rings, badges, poll bars, and quote blocks in both ESN Light and Dark"],
      ["Evaluating Discourse AI / Topic Summaries vs Human-Curated Wiki Summaries for Long Threads", "comparing built-in 'Summarize This Topic' against manual GA CT summary posts"],
      ["Production Go-Live Checklist for an ESN International Discourse Pilot", "settling domain (`forum.esn.org`), SPF/DKIM, OAuth client credentials, and admin backup keys"]
    ]
  },
  "ga-proposals" => {
    tag: "ga-autumn-2026", polls: 4, wikis: 1,
    topics: [
      ["Wiki: Pre-GA Amendment Drafting Tracker & Co-Sponsor Matrix (Spring GA 2027)", "tracking all active Internal Rules and Policy amendment drafts, lead NOs, and co-sponsor counts in one table"],
      ["Draft Motion: Establishing a Formal 12-Month Discourse GA Forum Pilot Mandate", "defining clear success KPIs, privacy safeguards, and an evaluation vote at GA Spring 2028"],
      ["Internal Rules Discussion: Clarifying Speaking Time Limits & Right-of-Reply Order in Plenary", "keeping high-stakes debates fair so smaller NOs get equal floor time alongside frequent speakers"],
      ["Elections Reform Idea: Publishing Standardised 2-Page Candidate Manifestos 14 Days Pre-GA", "giving National Boards consistent, comparable info across all IB, GA CT, AC, and AB candidates"],
      ["Proposal Review: Updating Online/Hybrid Quorum Verification Under Statutes Art. 38", "streamlining roll-call checks without losing 25 minutes of plenary time per session"],
      ["Motion Idea: Mandatory Financial Impact Box on Every New Policy or Project Proposal", "requiring proposers to estimate IB/office hours and EUR cost before plenary voting"],
      ["Friendly Amendment Clinic: Cleaning Up Terminology Across Older Pre-2026 Policy Documents", "aligning legacy pre-2026 document titles with `Other/Taxonomy of Documents in ESN.pdf`"],
      ["Discussion: Allowing Co-Authored Cross-NO Proposals to Split Presentation Time Cleanly", "encouraging joint multi-region proposals rather than competing single-NO motions"],
      ["Proposal Concept: Annual Accessibility & Inclusion Audit of Statutory GA Meetings", "collecting anonymous delegate accessibility feedback after every GA to guide future OCs"],
      ["Clarifying Proxy Voting Limits & Emergency Delegate Substitution Procedures", "making sure last-minute illness or flight cancellations never disenfranchise an NO"],
      ["Debate: Should Procedural Motions Be Decided by Simple Majority With Immediate Visual Count?", "speeding up routine procedural votes while preserving qualified majorities for statutory items"],
      ["Proposal Review: Standardising Open Call Timelines Across International Committees", "giving NOs predictable 3-week notice windows to nominate qualified volunteers"],
      ["Draft Motion: Recognising Asynchronous Pre-GA Q&As as Part of Official Proposal Records", "ensuring written answers given on the forum carry clear reference value in plenary"],
      ["Consultation on GA Working Group Formats: Smaller Thematic Breakouts vs Full Plenary", "testing structured 45-minute breakout rooms for complex strategy reviews"],
      ["Proposal Check: Aligning Events Policy Sustainability Targets With 2025–2031 Vision", "setting realistic, measurable waste-reduction and green-travel goals for international events"],
      ["Pre-GA Readiness Poll: Which Pending Proposals Need a Live Pre-GA Q&A Call?", "prioritising limited live Zoom time strictly for the most complex or contested motions"]
    ]
  },
  "consultations" => {
    tag: "consultation", polls: 4, wikis: 1,
    topics: [
      ["Policy Wiki: National Student Housing Crisis Evidence & University Best Practices", "gathering concrete rent figures, dorm waitlists, and university guarantees across 42 NOs"],
      ["Consultation: Priorities for ESN's Next Erasmus+ Programme (2028–2035) Position Paper", "ranking grant adequacy, inclusion top-ups, green travel, and non-EU participation"],
      ["Feedback Request: Refreshing the ESN Inclusive Communication Manual for 2027", "collecting missing examples, multilingual tips, and digital-accessibility updates from NOs"],
      ["Consultation: How Should ESN International Support Non-EU & Associated-Country NOs?", "identifying practical visa, funding, and Erasmus+ ICM capacity-building priorities"],
      ["Mid-Term Strategy Pulse: Which 2025–2028 Strategic Goal Feels Most Behind Locally?", "gathering candid NO reality checks to guide next year's Action Plan"],
      ["Consultation: Designing a Shared ESN Volunteer Mental Health & Burnout Prevention Charter", "aligning local, national, and international wellbeing norms into practical guidelines"],
      ["Policy Discussion: Strengthening Student Representation on University Governance Boards", "sharing how NOs and sections win formal seats on university internationalisation committees"],
      ["Consultation: Future of ESNcard Digital Verification & Mobile Wallet Integration", "gathering student and partner feedback on digital-first ESNcard adoption"],
      ["Feedback: Improving Clarity & Timing of International Board Quarterly Reports", "asking NOs what format makes IB progress easiest to read and discuss locally"],
      ["Consultation: Making Regional Platforms More Accessible for Low-Budget Local Sections", "exploring fee tiers, early-bird solidarity spots, and hybrid workshop streams"],
      ["Policy Exchange: Combating Discrimination & Xenophobia Faced by International Students", "collecting safe reporting mechanisms and university anti-discrimination allies"],
      ["Consultation: Standardising ESN Environmental Impact Reporting for Large Events", "picking 3 lightweight metrics OCs can actually track without heavy admin burden"],
      ["Feedback Request: Updating the Taxonomy of Documents in ESN for Digital-First Workflows", "clarifying how collaborative Wikis and forum consultations map to official ESN document types"],
      ["Consultation: Strengthening Alumni-to-Network Mentoring Without Creating Parallel Structures", "gathering NO views on structured career and governance mentoring by ESN alumni"],
      ["Policy Discussion: Supporting Vocational, Short-Cycle & Part-Time Mobility Students", "ensuring ESN's local services welcome non-traditional exchange pathways"],
      ["Consultation Wrap-Up: How Can We Boost Local Section Participation in International Consultations?", "testing shorter 5-minute pulse polls and plain-English summaries"]
    ]
  },
  "ga-logistics-qa" => {
    tag: "between-ga", polls: 3, wikis: 0,
    topics: [
      ["Q&A: How Does Simultaneous Hybrid Plenary Streaming & Voting Work for Online Delegates?", "explaining audio routing, mic queues, and verified electronic ballot links"],
      ["Packing & Prep Checklist for 4-Day GA Meetings: What Delegates Always Forget", "sharing practical reminders (EU adapters, refillable bottles, quiet-room headphones, comfy layers)"],
      ["OC Best Practices: Designing Energising Coffee Breaks & Healthy Plenary Catering", "balancing budget with fresh fruit, vegan/allergen options, and afternoon hydration"],
      ["Travel Fund Q&A: Combining Two ESN Events Into One Multi-Stop Rail Ticket", "clarifying pro-rata reimbursement when a delegate attends a Regional Platform and GA back-to-back"],
      ["Host-City Accessibility Guide: Step-Free Hotel-to-Plenary Routes & Local Transit Passes", "ensuring OCs publish verified accessibility maps 4 weeks before arrival"],
      ["Managing Delegation Handovers When an NO Replaces a Delegate After Registration Closes", "explaining name-change deadlines, badge updates, and voting-rights transfer"],
      ["OC Budget Transparency: Typical Cost Breakdown of Hosting a 200-Delegate GA", "helping prospective Autumn 2027 / Spring 2028 bidders build realistic grant & fee plans"],
      ["Plenary Tech Desk Q&A: Laptop Charging, Slide Clickers & Live Timer Screens", "preventing technical hiccups during packed statutory sessions"],
      ["Arriving Early or Staying Late: Guidelines on Self-Funded Extra Nights at GA Hotels", "clarifying how extra personal nights are separated cleanly on hotel invoices"],
      ["Evening Socials at Statutory Events: Balancing Networking With Rest & Early Plenaries", "keeping socials welcoming, inclusive, and respectful of 09:00 AM plenary starts"],
      ["Q&A: Official Certificates of Attendance for Universities & Employers", "requesting signed GA attendance letters so student delegates get excused absences"],
      ["Post-GA Feedback Loop: Which Logistics Improvement Made the Biggest Difference Recently?", "collecting quick delegate votes to pass straight to the next OC"]
    ]
  },
  "national-boards-exchange" => {
    tag: "between-ga", polls: 4, wikis: 1,
    topics: [
      ["NO Exchange Wiki: Annual National Platform Dates & Open Observer Seats (2026/2027)", "co-editing a shared European calendar so neighbouring NOs can visit and co-invite trainers"],
      ["Managing Rapid Growth: How Mid-Sized NOs Scale From 6 to 15 Local Sections Smoothly", "introducing regional coordinators and lighter compliance workflows as an NO grows"],
      ["National Board Recruitment Campaigns: Attracting Diverse Candidates From Outside the Capital", "combating capital-city bias so regional sections feel equally represented on the National Board"],
      ["Structuring National Support Structures Without Creating Bureaucracy for Small NOs", "deciding when to launch a dedicated National Comms or IT team vs keeping it lean"],
      ["Handling Local Section Financial Emergencies: When & How Should the National Board Step In?", "sharing respectful, constructive intervention playbooks when a local section hits trouble"],
      ["Running Effective Monthly Online Calls With All Local Section Presidents", "keeping 60-minute national president calls interactive instead of one-way announcements"],
      ["National Board Handover Weekends: Ideal Agenda for Smooth Knowledge Transfer", "balancing legal/bank handovers, visioning, and team trust-building in 48 hours"],
      ["Building Long-Term Relationships With Embassies & Cultural Institutes at National Level", "unlocking free event venues, cultural grants, and speakers for local sections"],
      ["National Compliance Checks That Feel Like Coaching Rather Than Policing", "pairing annual statutory reviews with personalised growth feedback for every section"],
      ["Sharing National Crisis-Response Protocols: What If a Major Incident Happens on a Section Trip?", "establishing calm 24/7 escalation trees and media-response roles"],
      ["Co-Hosting Bilateral Cross-Border Events (e.g. Benelux, Nordic-Baltic, DACH, Adriatic)", "pooling budgets and volunteers for unforgettable regional student gatherings"],
      ["National ESNcard Distribution Logistics: Central Warehouse vs Direct-to-Section Shipping", "comparing postage costs, tracking accuracy, and turnaround speed across NOs"],
      ["Encouraging Local Volunteers to Step Up to International Committees & Support Structures", "demystifying international roles and writing supportive NO endorsement letters"],
      ["Managing National Board Burnout During Overlapping Exam & GA Preparation Months", "implementing rotating 'light weeks' and clear deputy backups"],
      ["National Alumni Associations: Legal Setup, Mentoring & Annual Homecoming Events", "keeping experienced former National Board members warmly connected"],
      ["Cross-NO Peer Review: Swapping Annual Reports & Budgets With a Buddy NO for Fresh Eyes", "getting honest, friendly feedback from a similar-sized NO before your National Assembly"]
    ]
  },
  "general" => {
    tag: nil, polls: 4, wikis: 1,
    topics: [
      ["Wiki: ESN Volunteer Book, Podcast & Documentary Recommendations Across Europe", "sharing favourite reads, travel podcasts, and European films for long train rides"],
      ["Coffee vs Tea vs Energy Drinks: What Fuels Your Late-Night ESN Prep?", "settling the eternal volunteer hydration debate with good humour"],
      ["Post Your Favourite Sunset or Campus Photo Spot From Your Home City!", "describing the view that makes you smile every time you walk to university"],
      ["Best Budget Meal You Mastered During Your Erasmus Exchange?", "sharing 10-minute student recipes that saved your wallet abroad"],
      ["Funniest Auto-Correct or Typo You Ever Sent in an Official ESN Message?", "laughing together at harmless email and chat bloopers"],
      ["What Song Instantly Transports You Back to Your Erasmus Semester?", "sharing nostalgic exchange tracks and the memories behind them"],
      ["Morning Lark vs Midnight Owl: When Do You Actually Get Your Best ESN Work Done?", "comparing 07:00 AM inbox clearers with 01:00 AM Canva designers"],
      ["Bucket-List European Train Journey You Still Want to Take One Day?", "dreaming up scenic rail routes from the Bernina Express to the West Highland Line"],
      ["What's One Local Phrase or Idiom From Your Language That Makes Zero Sense in English?", "sharing hilarious literal translations from across 42 ESN countries"],
      ["ESN Merch Flex: What Is the Oldest ESN T-Shirt, Hoodie or Lanyard You Still Own?", "celebrating vintage section tees and beloved event badges"],
      ["Favourite Board Game, Video Game or Sport to Play With Flatmates After Exams?", "swapping cozy co-op games and casual weekend sports"],
      ["If ESN Hosted a 'European Bake-Off' at the Next GA, What Would You Bake?", "pitching your signature hometown dessert for a friendly GA showdown"],
      ["Rainy-Day Comfort Rituals: How Do You Beat Grey Autumn & Winter Afternoons?", "sharing cosy playlists, bakeries, saunas, and study-break walks"],
      ["Strangest Thing You Have Ever Packed in a Carry-On Bag for an ESN Event?", "from 400 ESNcards and giant flags to local cheeses and foam gavels"],
      ["Gratitude Wall: Shout Out an ESN Teammate (or Fictional Demo Buddy!) Who Made Your Week", "spreading warm appreciation across local, national, and international volunteers"],
      ["Dream Collaboration: If You Could Swap ESN Roles With Anyone for One Week, Which Role?", "imagining a week in the shoes of a Treasurer, Webmaster, Comms Lead, or GA Chair"]
    ]
  }
}

POLL_TEMPLATES = [
  ["Strongly support — ready to adopt", "Support with small local adjustments", "Needs more discussion first", "Prefer keeping our current approach"],
  ["Already doing this and loving it", "Planning to pilot this next semester", "Interested — need a starter template", "Not applicable to our local context"],
  ["High priority for this semester", "Medium priority — good for next term", "Nice to have if capacity allows", "Low priority right now"],
  ["Option A (structured & standardised)", "Option B (flexible & locally adapted)", "Hybrid of both depending on size", "Unsure — curious what others think"]
]

REPLY_FRAMES = [
  ->(title, focus, city, peer) { "Really glad you opened **#{title}**! At #{city} we ran into this exact challenge around #{focus}, and putting together a short 1-page checklist saved our volunteers hours of guesswork." },
  ->(title, focus, city, peer) { "+1 to `@#{peer}`! In #{city} we piloted a lightweight approach to #{focus} during Welcome Week and saw an immediate jump in clarity. Happy to share our template if anyone wants to adapt it." },
  ->(title, focus, city, peer) { "Super useful thread — one extra nuance from #{city}: documenting #{focus} cleanly before July board handover makes a huge difference when new volunteers step in." },
  ->(title, focus, city, peer) { "From #{city}'s perspective, the biggest unlock for #{focus} was looping in our local partners two weeks earlier than usual. Cut last-minute stress in half!" },
  ->(title, focus, city, peer) { "Echoing `@#{peer}` here — at #{city} we also noticed that keeping #{focus} plain-English and mobile-friendly doubled student engagement right away." },
  ->(title, focus, city, peer) { "Love seeing how other teams tackle #{focus}! We tried a quick 20-minute retrospective on this at #{city} last month and already spotted two easy wins for next semester." },
  ->(title, focus, city, peer) { "Quick tip from #{city} on **#{title}**: assign one clear backup buddy for #{focus} so exam week never stalls momentum." },
  ->(title, focus, city, peer) { "Totally agree with `@#{peer}` — having a single searchable thread here for #{focus} beats digging through three separate chat groups every semester!" },
  ->(title, focus, city, peer) { "In #{city} we paired #{focus} with a tiny 2-question feedback form afterwards, and the student suggestions were honestly way better than anything we brainstormed alone." },
  ->(title, focus, city, peer) { "Count #{city} in for testing this! Our team has been looking for practical examples of #{focus} that work even with a lean 10-person volunteer crew." },
  ->(title, focus, city, peer) { "Adding a quick data point from #{city}: once we standardised #{focus} across our semester calendar, incoming volunteers felt confident leading it on their own within a month." },
  ->(title, focus, city, peer) { "Great point by `@#{peer}`! At #{city} we also double-checked accessibility and inclusion details around #{focus}, which made the whole initiative much more welcoming." },
  ->(title, focus, city, peer) { "Bookmarking **#{title}** for our next team meeting in #{city}! Seeing real peer examples of #{focus} saves us from reinventing the wheel." },
  ->(title, focus, city, peer) { "We faced the exact same hurdle with #{focus} in #{city} last autumn — switching to async prep before our live call fixed 80% of the bottleneck." },
  ->(title, focus, city, peer) { "Seconding `@#{peer}` from #{city}: starting small with a single pilot around #{focus} is way less intimidating than trying to overhaul everything at once." },
  ->(title, focus, city, peer) { "From #{city}: would love to see a short summary of #{focus} added to our shared community guide once a few more sections chime in!" },
  ->(title, focus, city, peer) { "Really appreciate the honest reflections on #{focus} here — in #{city} we learned the hard way that clear timelines matter even more than fancy tools." },
  ->(title, focus, city, peer) { "Huge kudos for kicking off **#{title}**! #{city} is keen to co-develop a reusable resource on #{focus} ahead of the next semester cycle." }
]

puts "=== Wave 5: Doubling Forum Content (260 Topics / 1,040 Posts / 62 Polls / 16 Wikis) ==="
RateLimiter.disable
prev_unique_mins = SiteSetting.unique_posts_mins
SiteSetting.unique_posts_mins = 0
created_topics = 0
skipped_topics = 0

begin
  CATALOGUE.each do |slug, cfg|
    pool = POOLS[slug]
    category = cat(slug)
    poll_count = cfg[:polls]
    wiki_count = cfg[:wikis]

    cfg[:topics].each_with_index do |(title, focus), idx|
      if Topic.exists?(title: title, deleted_at: nil)
        skipped_topics += 1
        next
      end

      author_uname = pool[(idx * 2) % pool.size]
      others = pool.reject { |x| x == author_uname }
      r1_u = others[(idx * 3) % others.size]
      r2_u = others[(idx * 3 + 1) % others.size]
      r3_u = others[(idx * 3 + 2) % others.size]

      is_wiki = idx < wiki_count
      has_poll = !is_wiki && (idx >= wiki_count) && (idx < wiki_count + poll_count)

      # Rich varied formatting: table on Wikis, poll on poll topics, checklist/details on alternating others
      extra = if is_wiki
        "\n\n| Country / Section | Practical Approach | Key Tip |\n| :--- | :--- | :--- |\n| **#{u(author_uname).custom_fields['user_field_1']}** | Pilot template in progress | Keep it concise & handover-ready |\n| **#{u(r1_u).custom_fields['user_field_1']}** | *(edit to add yours!)* | — |"
      elsif has_poll
        opts = POLL_TEMPLATES[idx % POLL_TEMPLATES.size].map { |o| "* #{o}" }.join("\n")
        pname = "w5_#{slug.gsub(/[^a-z0-9]/, '_')}_#{idx}"
        "\n\n[poll name=#{pname} type=regular public=true]\n#{opts}\n[/poll]"
      elsif idx.even?
        "\n\n- [ ] Clarify local/national ownership and timeline\n- [ ] Keep wording inclusive, concise, and accessible\n- [ ] Capture lessons learned for the next board handover"
      else
        "\n\n[details=\"Quick context & takeaways from #{u(author_uname).custom_fields['user_field_1']}\"]\nWe focused on #{focus}, keeping volunteer workload realistic during exam periods and aligning cleanly with ESN standards.\n[/details]"
      end

      body = "Hi everyone! Opening a focused thread on **#{focus}**.\n\nWe have been comparing notes locally at **#{u(author_uname).custom_fields['user_field_1']}** and would love to hear what is actually working across other sections and NOs.#{extra}\n\nWhat has been your biggest win or lesson learned here?"

      tags = cfg[:tag] ? [cfg[:tag]] : []
      creator = PostCreator.new(
        u(author_uname),
        title: title,
        raw: body,
        category: category.id,
        tags: tags,
        skip_validations: false
      )
      post = creator.create
      unless post && post.persisted?
        raise "Failed topic '#{title}' in #{slug} as @#{author_uname}: #{creator.errors.full_messages.join(', ')}"
      end
      post.update!(wiki: true) if is_wiki

      topic = post.topic
      [r1_u, r2_u, r3_u].each_with_index do |ru, ri|
        city = u(ru).custom_fields["user_field_1"] || "our team"
        prev = ri == 0 ? author_uname : [r1_u, r2_u][ri - 1]
        frame = REPLY_FRAMES[(idx * 3 + ri + created_topics) % REPLY_FRAMES.size]
        rc = PostCreator.new(
          u(ru),
          topic_id: topic.id,
          raw: frame.call(title, focus, city, prev),
          skip_validations: false
        )
        rp = rc.create
        unless rp && rp.persisted?
          raise "Failed reply on ##{topic.id} as @#{ru}: #{rc.errors.full_messages.join(', ')}"
        end
      end

      created_topics += 1
      puts "  ... seeded #{created_topics} new topics so far (latest: ##{topic.id} in #{slug})" if (created_topics % 20).zero?
    end
  end

  # Isolation spot-check
  it_user = u("local_it_reykjavik")
  g = Guardian.new(it_user)
  puts "\n=== Wave 5 Complete! (+#{created_topics} new topics, #{skipped_topics} skipped) ==="
  puts "Isolation check (@local_it_reykjavik): general=#{g.can_see?(cat('general'))}, community-it=#{g.can_see?(cat('community-it'))}, community-bfc=#{g.can_see?(cat('community-bfc'))}, ga-proposals=#{g.can_see?(cat('ga-proposals'))}"
  puts "\n=== FINAL LIVE METRICS ==="
  puts "Active users:   #{User.where('id > 0').count}"
  puts "Regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
  puts "Regular posts:  #{Post.joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }, deleted_at: nil, post_type: Post.types[:regular]).count}"
  puts "Polls:          #{Poll.count}"
  puts "Wikis:          #{Post.where(wiki: true, deleted_at: nil).count}"
  puts "Assignments:    #{Assignment.where(active: true).count}"
ensure
  SiteSetting.unique_posts_mins = prev_unique_mins
  RateLimiter.enable
end
