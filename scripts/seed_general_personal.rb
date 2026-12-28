# frozen_string_literal: true
# Seed warm, personal, ESN-life threads in the General category (slug: "general")
# Opens General to all logged-in ESN members (trust_level_0) while keeping all GA
# and ESN Community categories strictly isolated.

def u(username)
  User.find_by!(username: username)
end

general = Category.find_by!(slug: "general")
general.update!(
  description: "The ESN watercooler: introductions, personal Erasmus stories, city hidden gems, exam-week encouragement, travel tales, and everyday volunteer life across Europe."
)

# Grant Full access to trust_level_0 (all logged-in ESN members) + ga_chairing_team
tl0 = Group.find(Group::AUTO_GROUPS[:trust_level_0])
ga_ct = Group.find_by!(name: "ga_chairing_team")
general.set_permissions(ga_ct.name => :full, tl0.name => :full)
general.save!
puts "Updated General category (#{general.id}) permissions: ga_chairing_team(Full), trust_level_0(Full)"

def create_general_thread(author:, title:, body:, wiki: false, replies: [])
  existing = Topic.find_by(title: title, deleted_at: nil)
  if existing
    puts "  [skip] #{title} (##{existing.id})"
    return existing
  end

  general = Category.find_by!(slug: "general")
  creator = PostCreator.new(
    u(author),
    title: title,
    raw: body,
    category: general.id,
    skip_validations: false
  )
  post = creator.create
  unless post && post.persisted?
    raise "Failed topic '#{title}' as @#{author}: #{creator.errors.full_messages.join(', ')}"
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

  puts "  [+] ##{topic.id} [general]#{wiki ? ' [WIKI]' : ''} (#{1 + replies.size} posts) #{title}"
  topic
end

