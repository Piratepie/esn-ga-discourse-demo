# frozen_string_literal: true
# Seed rich Discourse Chat DM channels (1-on-1 & multi-person), Category Chat channels
# (inheriting strict category permissions), and formal Private Messages (including GA CT group inbox).

def u(username)
  @users ||= {}
  @users[username] ||= User.find_by!(username: username)
end

def cat(slug)
  Category.find_by!(slug: slug)
end

admin = u("admin")

# Ensure Chat & DMs are enabled for all logged-in ESN members and GA CT group inbox is messageable
SiteSetting.chat_enabled = true
Group.refresh_automatic_group!(:staff)
Group.refresh_automatic_group!(:moderators)
ga_ct = Group.find_by!(name: "ga_chairing_team")
ga_ct.update!(messageable_level: Group::ALIAS_LEVELS[:everyone])

def send_chat(channel, sender_username, text, reply_to_id: nil)
  sender = u(sender_username)
  # Ensure user is following/member of category channel if needed
  membership = channel.membership_for(sender)
  if membership.nil?
    channel.add(sender)
  elsif !membership.following?
    membership.update!(following: true)
  end

  # Simple idempotency check
  sig = text.strip[0, 40]
  existing = channel.chat_messages.where(user_id: sender.id, deleted_at: nil).find { |m| m.message.strip.start_with?(sig) }
  return existing if existing

  params = { chat_channel_id: channel.id, message: text }
  params[:in_reply_to_id] = reply_to_id if reply_to_id

  res = Chat::CreateMessage.call(
    guardian: Guardian.new(sender),
    params: params,
    options: { process_inline: true }
  )
  unless res.success?
    raise "Chat message failed in channel ##{channel.id} as @#{sender_username}: #{res.inspect_steps}"
  end
  res.message_instance
end

def ensure_dm_channel(creator_username:, targets:, name: nil)
  creator = u(creator_username)
  params = { target_usernames: targets, upsert: true }
  params[:name] = name if name
  res = Chat::CreateDirectMessageChannel.call(
    guardian: Guardian.new(creator),
    params: params
  )
  unless res.success?
    raise "DM channel creation failed (#{targets.join(',')}): #{res.inspect_steps}"
  end
  res.channel
end

def ensure_cat_channel(category_slug:, name:, description:, slug:)
  c = cat(category_slug)
  existing = Chat::CategoryChannel.find_by(chatable: c)
  if existing
    puts "  [existing] Category chat channel ##{existing.id}: #{existing.name}"
    return existing
  end
  res = Chat::CreateCategoryChannel.call(
    guardian: Guardian.new(u("admin")),
    params: {
      name: name,
      description: description,
      slug: slug,
      category_id: c.id,
      threading_enabled: true,
      auto_join_users: true
    }
  )
  unless res.success?
    raise "Category channel failed for #{category_slug}: #{res.inspect_steps}"
  end
  puts "  [+] Created Category chat channel ##{res.channel.id}: #{res.channel.name}"
  res.channel
end

def ensure_pm(author_username:, title:, raw:, target_usernames: nil, target_group_names: nil, replies: [])
  existing = Topic.find_by(title: title, archetype: Archetype.private_message, deleted_at: nil)
  if existing
    puts "  [skip] PM already exists: #{title} (##{existing.id})"
    return existing
  end

  opts = {
    title: title,
    raw: raw,
    archetype: Archetype.private_message,
    skip_validations: false
  }
  opts[:target_usernames] = target_usernames if target_usernames
  opts[:target_group_names] = target_group_names if target_group_names

  pc = PostCreator.new(u(author_username), opts)
  post = pc.create
  unless post && post.persisted?
    raise "PM '#{title}' failed: #{pc.errors.full_messages.join(', ')}"
  end
  topic = post.topic

  replies.each do |r|
    rc = PostCreator.new(u(r[:author]), topic_id: topic.id, raw: r[:body], skip_validations: false)
    rp = rc.create
    raise "PM reply failed on ##{topic.id}: #{rc.errors.full_messages.join(', ')}" unless rp && rp.persisted?
  end

  puts "  [+] PM ##{topic.id} (#{1 + replies.size} msgs): #{title}"
  topic
