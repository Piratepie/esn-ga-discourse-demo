# frozen_string_literal: true
# Mega-Thread Expansion on Topic #29 ("Proposal Discussion: Updating the 2022 Travel Fund Rules Ahead of Spring GA 2027")
# Adds 66 distinct, threaded, multi-NO replies (16 -> 82 posts = 4+ full Discourse pages)
# plus realistic likes so Discourse's "Summarize This Topic" and timeline scrubber shine.

topic = Topic.find(29)
raise "Topic #29 not found!" unless topic

def u(username)
  User.find_by!(username: username)
end

def add_megathread_reply(topic, author_username:, raw:, reply_to: nil)
  author = u(author_username)
  sig = raw.strip[0, 50]
  existing = topic.posts.where(user_id: author.id, deleted_at: nil).find { |p| p.raw.strip.start_with?(sig) }
  if existing
    puts "  [skip] Post ##{existing.post_number} by @#{author_username}"
    return existing
  end

  opts = {
    topic_id: topic.id,
    raw: raw,
    skip_validations: false
  }
  opts[:reply_to_post_number] = reply_to if reply_to

  creator = PostCreator.new(author, opts)
  post = creator.create
  unless post && post.persisted?
    raise "Failed reply by @#{author_username}: #{creator.errors.full_messages.join(', ')}"
  end
  puts "  [+] Post ##{post.post_number} by @#{author_username}#{reply_to ? " (reply to ##{reply_to})" : ""}"
  post
end

replies = [
  # === ROUND 1: Geographic & Financial Realities Across All Regions (24 posts) ===
  {
    author: "nb_demo_iceland",
    reply_to: 12,
    raw: <<~MD
      Joining this thread from **ESN Iceland**! First, huge thanks to everyone co-editing the Wiki draft in Post #12.

      From Reykjavík, taking a train to continental Europe is obviously impossible unless someone builds a 1,400 km underwater tunnel before Spring GA 2027. :sweat_smile: Our biggest issue with the 2022 Travel Fund Rules is the flat ceiling: a return flight from Keflavík booked 6 weeks ahead routinely sits around €420–€550, which eats our entire annual NO reserve if we send two delegates.

      **Proposal:** Introduce a **Tier 3 (Island & Peripheral Distance Band > 2,000 km)** with a higher cap so peripheral NOs are not structurally penalised by geography.
    MD
  },
  {
    author: "nb_demo_cyprus",
    reply_to: 17,
    raw: <<~MD
      [quote="nb_demo_iceland, post:17, topic:29"]
      Introduce a **Tier 3 (Island & Peripheral Distance Band > 2,000 km)** with a higher cap so peripheral NOs are not structurally penalised by geography.
      [/quote]

      **100% seconded by ESN Cyprus!** Flying out of Larnaca or Paphos in spring/autumn often requires an overnight connection in Athens or Vienna, meaning we hit both higher airfares *and* layover costs. A distance-tiered ceiling is by far the fairest upgrade to the 2022 rules.
    MD
  },
  {
    author: "nb_demo_malta",
    reply_to: 18,
    raw: <<~MD
      Adding **ESN Malta's** voice to the island coalition! Direct routes from Luqa to smaller host cities are rare outside summer, so even booking 2 months ahead we often have to combine a flight + 3-hour regional train. Making sure **airport-to-host-city rail transfers** are explicitly bundled into the main travel cap (not treated as an excluded "local transit" item) would help us enormously.
    MD
  },
  {
    author: "nb_demo_ireland",
    reply_to: 17,
    raw: <<~MD
      From **ESN Ireland**: we actually *can* do SailRail (ferry + train via Holyhead/Cherbourg) to Western European GAs, and we would love to! The catch is that SailRail takes ~20 hours and costs roughly **€140 more** than a Ryanair flight. If the updated rules include a **+25% Green Travel ceiling uplift** for rail+ferry itineraries, ESN Ireland will gladly take the ferry! :ferry:
    MD
  },
  {
    author: "nb_demo_uk",
    reply_to: 20,
    raw: <<~MD
      [quote="nb_demo_ireland, post:20, topic:29"]
      If the updated rules include a **+25% Green Travel ceiling uplift** for rail+ferry itineraries, ESN Ireland will gladly take the ferry!
      [/quote]

      Same from **ESN UK**! Eurostar booked 8 weeks ahead is reasonable, but booked 3 weeks ahead (after late NO elections or visa confirmations) jumps past £260 return. A Green Travel uplift + explicit recognition of Eurostar/ferry routes makes sustainable travel realistic instead of aspirational.
    MD
  },
  {
    author: "nb_demo_armenia",
    reply_to: 17,
    raw: <<~MD
      Bringing the **Caucasus perspective from ESN Armenia**: for us there are two compounding barriers — distance (>2,500 km to Central Europe) *and* **Schengen visa lead times**. We cannot safely buy non-refundable budget flights until our embassy appointment is confirmed, by which time fares have already climbed by 40%.

      Could the updated rules include a **documented visa-delay exception** for the cheapest-fare comparison?
    MD
  },
  {
    author: "nb_demo_azerbaijan",
    reply_to: 22,
    raw: <<~MD
      **ESN Azerbaijan** strongly backs `@nb_demo_armenia` on this! Last year we paid €60 extra for a **flexible/refundable fare** specifically because our Schengen visa decision arrived only 9 days before departure. Under the old 2022 wording, refundable fare differences were grey-area — let's explicitly allow refundable fares when a visa is required!
    MD
  },
  {
    author: "nb_demo_georgia",
    reply_to: 23,
    raw: <<~MD
      **ESN Georgia** +1! And one more practical point: **Schengen visa application fees (€90)** + mandatory travel insurance for non-Schengen delegates are a real travel cost of attending the GA. Even if the Travel Fund cannot cover 100% of visa fees, should we at least clarify whether visa fees count as an eligible line item within the NO's existing cap?
    MD
  },
  {
    author: "nb_demo_ukraine",
    reply_to: 24,
    raw: <<~MD
      From **ESN Ukraine**: because Ukrainian airspace remains closed, every single GA journey starts with a **12–16 hour overnight train to Warsaw, Przemyśl, or Chișinău** before we can even board a connecting train or flight. Explicitly covering **multi-leg cross-border rail + flight combinations** (and overnight sleeper berths for journeys > 10 hours) is essential for our delegates to attend safely.
    MD
  },
  {
    author: "nb_demo_moldova",
    reply_to: 25,
    raw: <<~MD
      **ESN Moldova** echoes `@nb_demo_ukraine` completely! Chișinău has limited direct connections, so our delegates often take the overnight train to Bucharest first. Having clear language that **combined rail + flight itineraries** are reimbursed as one unified trip removes all ambiguity during reimbursement review.
    MD
  },
  {
    author: "nb_demo_norway",
    reply_to: 12,
    raw: <<~MD
      Jumping in from **ESN Norway**! For Nordic NOs, domestic travel *before* you even leave the country is often half the cost (e.g. Trondheim or Bergen → Oslo). We should make sure the rules clearly state that **domestic feeder legs from the delegate's home university city** (not just the capital city) are eligible.
    MD
  },
  {
    author: "nb_demo_finland",
    reply_to: 27,
    raw: <<~MD
      [quote="nb_demo_norway, post:27, topic:29"]
      domestic feeder legs from the delegate's home university city (not just the capital city) are eligible.
      [/quote]

      Huge +1 from **ESN Finland**! A delegate coming from Oulu or Rovaniemi spends €90 on VR trains just reaching Helsinki Airport. If only capital-to-capital legs are budgeted, we unintentionally favour capital-city volunteers for National Board roles!
    MD
  },
  {
    author: "nb_demo_denmark",
    reply_to: 27,
    raw: <<~MD
      From **ESN Denmark**: we are lucky to have direct daytime & night trains down to Hamburg, Berlin, Amsterdam, and Prague! What stopped us taking the train last time was the **seat reservation + couchette supplement** rules. Making sleeper/couchette supplements explicitly eligible whenever a night train saves a hotel night is both greener *and* cheaper for ESN!
    MD
  },
  {
    author: "nb_demo_estonia",
    reply_to: 29,
    raw: <<~MD
      **ESN Estonia** loves the "night train saves a hotel night" logic! Until Rail Baltica is finished, Tallinn → Central Europe by rail takes 24+ hours, so we usually fly — but whenever a GA is in the Nordics or Baltics, the Tallinn–Helsinki ferry + train works brilliantly and deserves the Green Travel uplift.
    MD
  },
  {
    author: "nb_demo_latvia",
    reply_to: 30,
    raw: <<~MD
      Agreed from **ESN Latvia**! One financial detail we noticed in the 2022 rules: reimbursement happens strictly **after** the GA, sometimes 6–8 weeks later. For smaller NOs with modest bank balances (or individual student delegates fronting €350 on a debit card), waiting two months is genuinely tough. Could we explore a **50% pre-payment advance** once tickets are booked?
    MD
  },
  {
    author: "nb_demo_lithuania",
    reply_to: 31,
    raw: <<~MD
      **ESN Lithuania** strongly supports `@nb_demo_latvia`'s idea of a **50% pre-payment advance upon submission of paid booking invoices**! Students should never have to choose between paying their March rent and fronting a GA ticket for two months.
    MD
  },
  {
    author: "nb_demo_portugal",
    reply_to: 20,
    raw: <<~MD
      From **ESN Portugal**: Lisbon/Porto to Central Europe by rail currently involves 4 transfers and 28+ hours because Iberian high-speed links to France are still patchy. So we definitely support **both** a fair Green Travel incentive *and* a realistic **8-hour rail threshold** so NOs aren't penalised when rail infrastructure simply isn't there yet.
    MD
  },
  {
    author: "nb_demo_spain",
    reply_to: 33,
    raw: <<~MD
      **ESN Spain** +1 on the 8-hour threshold! From Barcelona or Madrid to Southern France/Italy, high-speed rail works great and we'll happily take it; to Poland or Finland, flying is the only viable option for students with Monday morning classes.
    MD
  },
  {
    author: "nb_demo_france",
    reply_to: 34,
    raw: <<~MD
      **ESN France** here! Since SNCF TGV/Intercités fares jump sharply in the final 3 weeks, opening **Travel Fund pre-approval slots at least 8 weeks before the GA** (instead of 4 weeks) would alone save ESN thousands of euros across all rail-connected NOs!
    MD
  },
  {
    author: "nb_demo_austria",
    reply_to: 35,
    raw: <<~MD
      **ESN Austria** seconds early pre-approval! ÖBB Sparschiene & Nightjet tickets booked 8–10 weeks out are €39–€69; booked 2 weeks out they are €190+. Earlier allocation = more delegates funded from the exact same budget! :train:
    MD
  },
  {
    author: "nb_demo_switzerland",
    reply_to: 36,
    raw: <<~MD
      From **ESN Switzerland**: also worth adding a quick note on **non-EUR currencies (CHF, PLN, CZK, HUF, SEK, NOK, GBP, etc.)** — let's specify a single transparent exchange-rate rule (e.g. actual bank card EUR charge screenshot OR ECB rate on booking date) so treasurers don't lose hours recalculating €1.40 differences!
    MD
  },
  {
    author: "nb_demo_czechia",
    reply_to: 37,
    raw: <<~MD
      As a Treasurer in **ESN Czech Republic**, YES PLEASE to the bank-charge EUR screenshot rule! Standardising that one detail aligns neatly with `Financial/Reimbursement rules.pdf` and cuts back-and-forth emails in half.
    MD
  },
  {
    author: "nb_demo_slovakia",
    reply_to: 38,
    raw: <<~MD
      **ESN Slovakia** agrees! And since Bratislava/Košice delegates frequently travel via Vienna or Budapest airports/stations, let's explicitly confirm that **cross-border hub departure legs** (e.g. Bratislava → Vienna Airport bus) are 100% eligible without needing special justification.
    MD
  },
  {
    author: "nb_demo_hungary",
    reply_to: 39,
    raw: <<~MD
      **ESN Hungary** +1! Cross-border hubs happen constantly in Central Europe (Slovakia via Vienna/Budapest, Luxembourg via Brussels/Frankfurt, Liechtenstein via Zurich). One clean sentence covers all of us!
    MD
  },

  # === ROUND 2: Balkan/Adriatic Voices + Live Compromise Simulation & Poll (16 posts) ===
  {
    author: "nb_demo_croatia",
    reply_to: 39,
    raw: <<~MD
      **ESN Croatia** checking in! In the Adriatic/Balkan region, international rail connections are still very limited, so **long-distance coaches (FlixBus / Arriva)** are actually our greenest realistic option for neighbouring GAs. Let's make sure the Green Travel uplift explicitly says **"rail, ferry, or long-distance coach"** — not just rail!
    MD
  },
  {
    author: "nb_demo_slovenia",
    reply_to: 41,
    raw: <<~MD
      [quote="nb_demo_croatia, post:41, topic:29"]
      Let's make sure the Green Travel uplift explicitly says **"rail, ferry, or long-distance coach"** — not just rail!
      [/quote]

      **ESN Slovenia** 100% agrees! A Ljubljana → Vienna or Ljubljana → Milan coach emits a fraction of a short-haul flight and costs €25. Calling it "Low-Emission Surface Travel (rail, ferry, coach, carpool)" is way more inclusive of Central/South-East Europe.
    MD
  },
  {
    author: "nb_demo_serbia",
    reply_to: 42,
    raw: <<~MD
      **ESN Serbia** +1 on "Low-Emission Surface Travel"! Also, we want to support `@nb_demo_latvia`'s **50% advance payment** proposal — for non-EU NOs whose annual national membership revenue is small, fronting €600+ for a 2-person GA delegation is a genuine barrier to full voting participation.
    MD
  },
  {
    author: "nb_demo_bosnia",
    reply_to: 43,
    raw: <<~MD
      **ESN Bosnia and Herzegovina** strongly echoes `@nb_demo_serbia`! Every time we attend a GA, our board members personally front the tickets and wait for post-GA bank wires (plus international SWIFT fees!). Allowing an **optional 50% advance** upon invoice upload + covering incoming SWIFT fees for non-SEPA NOs would be transformative.
    MD
  },
  {
    author: "nb_demo_mkd",
    reply_to: 44,
    raw: <<~MD
      **ESN North Macedonia** +1 on **non-SEPA bank transfer fees**! Losing €18–€25 on an incoming SWIFT wire out of a €250 reimbursement is painful — specifying `OUR` transfer charges (or using Wise/SEPA-equivalent rails where permitted by ESN AISBL accounting) solves that cleanly.
    MD
  },
  {
    author: "nb_demo_albania",
    reply_to: 45,
    raw: <<~MD
      **ESN Albania** joining the chorus on non-SEPA transfer fees and early allocation! Honestly, seeing 25+ NOs map out their exact regional constraints in one structured thread like this is *already* producing a better Travel Fund draft than 6 months of scattered emails ever did. :clap:
    MD
  },
  {
    author: "nb_demo_bulgaria",
    reply_to: 42,
    raw: <<~MD
      **ESN Bulgaria** here! Just to keep the budget math grounded while we add all these great improvements: if we raise caps for Tier 3 peripheral/island NOs *and* add a +25% green uplift, how do we make sure the total Travel Fund pot doesn't run dry mid-year?

      Could we ask `@nb_demo_netherlands` or `@nb_demo_czechia` to mock up a quick **3-tier cap simulation table** so we can see the financial impact?
    MD
  },
  {
    author: "nb_demo_romania",
    reply_to: 47,
    raw: <<~MD
      Good financial check, `@nb_demo_bulgaria`! From **ESN Romania**: one way to stay 100% budget-neutral is **booking-window discipline** — because early pre-approval (T-8 weeks) saves ~25–30% on average ticket prices, that savings directly funds the Tier 3 peripheral cap and the Green Travel uplift!
    MD
  },
  {
    author: "nb_demo_turkiye",
    reply_to: 48,
    raw: <<~MD
      **ESN Türkiye** agrees — and remember our visa-delay carve-out so non-Schengen NOs aren't penalised if embassy slots force a T-4 week booking! Combining early pre-approval for visa-free NOs + refundable-fare eligibility for visa-required NOs gives us the best of both worlds.
    MD
  },
  {
    author: "nb_demo_netherlands",
    reply_to: 47,
    raw: <<~MD
      Ask a Dutch Treasurer for a simulation table and you shall receive! :bar_chart:

      Here is a rough **budget-neutral 3-Tier Distance & Green Travel Model** based on 42 NOs (~18–22 Travel Fund applicants per GA):

      | Distance Band (One-Way) | Example NOs | Base Cap (Standard) | Green Surface Uplift (+25%) | Visa Refundable Buffer |
      | :--- | :--- | :---: | :---: | :---: |
      | **Tier 1 (< 800 km)** | Neighbouring / Central EU | €160 | **€200** *(rail/coach/ferry)* | +€40 if visa required |
      | **Tier 2 (800–1,800 km)** | Most continental NOs | €260 | **€325** *(incl. night-train couchette)* | +€50 if visa required |
      | **Tier 3 (> 1,800 km / Island)** | IS, CY, MT, AM, AZ, GE, PT, TR, UA | €380 | **€475** *(multi-leg rail+ferry)* | +€60 if visa required |

      *Estimated impact:* Moving 60% of bookings from T-3 weeks to T-8 weeks saves ~€55/delegate, which offsets the Tier 3 increase almost euro-for-euro!

      **Quick pulse check across NOs — how does this 3-Tier + Green Uplift compromise look?**

      [poll name=t29_three_tier_compromise type=regular public=true]
      * Support as drafted — ready to turn into a formal GA proposal!
      * Support with minor tweaks (e.g. adding 50% advance payment)
      * Needs a lower Tier 1 cap or stricter means-testing
      * Prefer keeping a single flat cap for simplicity
      [/poll]
    MD
  },
  {
    author: "nb_demo_belgium",
    reply_to: 50,
    raw: <<~MD
      This table is *chef's kiss*, `@nb_demo_netherlands`! :sparkles: **ESN Belgium** votes **Option 2 (Support + 50% advance payment for low-reserve NOs)**. Keeping Tier 1 lean (€160 base / €200 green) while protecting Tier 3 peripheral/island NOs is genuine European solidarity in action.
    MD
  },
  {
    author: "nb_demo_germany",
    reply_to: 50,
    raw: <<~MD
      **ESN Germany** also votes **Support with minor tweaks**! One tiny check: let's define the distance band using **straight-line capital/university-city distance to the GA host city** (computed automatically via a simple open-source distance table published in the OC call) so there is zero debate over which tier an NO falls into!
    MD
  },
  {
    author: "nb_demo_luxembourg",
    reply_to: 52,
    raw: <<~MD
      **ESN Luxembourg** loves publishing the exact Tier 1 / 2 / 3 lookup table *inside* the GA Registration Call! Total transparency before anyone even books a ticket.
    MD
  },
  {
    author: "nb_demo_liecht",
    reply_to: 53,
    raw: <<~MD
      **ESN Liechtenstein** +1! As one of the smallest NOs in the network, clear published tiers + the 50% advance option mean we know our exact budget exposure on Day 1.
    MD
  },
  {
    author: "nb_demo_italy",
    reply_to: 50,
    raw: <<~MD
      **ESN Italy** votes **Support**! Note that Italy is long north-to-south — a delegate from Palermo is ~900 km further from a Northern GA than a delegate from Milan! Using the **delegate's actual departure city** (as `@nb_demo_norway` and `@nb_demo_finland` suggested) rather than always measuring from Rome makes the distance bands genuinely fair.
    MD
  },
  {
    author: "nb_demo_poland",
    reply_to: 55,
    raw: <<~MD
      Agreed from **ESN Poland** — measuring from the delegate's home section city (verified via ESN Accounts) takes 10 seconds to check and treats Gdańsk, Kraków, and Warsaw equally!
    MD
  },

  # === ROUND 3: Procedural, Statutory & Financial Alignment with GA CT (14 posts) ===
  {
    author: "ga_administrator",
    reply_to: 50,
    raw: <<~MD
      Jumping in from the **GA Chairing Team** (`@ga_administrator`) with a quick procedural & governance cross-check! :clipboard:

      1. **Hierarchy Check:** The current `Travel Fund Rules - GA 2022.pdf` is a GA-enacted rulebook subordinate to `Statutes_ESN_July2026.pdf` and `Internal_Rules_ESN_July2026.pdf`, and must stay aligned with `Financial/Reimbursement rules.pdf` (receipt standards, pre-approval, and EUR conversion).
      2. **Timeline for Spring GA 2027:** To put a clean replacement text on the formal agenda, we recommend freezing this collaborative draft **at least 21 days before the statutory submission deadline** so the International Board Treasurer and Audit Commission can run a formal budget sustainability check.
      3. **50% Advance Clause:** Totally doable procedurally, provided the draft specifies a **clawback / refund rule** if a delegate cancels without force majeure after receiving an advance!
    MD
  },
  {
    author: "nb_demo_latvia",
    reply_to: 57,
    raw: <<~MD
      Great catch on the **cancellation / force majeure clause**, `@ga_administrator`! If a delegate receives a 50% advance and cancels for non-emergency reasons, the NO simply either transfers the ticket to a substitute delegate or returns the advance within 30 days. Clean and protects ESN's treasury!
    MD
  },
  {
    author: "nb_demo_sweden",
    reply_to: 57,
    raw: <<~MD
      Question for `@ga_secretary` or `@admin`: since the 2022 Travel Fund Rules predate the **July 2026 Statutes & Internal Rules**, are there any outdated body names or article cross-references in the 2022 PDF that we should clean up in the same proposal?
    MD
  },
  {
    author: "ga_secretary",
    reply_to: 59,
    raw: <<~MD
      Spot-on question, `@nb_demo_sweden`! I just cross-checked `Travel Fund Rules - GA 2022.pdf` against `Statutes_ESN_July2026.pdf` and `Internal_Rules_ESN_July2026.pdf`:

      [details="3 housekeeping updates needed to align 2022 wording with July 2026 governance"]
      1. Replace any legacy references to older statutory meeting names with **General Assembly (GA)** consistently.
      2. Align the reimbursement submission deadline (days post-GA) and proof-of-payment rules directly with `Financial/Reimbursement rules.pdf`.
      3. Explicitly cross-reference **Semi-Virtual / Online GA participation** (so NOs attending online obviously don't draw travel funds, freeing budget for in-person statutory meetings).
      [/details]

      Happy to help proofread the final clean redline alongside the Language Auditors!
    MD
  },
  {
    author: "nb_demo_greece",
    reply_to: 60,
    raw: <<~MD
      That collapsible checklist from `@ga_secretary` is *so* clean! Also worth adding a 1-line cross-reference to **Events Policy** sustainability principles so the Green Travel uplift is anchored directly in enacted ESN policy.
    MD
  },
  {
    author: "nb_demo_netherlands",
    reply_to: 60,
    raw: <<~MD
      Just updated my notes for the Wiki draft in Post #12 with all 6 consensus additions:
      - [x] 3-Tier Distance Bands measured from delegate's home section city
      - [x] +25% Low-Emission Surface Travel uplift (rail, ferry, coach, carpool + night-train couchettes)
      - [x] Visa-delay exception & refundable fare eligibility for non-Schengen NOs
      - [x] Optional 50% advance payment with clear force-majeure / substitute-delegate clause
      - [x] Non-SEPA SWIFT fee coverage & bank-statement EUR conversion rule
      - [x] Full housekeeping alignment with July 2026 Statutes, Internal Rules & Reimbursement Rules
    MD
  },
  {
    author: "nb_demo_ukraine",
    reply_to: 62,
    raw: <<~MD
      Thank you `@nb_demo_netherlands`! One tiny wording check on bullet 2: please make sure **multi-leg combined surface + air journeys** (e.g. mandatory overnight train to a neighbouring border airport before flying) are explicitly mentioned in Tier 3 so there is zero ambiguity for Ukraine and Moldova.
    MD
  },
  {
    author: "nb_demo_netherlands",
    reply_to: 63,
    raw: "Added explicitly under Tier 3 & Multi-Leg Journeys! Good catch, `@nb_demo_ukraine`."
  },
  {
    author: "nb_demo_iceland",
    reply_to: 62,
    raw: "Checking the Tier 3 wording for island NOs too — looks crystal clear! Having both island and >1,800 km NOs explicitly named removes any grey area."
  },
  {
    author: "nb_demo_georgia",
    reply_to: 62,
    raw: "Quick follow-up on my earlier question: did we decide to make **Schengen visa fees (€90)** eligible *within* the Tier 3 cap, or keep visa fees separate?"
  },
  {
    author: "nb_demo_belgium",
    reply_to: 66,
    raw: "I vote **eligible within the Tier 3 cap (or covered by the +€60 visa buffer)** — keeping it inside one unified cap makes accounting super simple for FICO & the IB Treasurer while still giving real relief to non-Schengen NOs!"
  },
  {
    author: "nb_demo_azerbaijan",
    reply_to: 67,
    raw: "That works great for **ESN Azerbaijan**! Counting visa fees + refundable-fare difference inside the +€60 visa buffer is fair, capped, and completely predictable for the annual budget."
  },
  {
    author: "nb_demo_armenia",
    reply_to: 68,
    raw: "**ESN Armenia** is very happy with that compromise too! Thank you everyone for listening so thoughtfully to non-Schengen realities. :handshake:"
  },
  {
    author: "admin",
    reply_to: 62,
    raw: <<~MD
      Stepping in as **GA Chair** (`@admin`) just to say how impressive this thread has been!

      In under 70 posts, **35+ National Organisations** from every corner of Europe have turned a 4-year-old 2022 rulebook into a budget-neutral, inclusive, sustainability-aligned draft — *months* before we even sit down in plenary. Imagine trying to negotiate 6 interlinked clauses like this over a flat mailing list!

      Next step: if you would like your NO listed as an official **co-sponsor** of the Spring GA 2027 Travel Fund Rules Update proposal, drop a quick confirmation below so `@ga_secretary` can log the co-sponsor list!
    MD
  },

  # === ROUND 4: Regional Co-Sponsor Sign-On & Wrap-Up (12 posts) ===
  {
    author: "nb_demo_belgium",
    reply_to: 70,
    raw: "**ESN Belgium** officially confirms co-sponsorship! Ready to help present the summary table at Spring GA 2027."
  },
  {
    author: "nb_demo_netherlands",
    reply_to: 70,
    raw: "**ESN The Netherlands** officially co-sponsors — I will also send the budget simulation sheet straight to the IB Treasurer and Audit Commission this week for early verification."
  },
  {
    author: "nb_demo_iceland",
    reply_to: 70,
    raw: "**ESN Iceland** proudly co-sponsors on behalf of the island & peripheral NOs! :iceland:"
  },
  {
    author: "nb_demo_cyprus",
    reply_to: 70,
    raw: "**ESN Cyprus** confirms co-sponsorship — delighted to see island realities reflected fairly!"
  },
  {
    author: "nb_demo_croatia",
    reply_to: 70,
    raw: "**ESN Croatia** confirms co-sponsorship! Huge thanks for including low-emission coaches alongside rail."
  },
  {
    author: "nb_demo_ukraine",
    reply_to: 70,
    raw: "**ESN Ukraine** confirms co-sponsorship — thank you all for the genuine solidarity on multi-leg cross-border travel. :blue_heart::yellow_heart:"
  },
  {
    author: "nb_demo_norway",
    reply_to: 70,
    raw: "**ESN Norway** & the Nordic-Baltic crew are in — confirming co-sponsorship!"
  },
  {
    author: "nb_demo_spain",
    reply_to: 70,
    raw: "**ESN Spain** confirms co-sponsorship — looking forward to a smooth, fast vote in plenary!"
  },
  {
    author: "nb_demo_germany",
    reply_to: 70,
    raw: "**ESN Germany** confirms co-sponsorship! Let's also attach a 1-page Plain-Language Executive Summary at the top of the final submission."
  },
  {
    author: "nb_demo_serbia",
    reply_to: 70,
    raw: "**ESN Serbia** confirms co-sponsorship — the 50% advance + non-SEPA SWIFT fee fix will make a massive difference for our delegation."
  },
  {
    author: "nb_demo_georgia",
    reply_to: 70,
    raw: "**ESN Georgia** confirms co-sponsorship! First time a Travel Fund proposal has felt co-built with the Caucasus NOs from Day 1."
  },
  {
    author: "ga_secretary",
    reply_to: 70,
    raw: <<~MD
      Logged **11 formal NO co-sponsors** so far (Belgium, The Netherlands, Iceland, Cyprus, Croatia, Ukraine, Norway, Spain, Germany, Serbia, Georgia) — and the thread remains open for additional NOs to add their support before the formal submission window!

      *Tip for latecomers reading this 80+ post mega-thread:* Click **"Summarize This Topic"** under Post #1 or use the **Timeline Scrubber** on the right to jump straight to the 3-Tier Simulation Table (Post #50), the GA CT Alignment Checklist (Post #60), or the Co-Sponsor List (Post #70)! :sparkles:
    MD
  }
]

puts "=== Expanding Topic ##{topic.id} (#{topic.title}) ==="
RateLimiter.disable
begin
  created_posts = []
  replies.each do |r|
    p = add_megathread_reply(topic, author_username: r[:author], raw: r[:raw], reply_to: r[:reply_to])
    created_posts << p
  end

  # Add realistic likes on key milestone posts so Discourse's "Summarize This Topic" works nicely!
  likers = %w[
    nb_demo_belgium nb_demo_germany nb_demo_spain nb_demo_poland nb_demo_netherlands
    nb_demo_italy nb_demo_sweden nb_demo_greece nb_demo_france nb_demo_portugal
    nb_demo_iceland nb_demo_ukraine nb_demo_croatia nb_demo_serbia nb_demo_georgia
  ]
  key_post_nums = [17, 20, 22, 25, 31, 41, 50, 57, 60, 62, 70, 82]
  key_post_nums.each do |pnum|
    post = topic.posts.find_by(post_number: pnum)
    next unless post
    likers.sample(5).each do |uname|
      liker = u(uname)
      next if liker.id == post.user_id
      next if PostAction.exists?(user_id: liker.id, post_id: post.id, post_action_type_id: PostActionType.types[:like])
      PostActionCreator.like(liker, post) rescue nil
    end
  end

  topic.reload
  puts "\n=== Mega-Thread Complete ==="
  puts "Topic ##{topic.id} posts_count: #{topic.posts_count} (~#{(topic.posts_count / 20.0).ceil} Discourse pages @ 20 posts/page)"
  puts "Unique participants on ##{topic.id}: #{topic.posts.where(deleted_at: nil).distinct.count(:user_id)}"
  puts "\n=== Overall Forum Totals ==="
  puts "Active users:   #{User.where('id > 0').count}"
  puts "Regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
  puts "Regular posts:  #{Post.joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }, deleted_at: nil, post_type: Post.types[:regular]).count}"
  puts "Polls:          #{Poll.count}"
  puts "Wikis:          #{Post.where(wiki: true, deleted_at: nil).count}"
ensure
  RateLimiter.enable
end
