# frozen_string_literal: true
# ==============================================================================
# Enforce Strict Per-Community Role Isolation under ESN Communities
# - Each community subcategory is visible ONLY to its matching community_* group
#   (plus ga_chairing_team and community_managers).
# - Broad groups (national_boards, esn_communities, support_structures,
#   international_board) are REMOVED from community subcategories and parent so
#   e.g. an IT community member CANNOT see Communication, Education, BFC, HRN, or T&A.
# - Community topics sitting in the parent container (#85, #86, #87) are moved
#   into their respective strict subcategories, plus an IT Community thread is seeded.
# ==============================================================================

puts "==> Enforcing strict per-community role isolation..."

FULL     = CategoryGroup.permission_types[:full]
READONLY = CategoryGroup.permission_types[:readonly]

parent = Category.find_by!(slug: "esn-communities")
admin  = User.find_by!(username: "admin")

subcat_map = {
  "community-education"     => "community_education",
  "community-bfc"           => "community_bfc",
  "community-hrn"           => "community_hrn",
  "community-ta"            => "community_ta",
  "community-communication" => "community_comms",
  "community-it"            => "community_it"
}

# 1. Lock each subcategory FIRST: strictly ONLY its specific community_* group + community_managers + ga_chairing_team
subcat_map.each do |slug, gname|
  sub = Category.find_by!(slug: slug)
  sub.set_permissions({
    "ga_chairing_team"   => FULL,
    "community_managers" => FULL,
    gname                => FULL
  })
  sub.save!
  puts "  [subcat] Locked '#{sub.name}' (#{slug}) -> strictly #{gname} (+ community_managers, ga_chairing_team)"
end

# 2. Then tighten parent container: READONLY for the 6 specific community groups + community_managers; FULL for ga_chairing_team
parent_perms = {
  "ga_chairing_team"   => FULL,
  "community_managers" => READONLY
}
subcat_map.values.each { |gname| parent_perms[gname] = READONLY }
parent.set_permissions(parent_perms)
parent.save!
puts "  [parent] Updated 'ESN Communities' (id=#{parent.id}) -> strict READONLY container for community_* groups only"

# 2b. Also lock standalone 'it-community' category (if present) strictly to community_it + ga_chairing_team
if (standalone_it = Category.find_by(slug: "it-community"))
  standalone_it.set_permissions({ "ga_chairing_team" => FULL, "community_it" => FULL })
  standalone_it.save!
  puts "  [subcat] Locked standalone 'it-community' -> strictly community_it (+ ga_chairing_team)"
end

# 3. Move community-specific topics out of the shared parent container into their strict subcategories
{
  85 => "community-education",
  86 => "community-communication",
  87 => "community-bfc"
}.each do |tid, target_slug|
  t = Topic.find_by(id: tid)
  target = Category.find_by!(slug: target_slug)
  if t && t.category_id != target.id
    t.change_category_to_id(target.id)
    puts "  [move] Moved Topic##{tid} ('#{t.title}') -> #{target.name} (#{target_slug})"
  end
end

# 4. Seed a lively IT Community thread in community-it so @local_comm_bologna & @sir_pixelot have rich IT-only content
cat_it = Category.find_by!(slug: "community-it")
u_wpa  = User.find_by!(username: "sir_pixelot")
u_loc_it = User.find_by!(username: "local_comm_bologna")
u_nl   = User.find_by!(username: "nb_demo_netherlands")