end

RateLimiter.disable
begin
  puts "=== 1. Seeding Real-Time Chat DM Channels (10 Channels) ==="

  dm_specs = [
    # 5 Direct 1-on-1 DMs with @admin
    {
      creator: "admin", targets: ["ga_administrator"],
      messages: [
        ["ga_administrator", "Hey Chair! Quick ping — I just finished verifying the T-8 weeks Visa Letter checklist on #235."],
        ["admin", "Brilliant, thank you Sofía! Did ESN Azerbaijan and ESN Armenia confirm the 8-week lead time covers Baku and Yerevan embassy queues?"],
        ["ga_administrator", "Yes, both confirmed in the thread! I also checked the hybrid plenary bandwidth spec for #231 (100 Mbps wired Ethernet)."],
        ["admin", "Perfect. Let's bring both straight into our Thursday GA CT sync — marked #233 Done on Assign too! :white_check_mark:"]
      ]
    },
    {
      creator: "admin", targets: ["ga_secretary"],
      messages: [
        ["ga_secretary", "Hi! Quick update on the Travel Fund mega-thread (#29) — we are up to 11 formal NO co-sponsors across all regions now!"],
        ["admin", "82 posts and 45 participants without a single Reply-All email disaster... honestly couldn't ask for a better pilot showcase!"],
        ["ga_secretary", "Haha right?! I'll start the 2022 -> 2026 clean redline tomorrow and tag the Language Auditors once IB Treasurer signs off on Post #50."],
        ["admin", "Sounds like a plan, Liam. Ping me if you want a second pair of eyes on the Semi-Virtual GA cross-reference."]
      ]
    },
    {
      creator: "admin", targets: ["ib_president"],
      messages: [
        ["ib_president", "Hey! Just saw the GA Forum demo with the 82-post Travel Fund thread and the isolated ESN Communities — the IB was genuinely impressed!"],
        ["admin", "So glad to hear it, Elena! Especially seeing local volunteers collaborate in EduCom/BFC/IT without any cross-community leakage."],
        ["ib_president", "Exactly. Before we put the 12-month pilot proposal on the IB agenda, could you confirm IT Committee's monthly maintenance estimate?"],
        ["admin", "Sir Pixelot documented it in #215: ~10 min/month for one-click web upgrades + 15 min quarterly rebuilds. Well under 1 hr/month total!"],
        ["ib_president", "Awesome — that answers our #1 operational question. Catch you on Thursday's call! :sparkles:"]
      ]
    },
    {
      creator: "admin", targets: ["nb_demo_netherlands"],
      messages: [
        ["nb_demo_netherlands", "Hey Chair! Thanks for assigning Post #50 on #29 to me — just exported the 3-Tier Distance & Green Travel spreadsheet to PDF."],
        ["admin", "Legend, Bram! That table literally unlocked consensus across island, Caucasus, and Central European NOs in 24 hours."],
        ["nb_demo_netherlands", "Stroopwafel-powered budgeting at its finest. :cookie: Sending it over to @ib_treasurer and @ac_main_auditor now!"]
      ]
    },
    {
      creator: "admin", targets: ["sir_pixelot"],
      messages: [
        ["sir_pixelot", "Quick OAuth check! The `discourse-oauth2-basic` config matches `GA-app` (`accounts.esn.org/oauth`, scope `oauth2_access_to_profile_information`)."],
        ["admin", "Awesome! And when we move to production (`forum.esn.org`), we just drop the real Client ID & Secret into Admin -> Settings?"],
        ["sir_pixelot", "Yep, zero code changes needed — plus register `https://forum.esn.org/auth/oauth2_basic/callback` in ESN Accounts. Easy 2-minute switch!"]
      ]
    },

    # 5 Multi-Person Group DM Channels
    {
      creator: "admin", targets: ["ga_administrator", "ga_secretary"], name: "GA Chairing Team Quick Sync",
      messages: [
        ["admin", "Morning team! Quick run-of-show check before we publish next week's statutory notice."],
        ["ga_administrator", "Morning! All OC Autumn 2027 logistics Q&As are logged and assigned to `group:@ga_chairing_team` on #231."],
        ["ga_secretary", "And I've verified the Art. 70 statutory amendment thresholds on #90 — all clear on my end!"],
        ["admin", "Love how clean our Assign queue looks right now. Coffee break well earned! :coffee:"]
      ]
    },
    {
      creator: "admin", targets: ["nb_demo_netherlands", "nb_demo_iceland", "nb_demo_ukraine"], name: "Travel Fund Tier 3 Drafting",
      messages: [
        ["nb_demo_netherlands", "Hey folks, quick back-channel before I edit the Post #12 Wiki — does 'Island or >1,800 km or multi-leg cross-border surface+air' cover both Iceland and Ukraine cleanly?"],
        ["nb_demo_iceland", "Spot on for Iceland! Clear, objective, and zero room for misinterpretation."],
        ["nb_demo_ukraine", "100% covers our overnight train + border airport leg too. Thank you so much for checking with us directly! :blue_heart:"],
        ["admin", "Brilliant teamwork — once you update Post #12, drop a quick reply in #29 so all 42 NOs see the final phrasing."]
      ]
    },
    {
      creator: "nb_demo_sweden", targets: ["nb_demo_norway", "nb_demo_denmark", "nb_demo_finland"], name: "Nordic NRs Coordination",
      messages: [
        ["nb_demo_sweden", "Hej Nordic crew! Are we still splitting the trainer flight between our autumn National Platforms?"],
        ["nb_demo_norway", "Yes! Our Oslo NP is the weekend right after Uppsala — one return ticket saves us both ~€180."],
        ["nb_demo_finland", "Count ESN Finland in for 2 observer seats in Stockholm too!"],
        ["nb_demo_denmark", "Adding all three dates to the NO Exchange Wiki (#469) right now! :sparkles:"]
      ]
    },
    {
      creator: "cm_bfc", targets: ["ss_fico_chair", "local_bfc_prague", "local_bfc_munich"], name: "BFC Pitch Deck Prep",
      messages: [
        ["cm_bfc", "Hey BFC squad! Ready to package Prague's 6-slide ethical pitch deck into the Resource Hub?"],
        ["local_bfc_prague", "Just stripped out our local Czech prices and added placeholder slots — uploading tonight!"],
        ["local_bfc_munich", "I added the 'Arrival Spikes' slide example from Munich too so small sections can copy the chart style."],
        ["ss_fico_chair", "You two are rockstars. Linking it directly in next Wednesday's BFC workshop!"]
      ]
    },
    {
      creator: "sir_pixelot", targets: ["cm_it", "local_it_reykjavik", "local_it_lyon"], name: "IT OAuth & Role Sync Lab",
      messages: [
        ["sir_pixelot", "Testing the `/v2/userinfo` payload in staging — `sub`, `preferred_username`, `name`, `email`, `email_verified`, and `picture` all map cleanly!"],
        ["local_it_lyon", "Nice! Should we prototype the hybrid login + nightly expiry group-sync script from #213 in Ruby or a tiny Python worker?"],
        ["cm_it", "Ruby plugin/rake task keeps everything inside Discourse's own container with zero extra infra to maintain during handover."],
        ["local_it_reykjavik", "+1 for keeping it inside Discourse — I'll write the 1-page `HANDOVER.md` for it once we test!"]
      ]
    }
  ]

  dm_specs.each do |spec|
    ch = ensure_dm_channel(creator_username: spec[:creator], targets: spec[:targets], name: spec[:name])
    prev_msg = nil
    spec[:messages].each_with_index do |(sender, text), idx|
      reply_id = (idx == 2 && prev_msg) ? prev_msg.id : nil
      prev_msg = send_chat(ch, sender, text, reply_to_id: reply_id)
    end
    puts "  [+] DM Channel ##{ch.id} (#{spec[:name] || spec[:targets].join(', ')}): #{ch.chat_messages.count} messages"
  end

  puts "\n=== 2. Seeding Category Chat Channels (6 Channels) ==="

  ch_general = Chat::CategoryChannel.find_by!(chatable: cat("general"))
  [
    ["admin", "Welcome to the live **General** chat! Great for quick hellos, event countdowns, and casual ESN banter between threads. :wave:"],
    ["local_comm_madrid", "¡Hola everyone! Just finished Welcome Week Desk Day 2 in Madrid — 140 ESNcards issued and zero spreadsheet crashes!"],
    ["nb_demo_portugal", "Huge win Lucía!! Treat the whole team to pastel de nata tonight!"],
    ["local_it_reykjavik", "Quick brag: my sourdough starter *418 I'm a Teapot* survived exam week AND our section website hit 99/100 on Lighthouse!"],
    ["ib_president", "Honestly the crossover of sourdough baking and WCAG AAA accessibility is peak ESN energy. :joy:"],
    ["local_ta_cork", "Anyone still adding songs to the ESN Road-Trip Playlist Wiki (#249)? We need a banger from Poland and Greece!"]
  ].each { |sender, text| send_chat(ch_general, sender, text) }
  puts "  [+] Category Chat ##{ch_general.id} (General): #{ch_general.chat_messages.count} messages"

  ch_staff = Chat::CategoryChannel.find_by!(chatable: cat("staff"))
  [
    ["admin", "Staff channel check-in: Assign statuses (`New` / `In Progress` / `Done`) are live and looking super tidy."],
    ["ga_administrator", "Just cleared two Travel Fund Q&A tickets to `Done` — love seeing the team queue in `/g/ga_chairing_team/assigned`."],
    ["ga_secretary", "Reminder: we also have 3 new confidential PMs in the `ga_chairing_team` group inbox to review before Friday."]
  ].each { |sender, text| send_chat(ch_staff, sender, text) }
  puts "  [+] Category Chat ##{ch_staff.id} (Staff): #{ch_staff.chat_messages.count} messages"

  ch_gact = ensure_cat_channel(category_slug: "ga-chairing-team", name: "GA Chairing Team", description: "Private real-time coordination for the GA Chairing Team.", slug: "ga-chairing-team-chat")
  [
    ["admin", "Private GA CT channel live — let's use this for live plenary timing and quick chairing handoffs."],
    ["ga_administrator", "Testing mic-queue backup link for Spring GA 2027 — green across the board!"],
    ["ga_secretary", "Noted! Quorum sheet pre-loaded with all 42 active National Organisations."]
  ].each { |sender, text| send_chat(ch_gact, sender, text) }

  ch_nbs = ensure_cat_channel(category_slug: "national-boards-exchange", name: "National Boards Lounge", description: "Quick real-time exchange for ESN National Boards between GAs.", slug: "national-boards-lounge")
  [
    ["nb_demo_belgium", "Quick ping to all NRs — reminder that the Travel Fund mega-thread (#29) is open for co-sponsor sign-ons until Friday!"],
    ["nb_demo_germany", "Just signed ESN Germany on! Also huge thanks to everyone who shared National Platform dates in the Wiki."],
    ["nb_demo_croatia", "Adriatic crew (SI/HR/AT/HU) — let's lock in our joint Treasurer Workshop date this week!"],
    ["nb_demo_turkiye", "Loving having quick chat here *and* structured long-form debates in topics right next door!"]
  ].each { |sender, text| send_chat(ch_nbs, sender, text) }

  ch_it = ensure_cat_channel(category_slug: "community-it", name: "IT Community Chat", description: "Real-time troubleshooting & dev chatter for ESN IT Community members.", slug: "it-community-chat")
  [
    ["cm_it", "Welcome to the isolated IT Community live chat! Quick bug pings here, RFCs and handover guides in topics."],
    ["local_it_bucharest", "Heads-up: PretixSCAN 2.8 just fixed the offline QR sync lag we saw in basement venues!"],
    ["local_comm_bologna", "Lifesaver — updating our Bologna Welcome Week check-in phones right now!"]
  ].each { |sender, text| send_chat(ch_it, sender, text) }

  ch_comms = ensure_cat_channel(category_slug: "community-communication", name: "Comms Community Chat", description: "Quick VIM checks, font help & campaign sync for Communication Community members.", slug: "comms-community-chat")
  [
    ["cm_comms", "Hey Comms squad! Drop quick contrast or VIM sanity checks here before you hit publish!"],
    ["local_comms_porto", "Just uploaded the 4:5 Welcome Week carousel template with safe-zone guides — let me know if any font weights look off!"],
    ["ss_comcom_chair", "Checked on mobile — `Oswald` headings + `#2e3192` body copy look razor sharp! :art:"]
  ].each { |sender, text| send_chat(ch_comms, sender, text) }

  puts "\n=== 3. Seeding Structured Private Messages (8 PM Threads / Group Inbox) ==="

  # Group Inbox PMs -> ga_chairing_team
  ensure_pm(
    author_username: "nb_demo_azerbaijan",
    target_group_names: "ga_chairing_team",
    title: "Confidential: Schengen Visa Invitation Letter Request — ESN Azerbaijan (Spring GA 2027)",
    raw: "Dear GA Chairing Team,\n\nOur Baku embassy appointment slots for Spring GA 2027 are already filling up 7 weeks ahead. Could you confirm when the OC will issue signed invitation letters for our two voting delegates (passport details ready via the encrypted form)?\n\nThank you!",
    replies: [
      { author: "ga_administrator", body: "Hi Leyla! Logged in our priority visa tracker — the OC is issuing the first batch of signed invitation letters this Thursday (T-8 weeks). I will email the encrypted upload link to your official NO address today." },
      { author: "nb_demo_azerbaijan", body: "Fantastic, thank you for the super fast turnaround! Having a dedicated GA CT group inbox here is so much cleaner than guessing which email alias to CC." }
    ]
  )

  ensure_pm(
    author_username: "nb_demo_serbia",
    target_group_names: "ga_chairing_team",
    title: "Pre-Bid Confidential Check: OC GA Autumn 2027 Hotel & Plenary Contract Terms",
    raw: "Hello GA CT,\n\nESN Serbia is preparing a draft bid for OC GA Autumn 2027 and would like to share our provisional hotel & plenary quotes privately before the public candidacy call so we can verify everything meets the Events Policy accessibility standards.",
    replies: [
      { author: "admin", body: "Delighted to hear ESN Serbia is exploring a bid, Marko! Feel free to attach the provisional budget table right here in this private thread — `@ga_administrator` and I will review it confidentially within 48 hours." }
    ]
  )

  ensure_pm(
    author_username: "nb_demo_moldova",
    target_group_names: "ga_chairing_team",
    title: "Delegate Backup Notification: Standby Proxy Transfer Protocol",
    raw: "Dear GA Chairing Team,\n\nOur National Representative has a university exam conflict on Day 1 morning, so our Vice President will hold the voting badge until 14:00 CET. Just flagging early so the roll-call sheet is accurate.",
    replies: [
      { author: "ga_secretary", body: "Noted and logged on the Day 1 roll-call sheet, Doina! Good luck to your NR on the exam — seamless handover on our side." }
    ]
  )

  # Direct & Small-Group PMs involving @admin and other actors
  ensure_pm(
    author_username: "ib_treasurer",
    target_usernames: "admin,ac_main_auditor",
    title: "Budget Sustainability Sign-Off: 3-Tier Travel Fund Simulation (Topic #29)",
    raw: "Hi Chair & Clara,\n\nI just reviewed `@nb_demo_netherlands`'s 3-Tier Distance & Green Travel simulation from Post #50. The T-8 week booking savings genuinely offset the Tier 3 peripheral uplift — happy to give a positive IB Treasurer feasibility note ahead of plenary!",
    replies: [
      { author: "ac_main_auditor", body: "Confirmed from the Audit Commission side too — as long as the 50% advance clawback clause is kept verbatim, the financial controls are rock-solid." },
      { author: "admin", body: "Brilliant! Thank you both — I will note your green light when we finalise the Spring GA 2027 agenda packet." }
    ]
  )

  ensure_pm(
    author_username: "ab_main_arbitrator",
    target_usernames: "admin",
    title: "Confidentiality Check: Pre-GA Consultation Guidelines & Code of Conduct Link",
    raw: "Hi Chair,\n\nQuick note from the Arbitration Board: love how the custom `/guidelines` page links directly to the ESN Code of Conduct and distinguishes informal forum debates from formal statutory rulings. Zero legal concerns from our side!",
    replies: [
      { author: "admin", body: "Thanks Daria! Keeping that boundary crystal clear from Day 1 was a top priority for the Chairing Team." }
    ]
  )

  ensure_pm(
    author_username: "baroness_gavelina",
    target_usernames: "admin,ga_secretary",
    title: "Draft Agenda Sequencing: Day 2 Statutory Voting Block",
    raw: "Hello GA CT!\n\nSince async Q&As on the forum are projected to save ~3 hours of plenary time, shall we move the Travel Fund Rules vote to Day 2 morning while everyone is fresh?",
    replies: [
      { author: "ga_secretary", body: "Big yes! Day 2 at 10:00 CET right after coffee gives it maximum attention and avoids any Saturday-night plenary fatigue." },
      { author: "admin", body: "Agreed — locking Day 2 morning in the draft agenda!" }
    ]
  )

  ensure_pm(
    author_username: "nb_demo_belgium",
    target_usernames: "nb_demo_netherlands,nb_demo_luxembourg",
    title: "Benelux Pre-GA Train Booking & Joint Caucus Coffee",
    raw: "Hey neighbours! Shall we book the same EuroCity / ICE departure for Spring GA 2027 so we can review the amendments together on the train?",
    replies: [
      { author: "nb_demo_netherlands", body: "Count me in! I'll bring stroopwafels for the dining car." },
      { author: "nb_demo_luxembourg", body: "Yes! Joining you at Brussels-Midi — see you on the platform!" }
    ]
  )

  ensure_pm(
    author_username: "cm_comms",
    target_usernames: "ss_comcom_chair,local_comms_porto",
    title: "Final VIM Sign-Off: 2026/2027 Welcome Week Canva Starter Pack",
    raw: "Hey both! Doing one last private VIM check on the ESN Star clear-space margins before we announce the Canva Starter Pack in the Communication Community.",
    replies: [
      { author: "ss_comcom_chair", body: "All 12 slides pass VIM & WCAG AA contrast checks — green light to publish!" },
      { author: "local_comms_porto", body: "Woohoo! Updating the Comms Wiki link right now!" }
    ]
  )

  puts "\n=== DM & Chat Seeding Complete! ==="
  puts "Chat DM Channels:       #{Chat::DirectMessageChannel.count}"
  puts "Chat Category Channels: #{Chat::CategoryChannel.count}"
  puts "Total Chat Messages:    #{Chat::Message.where(deleted_at: nil).count}"
  puts "Total Private Messages: #{Topic.where(archetype: Archetype.private_message, deleted_at: nil).count} threads (#{Post.joins(:topic).where(topics: { archetype: Archetype.private_message, deleted_at: nil }, deleted_at: nil, post_type: Post.types[:regular]).count} posts)"
ensure
  RateLimiter.enable
end
