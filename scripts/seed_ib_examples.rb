# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Forum — Seed Anonymised International Board Examples
# Adds two realistic examples from recent IB mailings (fully anonymised with
# playful fictional personas):
#   1. Online Student Consultation -> Consultations & Policy Discussion
#   2. Open Call: OC GA Autumn 2027 -> GA Proposals, Amendments & Elections
# ==============================================================================

puts "==> Seeding anonymised International Board example topics..."

ib_group = Group.find_by!(name: "international_board")
uf_no = UserField.find_by!(name: "National Organisation (NO)")
uf_role = UserField.find_by!(name: "National Board Role")
uf_pronouns = UserField.find_by!(name: "Preferred Pronouns")

cat_consultations = Category.find_by!(slug: "consultations")
cat_proposals     = Category.find_by!(slug: "ga-proposals")
admin_user        = User.find_by(username: "admin") || Discourse.system_user

def upsert_ib_persona(username:, name:, email:, group:, uf_no:, uf_role:, role_val:, uf_pronouns:, pronouns_val:)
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
  u.custom_fields["user_field_#{uf_no.id}"] = "ESN International (International Board — Demo)"
  u.custom_fields["user_field_#{uf_role.id}"] = role_val
  u.custom_fields["user_field_#{uf_pronouns.id}"] = pronouns_val
  u.save_custom_fields(true)
  puts "  [persona] @#{u.username} — #{u.name} (#{role_val})"
  u
end

def upsert_topic_with_replies(title:, category:, user:, raw:, tags:, replies: [], tag_user:)
  topic = Topic.where(category_id: category.id, title: title, deleted_at: nil).first
  if topic
    if topic.first_post && topic.first_post.raw.strip != raw.strip
      topic.first_post.revise(tag_user, { raw: raw }, skip_validations: true, bypass_bump: true)
    end
  else
    post = PostCreator.create!(
      user,
      title: title,
      raw: raw,
      category: category.id,
      skip_validations: true,
      skip_guardian: true
    )
    topic = post.topic
  end

  if tags.any?
    DiscourseTagging.tag_topic_by_names(topic, Guardian.new(tag_user), tags)
  end

  replies.each_with_index do |reply_spec, idx|
    existing_reply = topic.posts.order(:post_number).offset(idx + 1).first
    if existing_reply
      if existing_reply.raw.strip != reply_spec[:raw].strip
        existing_reply.revise(tag_user, { raw: reply_spec[:raw] }, skip_validations: true, bypass_bump: true)
      end
    else
      PostCreator.create!(
        reply_spec[:user],
        topic_id: topic.id,
        raw: reply_spec[:raw],
        skip_validations: true,
        skip_guardian: true
      )
    end
  end

  puts "  [topic] #{topic.title} (id=#{topic.id}, posts=#{topic.posts.count}, category=#{category.slug})"
  topic
end

# ------------------------------------------------------------------------------
# 1. Playful Anonymised International Board Personas
# ------------------------------------------------------------------------------
wpa_persona = upsert_ib_persona(
  username: "sir_pixelot",
  name: "Sir Pixelot von WiFi",
  email: "sir.pixelot@localhost.test",
  group: ib_group,
  uf_no: uf_no,
  uf_role: uf_role, role_val: "Web Project Administrator (Demo)",
  uf_pronouns: uf_pronouns, pronouns_val: "he/him"
)

vpg_persona = upsert_ib_persona(
  username: "baroness_gavelina",
  name: "Baroness Gavelina McQuorum",
  email: "baroness.gavelina@localhost.test",
  group: ib_group,
  uf_no: uf_no,
  uf_role: uf_role, role_val: "Vice President for Governance (Demo)",
  uf_pronouns: uf_pronouns, pronouns_val: "she/her"
)

