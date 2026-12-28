# frozen_string_literal: true
# Showcase Discourse Assign across GA topics, individual posts, groups, and all 6 ESN Communities.
# Enables Assign Status (New / In Progress / Done) and creates 30+ realistic assignments with notes.

admin = User.find_by!(username: "admin")

# 1. Enable Assign Status & expand allowed groups
SiteSetting.assign_enabled = true
SiteSetting.enable_assign_status = true if SiteSetting.respond_to?(:enable_assign_status=)
SiteSetting.assign_statuses = "New|In Progress|Done" if SiteSetting.respond_to?(:assign_statuses=)

group_names = %w[
  ga_chairing_team international_board audit_commission arbitration_board
  support_structures community_managers it_committee national_boards
]
group_ids = [Group::AUTO_GROUPS[:staff]] + Group.where(name: group_names).pluck(:id)
SiteSetting.assign_allowed_on_groups = group_ids.uniq.join("|")
Group.where(name: %w[ga_chairing_team community_managers community_it]).update_all(assignable_level: Group::ALIAS_LEVELS[:everyone])
puts "Configured Discourse Assign: enable_assign_status=true, allowed_groups=#{SiteSetting.assign_allowed_on_groups}"

def assign_target(target:, assignee:, by:, status:, note:)
  unless target && assignee
    puts "  [skip] Missing target or assignee"
    return
  end

  topic = target.is_a?(Post) ? target.topic : target
  if assignee.is_a?(User) && !Guardian.new(assignee).can_see?(topic)
    puts "  [skip] @#{assignee.username} cannot see Topic ##{topic.id} (#{topic.category&.slug})"
    return
  end

  assigner = Assigner.new(target, by)
  res = assigner.assign(assignee, note: note, status: status)
  if res[:success]
    label = assignee.is_a?(Group) ? "group:@#{assignee.name}" : "@#{assignee.username}"
    tlabel = target.is_a?(Post) ? "Post ##{target.post_number} on Topic ##{topic.id}" : "Topic ##{topic.id}"
    puts "  [+] Assigned #{tlabel} -> #{label} [#{status}] (#{note})"
  else
    puts "  [warn] Could not assign #{target.class}##{target.id}: #{res[:reason]}"
  end
end

def u(username)
  User.find_by(username: username)
end

def g(name)
  Group.find_by(name: name)
end

def t(id)
  Topic.find_by(id: id, deleted_at: nil)
end

def post_on(topic_id, post_number)
  Post.find_by(topic_id: topic_id, post_number: post_number, deleted_at: nil)
end