it_title = "IT Community: ESN Accounts OpenID Connect & Local Section Website Tools Q&A"
it_topic = Topic.where(category_id: cat_it.id, title: it_title, deleted_at: nil).first
unless it_topic
  p1 = PostCreator.create!(
    u_wpa,
    title: it_title,
    category: cat_it.id,
    skip_validations: true,
    skip_guardian: true,
    raw: <<~MD
      Hello IT Community! :computer:

      Welcome to the dedicated **IT Community** space (strictly scoped to `community_it` members). Use this thread to share questions on **ESN Accounts OpenID Connect (OIDC)** integration, local section Satellite/website hosting, and technical prep for the GA Discourse pilot.
    MD
  )
  it_topic = p1.topic
  DiscourseTagging.tag_topic_by_names(it_topic, Guardian.new(admin), %w[between-ga guidelines])
  PostCreator.create!(u_loc_it, topic_id: it_topic.id, skip_validations: true, skip_guardian: true, raw: "Hi from **ESN Bologna**! Quick check: when we connect a local section portal to ESN Accounts OIDC, does the token include the user's current local section role so alumni lose admin rights automatically?")
  PostCreator.create!(u_wpa, topic_id: it_topic.id, skip_validations: true, skip_guardian: true, raw: "Yes, @local_comm_bologna! Role claims sync directly from **ESN Accounts** (*Online Communication in ESN*, p. 2) — the exact same mechanism we plan to use for automatic National Board handover on this GA Discourse forum.")
  PostCreator.create!(u_nl, topic_id: it_topic.id, skip_validations: true, skip_guardian: true, raw: "Great to see IT Community isolated cleanly from the other communities too — zero noise for technical threads! :rocket:")
  puts "  [topic] Created ##{it_topic.id} in IT Community"
end

# 5. Update Role-Based Guide (#88) to reflect strict per-community isolation
if (guide = Topic.find_by(id: 88))
  updated_guide = <<~MD
    This quick guide explains how the **ESN General Assembly Forum** enforces strict role-based isolation across ESN's organisational levels **and** between individual ESN Communities.

    ## 1. Strict Per-Community & Organisational Role Matrix (Try Switching Accounts!)
    | Account | Role / Group(s) | Exact Categories Visible |
    |---|---|---|
    | **`@local_comm_bologna`** | Local Section (`community_it` only) | **`ESN Communities` (read-only container) → `IT` ONLY.** Cannot see Communication, Education, BFC, HRN, T&A, or any GA/NB categories! |
    | **`@local_comm_madrid`** | Local Section (`community_education` only) | **`ESN Communities` → `Education (EduCom)` ONLY.** |
    | **`@local_comm_krakow`** | Local Section (`community_comms` only) | **`ESN Communities` → `Communication` ONLY.** |
    | **`@local_comm_utrecht`** | Local Section (`community_hrn` only) | **`ESN Communities` → `HR & Network (HRN)` ONLY.** |
    | **`@nb_demo_italy`** | National Board (`national_boards` + `community_comms`) | All **6 GA & National Board categories** + **`Communication` ONLY** among communities (cannot see IT, Education, BFC, HRN, or T&A). |
    | **`@sir_pixelot`** | International Board WPA (`international_board` + `community_it`) | **`IT` Community** (isolated from other communities). |
    | **`@admin` / `@ga_administrator` / `@ga_secretary`** | GA Chairing Team (`ga_chairing_team`) | Full moderation, Policy tracking, Staff Assignment, Wiki controls, and the private **GA Chairing Team** workspace. |

    ## 2. Email Digests & Reply-by-Email
    Every user can tune their email cadence under **Preferences → Emails** (weekly Activity Summary digest + instant alerts on watched categories like **Statutory Notices & Announcements**).

    ## 3. Mobile Access (Discourse Hub & Responsive PWA)
    The forum is fully mobile-responsive and works both as a home-screen Progressive Web App (PWA) and via the official free **Discourse Hub** app on iOS and Android.
  MD
  guide.first_post.revise(admin, { raw: updated_guide }, skip_validations: true, bypass_bump: true)
  puts "  [guide] Updated Topic#88 with strict per-community role isolation matrix"
end

# 6. Programmatic Guardian Verification Matrix!
puts "\n==> Guardian Visibility Verification Matrix:"
check_users = %w[local_comm_bologna local_comm_madrid local_comm_krakow local_comm_utrecht nb_demo_italy nb_demo_netherlands sir_pixelot]
all_cats = Category.order(:parent_category_id, :position, :id).to_a
check_users.each do |uname|
  u = User.find_by!(username: uname)
  g = Guardian.new(u)
  visible = all_cats.select { |c| g.can_see?(c) }.map { |c| c.parent_category_id ? "  #{c.slug}" : c.slug }
  puts "  @#{uname} sees: #{visible.join(', ')}"
end