# ------------------------------------------------------------------------------
# 2. Example 1 — Online Student Consultation (in Consultations & Policy Discussion)
# ------------------------------------------------------------------------------
consultation_post_1 = <<~MD
  Dear Network,

  I am contacting you to share an opportunity for your international students and volunteers.

  In the context of the **European Student Card Initiative** consultation for shaping its future in the **2028–2035 Erasmus+ programme**, the European Student Card Initiative team is organising an online interactive consultation to gather the needs of international students.

  - **Date & Time:** [date=2026-04-29 time=15:00:00 timezone="Europe/Brussels"] *(Wednesday, 29 April at 15:00 CEST)*
  - **Target Audience:** Students **currently enrolled** in a higher education institution
  - **Registration:** [Register for the European Student Card Initiative Online Consultation](https://events.teams.microsoft.com/event/3a1bae8c-a135-4508-8251-0a1f3771b1a0@3048dc87-43f0-4100-9acb-ae1971c79395)

  In the workshop, participants will explore mobility experiences, needs, and priorities to help improve this cornerstone of the Erasmus+ programme.

  Please share this consultation with your National Organisations, Sections, and international students. For any questions, feel free to reply in this thread.

  Have a nice evening,

  **Sir Pixelot von WiFi**
  *Web Project Administrator*
  `wpa@esn.org` · `+32 400 000 404` · LinkedIn: `sir-pixelot-404` *(anonymised demo contact)*

  ---
  *Erasmus Student Network AISBL — Rue Joseph II 120, 1000 Brussels, Belgium · [www.esn.org](https://www.esn.org)*
  *I am sending this message at a time that suits me. Please do not feel obligated to read, respond to, or action it outside of regular working hours.*
MD

consultation_reply_2 = <<~MD
  Dear Network,

  This is a reminder about the consultation taking place on [date=2026-04-29 time=15:00:00 timezone="Europe/Brussels"] *(Wednesday, 29 April at 15:00 CEST)*.

  Please share this initiative with your international students currently on mobility — now, more than ever, is the time for them to speak up about the difficulties they face before, during, and after their mobility.

  As mentioned above, please keep in mind that the target audience is students **currently enrolled** in a higher education institution. You can share the [online consultation registration page](https://events.teams.microsoft.com/event/3a1bae8c-a135-4508-8251-0a1f3771b1a0@3048dc87-43f0-4100-9acb-ae1971c79395) directly with your Sections and students.

  For any questions, feel free to ask below.

  Have a nice evening,
  **Sir Pixelot von WiFi** — *Web Project Administrator* (`wpa@esn.org`)
MD

upsert_topic_with_replies(
  title: "Shape the future of digital Erasmus+ tools! – Online Student Consultation",
  category: cat_consultations,
  user: wpa_persona,
  raw: consultation_post_1,
  tags: %w[consultation between-ga],
  replies: [{ user: wpa_persona, raw: consultation_reply_2 }],
  tag_user: admin_user
)

# ------------------------------------------------------------------------------
# 3. Example 2 — Open Call for OC GA Autumn 2027 (in GA Proposals, Amendments & Elections)
# ------------------------------------------------------------------------------
open_call_post_1 = <<~MD
  Dear Network,

  It is my pleasure to re-open the call for the **Organising Committee (OC)** of the **General Assembly Autumn 2027**!

  Below you can find the essential information needed to prepare your application.

  ## Basic Information

  A **General Assembly (GA)** is the statutory meeting of ESN International and its highest decision-making body.

  - **Timing** *(one of the following weekends)*:
    - 4 November – 8 November 2027
    - 11 November – 15 November 2027
    - 18 November – 22 November 2027
  - **Duration:** 5 days from Thursday (arrival day) to Monday (departure day), with plenary sessions throughout Friday, Saturday, and Sunday.
  - **Participation Fee:** Ideally not exceeding **170 EUR**.
  - **Reference Document:** Please read the dedicated General Assembly section of the [ESN Events Policy on ESN Wiki](https://wiki.esn.org/spaces/EI/pages/6422574/ESN+Documents?preview=/605814810/611582101/Events%20Policy%20Proposal.pdf).

  ### Expected Number of Spots *(approx. 170; hard cap of 200 participants)*
  - Three National Delegates per National Organisation (132)
  - International Board (6)
  - General Assembly Chairing Team (3)
  - Arbitration Board (3)
  - Audit Commission (3)
  - One representative per Sections' Initiative *(undefined)*
  - ESN International Support Structure representatives *(undefined)*
  - Guests *(undefined)*

  *(Past editions typically hosted 130–150 participants, up to ~170. Total attendance cannot exceed 200 people.)*

  ---

  ## What an Organising Committee Should Provide

  - **Accommodation:** 4 nights (Thursday to Monday)
  - **Meals:** 4 breakfasts, 3 lunches, 4 dinners
  - **Coffee Breaks:** Twice daily across all meeting days
  - **Room Requirements:**
    - One large plenary room able to welcome all participants simultaneously
    - Up to five classrooms with movable chairs for parallel sessions
  - **High-Quality Internet:** Reliable connection for the Chairing Team and to support the ESN live stream
  - **Session Materials:** One projector per classroom, flip charts, markers, sticky notes, etc.
  - **Social Programme:** Applicants may propose evening cultural and integration activities (final proposal approved jointly by the GA CT and International Board after appointment). Applicants are encouraged to align activities with the **Causes of ESN**; planning support is available from the GA CT and ESN International.

  ---

  ## Branding Guidelines

  - Event naming, logos provided by ESN International, and promotional materials must be in English and compliant with the [ESN Visual Identity Manual on ESN Wiki](https://wiki.esn.org/display/ET/Communication?preview=/7635044/368836609/Visual%20Identity%20Manual%20-%202023.pdf).
  - Promotion to local media and local stakeholders in the local language requires prior approval from the International Board.

  ---

  ## Budget & Contract

  The OC must include the costs of the **3 members of the Chairing Team** as follows:
  1. Cover the participation fee for all 3 Chairing Team members.
  2. Add **15 EUR per participant** to the participation fee to cover the Chairing Team's travel expenses (invoiced by the International Board after the event to reimburse the team).

  Once elected by the General Assembly, the OC and ESN International will sign a cooperation agreement formalising these terms.

  ---

  ## Support with the Application

  1. **Application Feedback:** Contact the GA CT (`ga-team@esn.org`) and the Vice President for Governance (`vp-governance@esn.org`), preferably at least one week before the deadline.
  2. **Fundraising:** Consult the [FICO Fundraising Guide](https://drive.google.com/file/d/1Iv0H7F8DNgqy4vgllgCEmDt1R_rKIsjC/view).
  3. **Sustainability:** Consult the [ESN Spain Sustainable Events Guide](https://wiki.esn.org/display/ET/Event+Management?preview=%2F7635048%2F9863512%2Fesnsustainableevents.pdf).
  4. **Health & Well-being:** Consult the [Healthy Events Guidelines](https://wiki.esn.org/display/ET/Event+Management?preview=/7635048/73564240/Healthy%20Events%20Guidelines.pdf).
  5. **Accessibility:** Consult the [Accessible Events Guidelines](https://wiki.esn.org/display/ET/Event+Management?preview=/7635048/111607870/Accessible%20Events%20Guidelines_final.pdf).
  6. **Event Communications:** Confirm communication plans with the Communication Committee (`comcom-team@esn.org`) and `vp-governance@esn.org`.

  ---

  ## Application & Election Timeline

  - **Submission Deadline:** [date=2027-01-13 time=23:59:00 timezone="Europe/Brussels"] *(13 January 2027, 23:59 CET)*
  - **Candidacy Presentation & Q&A (NOs Call):** [date=2027-01-19 time=19:00:00 timezone="Europe/Brussels"] *(19 January 2027, 19:00 CET)*
  - **Election Procedure:** Online voting procedure under **Article 38.13** of the ESN Statutes.

  ### How to Submit
  Upload the following documents to the [GA Autumn 2027 OC Opportunities page on the GA App](https://ga.esn.org/t/opportunities/esn-ga_uSwuNce60tztoj9f5s955eExI):
  - Completed [OC GA Autumn 2027 Application Form](https://docs.google.com/spreadsheets/d/1V12CnPLmOBKv-wzWkvxtsofQaGpX9Mzid3Y4AmTs5C8/edit?gid=1971696279#gid=1971696279) *(both the Excel file and PDF export)*
  - Brief motivation statement *(around 100 words)*
  - Optional supporting documents *(a support letter from your National Board is strongly recommended)*

  > *Only applications submitted before the deadline and via the GA App will be considered.*

  Best of luck! If your National Board or Sections have any questions, please reply in this thread.

  Kind regards,

  **Baroness Gavelina McQuorum**
  *Vice President for Governance*
  `vp-governance@esn.org` · `+32 400 000 701` · LinkedIn: `gavelina-mcquorum` *(anonymised demo contact)*

  ---
  *Erasmus Student Network AISBL — Rue Joseph II / Jozef II-straat 120, 1000 Brussels, Belgium · [www.esn.org](https://www.esn.org)*
  *I am sending this message at a time that suits me. Please do not feel obligated to read, respond to, or action it outside of regular working hours.*
MD

open_call_reply_2 = <<~MD
  ### Update Note on Call History
  For context, this call was initially opened on **28 September 2026** (with a reminder on **19 October 2026** ahead of the **23 October 2026** deadline for GA Aarhus 2026) and has now been **re-opened** for the **13 January 2027** deadline, with election via the **Article 38.13** online voting procedure following the **19 January 2027** NOs Q&A call.

  Prospective Organising Committees and supporting National Boards are welcome to ask questions directly below so everyone can benefit from the answers!
MD

upsert_topic_with_replies(
  title: "[Open Call - OC GA Autumn 2027] Call for the Organising Committee of the General Assembly Meeting Autumn 2027",
  category: cat_proposals,
  user: vpg_persona,
  raw: open_call_post_1,
  tags: %w[oc-call elections action-required],
  replies: [{ user: vpg_persona, raw: open_call_reply_2 }],
  tag_user: admin_user
)

puts "\n==> Successfully seeded both anonymised International Board example topics!"