threads = [
  {
    author: "admin",
    title: "Introduce Yourself! Who Are You, What's Your ESN Story & One Fun Fact?",
    body: <<~MD,
      Welcome to **General** — our relaxed, all-network lounge! :wave:

      Whether you are a brand-new local volunteer, a National Representative preparing for your first GA, a Community Manager, or a veteran who still owns an ESN hoodie from 2019, drop a quick hello below:

      - **Name / City / ESN role**
      - **How you first stumbled into ESN**
      - **One completely non-ESN fun fact about you**

      I will go first: GA Chairing Team here, fueled mostly by strong filter coffee and colour-coded Rules of Procedure tabs. Fun fact: I can fold a fitted bedsheet neatly on the first try (pure witchcraft, I know). Your turn!
    MD
    replies: [
      { author: "ib_president", body: "Hi everyone! Elena here from the International Board. I joined my local section purely because a friend promised there was free lasagna at the onboarding meeting — four years later, still here! Fun fact: I collect weird fridge magnets from every train station I transfer through." },
      { author: "local_comm_madrid", body: "¡Hola! Lucía from ESN Madrid (Education Coordinator). Came back from my Erasmus in Ghent with massive post-Erasmus depression and signed up to volunteer 48 hours after landing. Fun fact: I have watched the extended *Lord of the Rings* trilogy in one sitting twice." },
      { author: "nb_demo_iceland", body: "Halló! Jón from ESN Iceland (Treasurer). Joined because nobody else wanted to touch the Excel sheet — turns out I genuinely love spreadsheets! Fun fact: I have swum in geothermal pools in a literal snowstorm more times than I can count." },
      { author: "local_it_reykjavik", body: "Sigrún from ESN Reykjavík (IT Community)! Got pulled in when our section website crashed the night before Welcome Week. Fun fact: I bake sourdough bread every Sunday and name my starters after HTTP status codes (currently on *418 I'm a Teapot*)." },
      { author: "ac_main_auditor", body: "Hello all! Clara from the Audit Commission. Promise we are much friendlier in real life than our spreadsheets look! Fun fact: I play cello in an amateur student orchestra." },
      { author: "local_ta_lisbon", body: "Olá! Beatriz from ESN Lisboa (T&A). Started as a Buddy for a Polish student who is now one of my best friends for life. Fun fact: I can recite all 28 stops of Lisbon's Tram 28 in order." },
      { author: "nb_demo_turkiye", body: "Merhaba everyone! Elif from ESN Türkiye. Joined during my second year of engineering and somehow ended up falling in love with international youth policy. Fun fact: I can make proper Turkish coffee on a tiny camping stove during mountain hikes!" }
    ]
  },
  {
    author: "local_comm_utrecht",
    title: "What Was the Very First Erasmus or ESN Moment That Hooked You Forever?",
    body: <<~MD,
      I was feeling a bit nostalgic while sorting old section photos today. Everyone has that *one* specific moment — a chaotic train ride, a random kitchen conversation at 1 AM, a Welcome Week laugh — where ESN stopped being "a student club" and started feeling like family.

      **What was yours?** :blue_heart:
    MD
    replies: [
      { author: "nb_demo_greece", body: "My first Welcome Week in Athens: a shy student from Finland had lost his suitcase at the airport and showed up to our city tour in the exact same hoodie he flew in. Within 20 minutes, three volunteers had lent him a t-shirt, helped him call the airline, and got him a gyro. Watching his whole face light up hooked me for life." },
      { author: "local_bfc_prague", body: "An impromptu 14-country potluck in a tiny Prague dorm kitchen where we only had two working stove burners and one wooden spoon. Somehow we fed 30 people and stayed talking until the morning tram started running!" },
      { author: "ab_main_arbitrator", body: "My first International Dinner as an exchange student — sitting between someone from Lithuania and someone from Portugal and realising we all grew up watching the exact same dubbed cartoons!" },
      { author: "nb_demo_ukraine", body: "The week after I joined ESN Ukraine, seeing volunteers from five different countries immediately jump on a call to help our students find emergency housing and study grants. That solidarity is something I will never forget." },
      { author: "local_comms_porto", body: "Watching 80 strangers walk onto a sunset viewpoint in Porto on Day 1 of Welcome Week and leave three hours later already planning a weekend trip together. Never gets old!" }
    ]
  },
  {
    author: "nb_demo_netherlands",
    title: "ESN Comfort Food & Snack Showdown: What Must Everyone Try in Your Country?",
    body: <<~MD,
      Look, I know I am biased because stroopwafels are objectively top-tier (especially warmed over a hot mug of tea :tea:), **but** one of the best perks of ESN is discovering snacks from 40+ countries during Eurodinners and GA coffee breaks.

      **Which legendary ESN snack category wins the crown?**

      [poll name=general_snack_crown type=regular public=true]
      * Sweet pastries (stroopwafels, pastel de nata, kanelbullar, trdelník)
      * Savoury street food (pierogi, banitsa, pastizzi, arancini, khachapuri)
      * Cheese & bread traditions (fondue, halloumi, smørrebrød)
      * Coffee & tea rituals (fika, espresso, Turkish tea, mate)
      [/poll]

      Defend your country's undisputed champion below!
    MD
    replies: [
      { author: "nb_demo_portugal", body: "With maximum diplomatic respect to stroopwafels, a warm **pastel de nata** fresh out of the oven with cinnamon wins every single GA vote by a two-thirds qualified majority! :pie:" },
      { author: "nb_demo_georgia", body: "Have you ever tried **Adjarian khachapuri** (boat-shaped bread filled with melted cheese and butter) after a 6-hour plenary? Instant quorum restoration." },
      { author: "nb_demo_poland", body: "Pierogi ruskie with crispy onions — portable, comforting, and universally beloved at every International Dinner since 1989!" },
      { author: "nb_demo_malta", body: "Do not sleep on **Maltese pastizzi** (ricotta or mushy pea flaky pastries for €0.60)! Best post-event snack on the planet." },
      { author: "nb_demo_sweden", body: "Look, you can debate the pastry, but **fika** is a whole *philosophy* — cinnamon bun + filter coffee + mandatory 20-minute pause to actually talk to humans. Sweden rests its case." }
    ]
  },
  {
    author: "local_comms_milan",
    title: "Show Us Your Study / ESN Desk Setup (And Count the Coffee Mugs Right Now)",
    body: <<~MD,
      Be brutally honest: how many half-empty mugs, sticky notes, and mysterious USB cables are currently living on your desk while you juggle university assignments and ESN tasks? :coffee:

      My current tally in Milan:
      - 1 espresso cup (empty)
      - 1 giant water bottle (actually hydrated today!)
      - 4 sticky notes with hex codes (`#2e3192` written three times for some reason)
      - 1 camera battery charging since Tuesday

      Confess your desk state below!
    MD
    replies: [
      { author: "sir_pixelot", body: "Two mechanical keyboards (don't ask), three mugs of questionable vintage, a rubber duck wearing an ESN lanyard for debugging OAuth callbacks, and 47 open browser tabs." },
      { author: "nb_demo_germany", body: "Shockingly tidy right now — literally just my laptop, a German-engineered planner, and one tea mug. Ask me again 48 hours before our National Platform and it will look like a paper explosion." },
      { author: "local_bfc_munich", body: "One calculator, a stack of 23 event receipts held together by a binder clip, and half a pretzel. Peak Local Treasurer energy." },
      { author: "cm_comms", body: "Two monitors, a Pantone swatch book, three lip balms, and a plant named *Helvetica* that is miraculously still alive!" }
    ]
  },
  {
    author: "local_ta_cork",
    title: "Wiki: The Ultimate ESN Road-Trip & Night-Train Playlist (Add Your Country's Banger!)",
    wiki: true,
    body: <<~MD,
      Nothing bonds a 50-person ESN bus or a 9-hour night train to the GA faster than a shared playlist with **one iconic feel-good track from every ESN country**! :musical_note:

      This first post is a **collaborative Wiki** — hit Edit and drop your country's ultimate sing-along or road-trip anthem into the table!

      | Country | Song & Artist | Vibe / When to Play It | Added By |
      | :--- | :--- | :--- | :--- |
      | **Ireland** | *Galway Girl* — Sharon Shannon & Mundy | Instant bus sing-along | `@local_ta_cork` |
      | **Italy** | *Sarà perché ti amo* — Ricchi e Poveri | Peak Eurodinner energy | `@nb_demo_italy` |
      | **Sweden** | *Gimme! Gimme! Gimme!* — ABBA | Universal dance-floor unifier | `@nb_demo_sweden` |
      | **Spain** | *La Bicicleta* — Carlos Vives & Shakira | Sunny coastal trip | `@local_ta_seville` |

      Edit the table or drop your nomination in the replies!
    MD
    replies: [
      { author: "nb_demo_belgium", body: "Added **Stromae — *Alors on danse*** for Belgium! Literally impossible for an Erasmus crowd not to sing the chorus." },
      { author: "nb_demo_romania", body: "Romania nominates **O-Zone — *Dragostea Din Tei***! Admit it, you already started humming *Ma-ia-hii* just reading this." },
      { author: "nb_demo_finland", body: "Finland submits **Käärijä — *Cha Cha Cha*** — guaranteed to wake up any sleepy bus at 07:00 AM!" },
      { author: "local_hrn_belgrade", body: "Added **Konstrakta — *In Corpore Sano*** for Serbia (plus mandatory hand-washing choreography)!" }
    ]
  },
  {
    author: "ga_secretary",
    title: "Wholesome Unpopular ESN Opinions — Drop Yours Without Fear!",
    body: <<~MD,
      Let's keep it 100% lighthearted and friendly: what is your **mildly spicy, totally harmless unpopular opinion** about ESN life?

      I'll start: **I genuinely prefer a crisp 45-minute Sunday morning coffee debrief over a 3 AM club afterparty.** *(There, I said it!)* :hot_beverage:
    MD
    replies: [
      { author: "nb_demo_netherlands", body: "Formatting a clean budget spreadsheet with conditional formatting is *relaxing*, actually. Don't knock it till you try it!" },
      { author: "local_edu_helsinki", body: "Icebreakers that last longer than 8 minutes should require a two-thirds statutory majority to extend!" },
      { author: "baroness_gavelina", body: "Reading the Internal Rules on a rainy Sunday with a cup of Earl Grey is legitimately fun. *(Okay, maybe that one is just me...)*" },
      { author: "local_comms_antwerp", body: "A 10-second slightly wobbly phone clip filmed by a laughing volunteer beats a €500 over-edited aftermovie every single time." },
      { author: "nb_demo_spain", body: "Dinner at 18:00 during Northern European events is actually *late lunch*, and I refuse to pretend otherwise! :joy:" }
    ]
  },
  {
    author: "local_edu_ghent",
    title: "Visiting Your City Soon? Drop One Non-Touristy Hidden Gem for Fellow ESNers!",
    body: <<~MD,
      Whenever I travel around Europe to visit ESN friends, the best part is always skipping the top-3 TripAdvisor traps and seeing the **local student spot** everyone actually hangs out at.

      My pick for **Ghent**: grab a warm waffle or fries and sit along the **Portus Ganda** water stairs at sunset instead of the super-crowded Graslei — same medieval view, zero elbowing for space!

      **What is your city's secret student gem?** :world_map:
    MD
    replies: [
      { author: "local_bfc_ljubljana", body: "**Ljubljana:** Skip the castle funicular — walk up the shaded forest path from the Old Town in 12 minutes, then grab a €2 burek by the river at Trnovska plaža!" },
      { author: "local_hrn_brno", body: "**Brno:** Take a sunset picnic up to **Špilberk Park** or grab specialty coffee at one of our hidden courtyard cafés (Brno secretly has the best coffee-per-capita scene in Central Europe!)." },
      { author: "local_ta_seville", body: "**Seville:** Cross the bridge to **Triana** right before golden hour and walk down Calle Betis — way cheaper tapas, real local vibe, and the best view of Torre del Oro across the river." },
      { author: "local_edu_thess", body: "**Thessaloniki:** Walk up to **Ano Poli (Upper Town)** around 19:00 for panoramic views over the Thermaic Gulf, then grab fresh bougatsa on your way back down!" },
      { author: "local_it_vilnius", body: "**Vilnius:** Wander into **Užupis** (the tiny self-declared 'Republic' of artists with its own hilarious constitution printed on plaques in 30+ languages — including the right to be happy and the right for a dog to be a dog!)." }
    ]
  },
  {
    author: "cm_hrn",
    title: "How Did You End Up in Your Current ESN Role? (Be Honest!)",
    body: <<~MD,
      Nobody wakes up on Day 1 of university thinking *"Yes, my destiny is to become National Representative or Local Treasurer."* Yet here we all are!

      **How did you actually end up in your current ESN role?**

      [poll name=general_how_joined type=regular public=true]
      * Carefully planned & dreamed about this exact role
      * A friend said "just come to one meeting, there's free pizza"
      * Someone stepped down and I said "sure, how hard can it be?"
      * Post-Erasmus nostalgia hit me like a freight train
      * I fixed one tiny thing (logo/website/spreadsheet) and got elected a week later
      [/poll]

      Tell us the origin story! :laughing:
    MD
    replies: [
      { author: "local_it_bucharest", body: "Option 5 to the letter! I fixed one broken CSS margin on our Welcome Week page in October and by May I was holding all the DNS keys and running the section servers." },
      { author: "nb_demo_ireland", body: "100% Option 4 — got back from my Erasmus in Spain, missed international friends so much that I joined ESN Cork the very next Monday, and two years later landed on the National Board!" },
      { author: "ib_treasurer", body: "Option 3! Said *'Sure, I can help sort the event receipts for one semester'* — four years later I'm presenting the entire ESN International annual budget!" },
      { author: "local_ta_vienna", body: "Option 2! Came for free pizza at a Tuesday recruitment night, stayed because the people were genuinely the warmest humans on campus." }
    ]
  },
  {
    author: "local_edu_leuven",
    title: "Exam & Thesis Check-In: What Are You Studying & How Are You Holding Up?",
    body: <<~MD,
      Sending a massive hug to everyone currently juggling exams, thesis deadlines, or lab reports alongside ESN volunteering! :books::sparkles:

      Drop what you are studying/working on this week and **one small win** you are proud of — even if that win is just *"opened the Word document and wrote the title"*!

      Me: Master's in European Studies, finally finished coding my 14 interview transcripts today (celebrating with a very large bowl of pasta).
    MD
    replies: [
      { author: "local_hrn_zurich", body: "Studying Biomedical Engineering — survived a 3-hour statistics exam this morning and rewarding myself with an afternoon walk by the lake and zero screens until tonight!" },
      { author: "nb_demo_slovakia", body: "Writing my Finance bachelor's thesis on NGO sustainability — wrote 1,200 words today without checking Telegram once! Huge win!" },
      { author: "local_comms_warsaw", body: "Media & Journalism — submitted my final documentary edit 2 hours *before* the deadline (a personal record!). You've all got this! :muscle:" },
      { author: "ss_edu_cm", body: "Cheering every single one of you on! Remember: **exams come first**, ESN will still be right here waiting for you when you finish!" }
    ]
  },
  {
    author: "nb_demo_france",
    title: "Best Language-Barrier Blooper or False-Friend Moment From Your Exchange?",
    body: <<~MD,
      Part of the magic of living in another language is confidently saying something completely wrong to a bakery cashier and only realising 10 minutes later. :sweat_smile:

      Mine: During my Erasmus in Spain, I proudly told my flatmates' grandmother I was *"muy embarazada"* (trying to say *"embarrassed"* — which actually means *"very pregnant"*). The entire dinner table gasped before bursting into tears of laughter!

      **What is your all-time favourite language blooper?**
    MD
    replies: [
      { author: "nb_demo_austria", body: "In Italy I tried to order a *'panino con prosciutto'* at a bustling café and somehow asked for a *'bambino con prosciutto'*... the barista did not even blink and laughed for five minutes straight!" },
      { author: "local_edu_tallinn", body: "In Finland I mixed up *'kissa'* (cat) and *'kisa'* (competition) and enthusiastically told my Buddy I was entering a local cat at the weekend!" },
      { author: "nb_demo_uk", body: "In Germany I confidently told my landlord *'Ich bin heiß'* (meaning 'I am hot/attractive') instead of *'Mir ist heiß'* (I feel warm) on a 34°C July afternoon. Still haunts me!" },
      { author: "local_ta_debrecen", body: "Trying to pronounce Hungarian *'egészségedre'* (cheers!) on Night 1 — my Spanish buddy accidentally invented four completely new words and the whole pub applauded anyway!" }
    ]
  },
  {
    author: "nb_demo_croatia",
    title: "Night Trains vs Budget Flights vs 14-Hour FlixBus: Wildest ESN Travel Story?",
    body: <<~MD,
      If you have ever travelled to a GA, Regional Platform, or Erasmus trip on a student budget, you have at least one slightly chaotic transit story that somehow became a core memory. :train::bus:

      **What is your preferred way to travel across Europe for ESN events?**

      [poll name=general_travel_mode type=regular public=true]
      * Daytime scenic train (window seat + playlist)
      * Night train (sleep in Zagreb, wake up in Zurich!)
      * Budget flight (when geography leaves no choice)
      * Overnight FlixBus (chaotic neutral student classic)
      [/poll]

      Share your wildest ESN journey below!
    MD
    replies: [
      { author: "nb_demo_czechia", body: "Took a 12-hour night train from Prague to a Regional Platform where our carriage heating got stuck at 29°C — six delegates from 4 NOs ended up sitting in the corridor playing Uno in t-shirts until 3 AM. Honestly 10/10 trip!" },
      { author: "nb_demo_norway", body: "Had a 4-hour layover in Copenhagen where we accidentally bumped into *three* other ESN delegations wearing their blue lanyards — turned Gate B12 into an impromptu pre-GA caucus!" },
      { author: "local_bfc_coimbra", body: "A 15-hour overnight FlixBus from Coimbra to Madrid where the driver played 90s Eurodance at 06:00 AM as a wake-up call. Unforgettable." },
      { author: "nb_demo_switzerland", body: "Nothing beats the **Nightjet sleeper train** — waking up with coffee in the Alps and walking straight out into the city centre with zero airport security queues!" }
    ]
  },
  {
    author: "local_hrn_aarhus",
    title: "Pets of ESN Appreciation Thread: Meet Our Unofficial Section Mascots!",
    body: <<~MD,
      Whenever someone's cat walks across their keyboard during a late-night ESN Zoom call, morale immediately jumps by 300%. :cat::dog:

      Drop the name, species, and unofficial "ESN title" of your pet (or your campus's famous resident cat)!

      In Aarhus, our campus library has a chunky orange tabby named **Professor Whiskers** who sleeps exclusively on Erasmus students' backpacks — unofficial *Honorary Vice President for Naps*.
    MD
    replies: [
      { author: "local_comms_tampere", body: "My rescue greyhound **Koda** — *Chief Morale Officer*, specialises in dramatically sighing whenever a board meeting runs past 20:30 (honestly better timekeeping than any timer!)." },
      { author: "nb_demo_cyprus", body: "In Cyprus literally every university courtyard has at least 6 resident cats who attend all our outdoor Buddy meetups — our students call them the **ESN Cat-mittee**!" },
      { author: "ib_comms", body: "My flatmate's golden retriever **Biscuit** has accidentally 'approved' three Instagram drafts by booping the trackpad during Comms calls." },
      { author: "local_it_split", body: "Our local section office balcony is visited daily by a very polite seagull we named **404** because he vanishes the second anyone tries to take his photo." }
    ]
  },
  {
    author: "ss_fico_chair",
    title: "What's One Skill You Learned in ESN That Actually Landed You a Job or Internship?",
    body: <<~MD,
      Sometimes family or friends ask *"Wait, you spend 8 hours a week volunteering for free?!"* — and then you walk into a job interview and realise **half your best real-world examples come straight from ESN**!

      For me: managing a €40k student association budget, negotiating contracts with hotels, and presenting financial reports to 100 critical delegates literally got me my first graduate consulting offer.

      **What ESN skill surprised you by paying off in your career or studies?** :star2:
    MD
    replies: [
      { author: "nb_demo_estonia", body: "Facilitating tough consensus discussions across 20 nationalities! In my tech PM interview they asked how I handle conflicting stakeholders — I described mediating a GA amendment debate and got the offer the next day." },
      { author: "local_comms_cologne", body: "Building a whole brand-compliant design system & accessibility workflow in ESN Köln became my entire UX/Visual Design portfolio!" },
      { author: "local_it_ankara", body: "Deploying Docker services, debugging OAuth, and writing handover docs for volunteers who aren't engineers — recruiters *loved* seeing real production ownership instead of just toy class assignments." },
      { author: "nb_demo_latvia", body: "Crisis calmness! Once you have calmly rerouted 60 Erasmus students during a sudden snowstorm, a normal office deadline never stresses you out again." }
    ]
  },
  {
    author: "cm_ta",
    title: "Weekend Wind-Down: What Do You Do Outside ESN & University to Recharge?",
    body: <<~MD,
      Friendly reminder that you are a whole human being outside your ESN role and your degree! :sun_with_face:

      **What is your go-to non-ESN weekend recharge activity?**

      [poll name=general_recharge type=multiple min=1 max=2 public=true]
      * Outdoors (hiking, running, cycling, swimming)
      * Creative hobbies (cooking, baking, music, photography, crafts)
      * Gaming, movies, or binge-reading a great book
      * Long uninterrupted naps & zero calendar events
      [/poll]

      Tell us what you're up to this weekend!
    MD
    replies: [
      { author: "nb_demo_slovenia", body: "Early Saturday morning hike around Lake Bohinj followed by a ridiculously long afternoon nap — total brain reset!" },
      { author: "local_edu_bordeaux", body: "Trying to perfect homemade canelés and playing cozy co-op board games with my flatmates (phones strictly in another room!)." },
      { author: "ga_administrator", body: "Bouldering gym on Saturday morning + reading sci-fi novels with zero notifications on Sunday!" },
      { author: "local_bfc_gdansk", body: "Long windy walks along the Baltic beach with a thermos of tea and an audiobook — clears the head in 20 minutes flat." }
    ]
  }
]

puts "=== Seeding #{threads.size} Personal Threads in General ==="
RateLimiter.disable
begin
  threads.each { |t| create_general_thread(**t) }

  # Spot-check permissions: local_it_reykjavik sees General + community-it, still NOT community-bfc or ga-proposals
  it_user = u("local_it_reykjavik")
  g = Guardian.new(it_user)
  puts "\n=== Permission Spot-Check (@local_it_reykjavik) ==="
  puts "  Can see general?       #{g.can_see?(Category.find_by!(slug: 'general'))} (expected: true)"
  puts "  Can see community-it?  #{g.can_see?(Category.find_by!(slug: 'community-it'))} (expected: true)"
  puts "  Can see community-bfc? #{g.can_see?(Category.find_by!(slug: 'community-bfc'))} (expected: false)"
  puts "  Can see ga-proposals?  #{g.can_see?(Category.find_by!(slug: 'ga-proposals'))} (expected: false)"

  gen_topics = Topic.where(category_id: general.id, deleted_at: nil, archetype: "regular").count
  gen_posts = Post.joins(:topic).where(topics: { category_id: general.id, deleted_at: nil, archetype: "regular" }, deleted_at: nil, post_type: Post.types[:regular]).count
  puts "\n=== General Category Totals ==="
  puts "  General topics: #{gen_topics}"
  puts "  General posts:  #{gen_posts}"
  puts "\n=== Overall Forum Totals ==="
  puts "  Active users:   #{User.where('id > 0').count}"
  puts "  Regular topics: #{Topic.where(deleted_at: nil, archetype: 'regular').count}"
  puts "  Regular posts:  #{Post.joins(:topic).where(topics: { deleted_at: nil, archetype: 'regular' }, deleted_at: nil, post_type: Post.types[:regular]).count}"
  puts "  Polls:          #{Poll.count}"
  puts "  Wikis:          #{Post.where(wiki: true, deleted_at: nil).count}"
ensure
  RateLimiter.enable
end