puts "\n=== Creating Topic, Post & Group Assignments ==="
RateLimiter.disable
begin
  assignments = [
    # --- GA Chairing Team (Topic + Group Assignments) ---
    { target: t(22),  assignee: u("ga_administrator"), status: "In Progress", note: "Compile OC GA Autumn 2027 bid Q&A and verify venue accessibility criteria" },
    { target: t(29),  assignee: u("ga_secretary"),     status: "In Progress", note: "Track formal NO co-sponsors and prepare 2022 -> 2026 clean redline" },
    { target: t(32),  assignee: u("admin"),            status: "In Progress", note: "Draft Art. 38.13 remote-voting fallback briefing for plenary" },
    { target: t(90),  assignee: u("admin"),            status: "Done",        note: "Statutory amendment walkthrough verified against Statutes Art. 70" },
    { target: t(91),  assignee: u("ga_administrator"), status: "New",         note: "Confirm EGM 2027 OC candidacy presentation call RSVPs and link" },
    { target: t(217), assignee: u("ga_secretary"),     status: "In Progress", note: "Consolidate friendly amendments on remote voting into final motion text" },
    { target: t(231), assignee: g("ga_chairing_team"), status: "New",         note: "Joint GA CT review of OC Autumn 2027 technical & bandwidth questions" },
    { target: t(235), assignee: u("ga_administrator"), status: "In Progress", note: "Add mandatory T-8 weeks Visa Letter milestone to OC contract checklist" },
    { target: t(233), assignee: u("ga_administrator"), status: "Done",        note: "Published Travel Fund receipt walkthrough and EUR conversion FAQ" },
    { target: t(234), assignee: u("ga_secretary"),     status: "New",         note: "Log accessibility & quiet-room poll results into OC Logistics Checklist" },

    # --- Post-Level Assignments inside the 82-Post Mega-Thread (#29) ---
    { target: post_on(29, 50), assignee: u("nb_demo_netherlands"), status: "In Progress", note: "Send 3-Tier Distance & Green Travel simulation sheet to IB Treasurer & AC" },
    { target: post_on(29, 57), assignee: u("ga_administrator"),    status: "In Progress", note: "Verify 50% advance clawback / force-majeure wording with Financial rules" },
    { target: post_on(29, 60), assignee: u("ga_secretary"),        status: "In Progress", note: "Coordinate Language Auditors review of the 2022 -> 2026 housekeeping diff" },

    # --- National Board Co-Lead Assignments in GA Categories ---
    { target: t(218), assignee: u("nb_demo_cyprus"),   status: "In Progress", note: "Draft tiered 28/14-day pre-GA consultation window amendment text" },
    { target: t(222), assignee: u("nb_demo_armenia"),  status: "New",         note: "Collect co-sponsors for Plain-Language Executive Summary motion" },
    { target: t(224), assignee: u("nb_demo_belgium"),  status: "In Progress", note: "Compile 42-NO student rent & grant benchmark Wiki for policy brief" },
    { target: t(225), assignee: u("nb_demo_ukraine"),  status: "New",         note: "Synthesise 2027-2028 Action Plan consultation pulse for IB handover" },
    { target: t(237), assignee: u("nb_demo_slovakia"), status: "New",         note: "Summarise National Board retreat formats into a 1-page exchange note" },
    { target: t(244), assignee: u("nb_demo_mkd"),      status: "In Progress", note: "Match first-time National Presidents with experienced peer buddies" },

    # --- General Lounge Assignments (IB, AC, AB, GA CT visible to all!) ---
    { target: t(245), assignee: u("ib_president"),       status: "In Progress", note: "Welcome new volunteers introducing themselves in General" },
    { target: t(249), assignee: u("cm_ta"),              status: "In Progress", note: "Export the collaborative ESN Road-Trip Wiki into a shared Spotify link" },
    { target: t(253), assignee: u("ss_edu_cm"),          status: "New",         note: "Pin encouraging exam-season wellbeing tips & support resources" },
    { target: t(257), assignee: u("ac_main_auditor"),    status: "Done",        note: "Collected volunteer career-skill stories for annual impact snapshot" },

    # --- Isolated ESN Communities Assignments (each strictly to its own CM / Lead!) ---
    { target: t(110), assignee: u("ss_edu_cm"),       status: "In Progress", note: "Bring compiled Housing & ECTS Wiki table into Thursday's EduCom call" },
    { target: t(125), assignee: u("ss_edu_cm"),       status: "New",         note: "Package University IRO MoU clauses Wiki into EduCom quarterly briefing" },
    { target: t(140), assignee: u("cm_bfc"),          status: "In Progress", note: "Curate European NGO Banking Wiki directory for incoming treasurers" },
    { target: t(113), assignee: u("ss_fico_chair"),   status: "New",         note: "Add ESN Prague 6-slide ethical pitch deck to BFC Resource Hub" },
    { target: t(155), assignee: u("cm_hrn"),          status: "In Progress", note: "Compile Volunteer Recognition & ECTS Wiki into HRN autumn playbook" },
    { target: t(115), assignee: u("cm_hrn"),          status: "Done",        note: "30-day Board Handover Survival Kit finalised for NO Transition Weekend" },
    { target: t(170), assignee: u("cm_ta"),           status: "In Progress", note: "Verify accessibility notes on all entries in the T&A Energiser Wiki" },
    { target: t(173), assignee: u("ss_ice_chair"),    status: "New",         note: "Share IEG local qualifier eligibility checklist with section coordinators" },
    { target: t(185), assignee: u("cm_comms"),        status: "In Progress", note: "Review all Canva/Figma starter packs in Comms Wiki for VIM compliance" },
    { target: t(119), assignee: u("ss_comcom_chair"), status: "Done",        note: "Inclusive Comms & Alt-Text Clinic pinned to ComCom starter kit" },
    { target: t(200), assignee: u("cm_it"),           status: "In Progress", note: "Maintain Local Section Tech Stack Wiki and flag handover complexity" },
    { target: t(123), assignee: u("sir_pixelot"),     status: "In Progress", note: "Finalise ESN Accounts OAuth 2.0 role-sync spec for production pilot" },
    { target: t(213), assignee: g("community_it"),    status: "New",         note: "IT Community review of hybrid login + nightly role-sync architecture" }
  ]

  assignments.each do |a|
    assign_target(target: a[:target], assignee: a[:assignee], by: admin, status: a[:status], note: a[:note])
  end

  puts "\n=== Assign Showcase Summary ==="
  puts "Total active assignments: #{Assignment.where(active: true).count}"
  puts "  - Topic assignments: #{Assignment.where(active: true, target_type: 'Topic').count}"
  puts "  - Post assignments:  #{Assignment.where(active: true, target_type: 'Post').count}"
  puts "  - Group assignments: #{Assignment.where(active: true, assigned_to_type: 'Group').count}"
  puts "  - Status breakdown:  #{Assignment.where(active: true).group(:status).count}"
ensure
  RateLimiter.enable
end
