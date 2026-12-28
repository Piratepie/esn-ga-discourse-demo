# frozen_string_literal: true
# Configure the official Discourse Category Groups theme component into 3 clear ESN governance zones:
#   1. From ESN International & Board (Open Calls, Consultations & Statutory Notices)
#   2. Inside the General Assembly (GA-Only — Proposals, NB Exchange, Logistics, Guides & GA CT)
#   3. Outside the General Assembly (ESN Communities, Digital Tools, General Lounge & Blog)
#   4. Staff & Administration (Internal — Staff only)

url = "https://github.com/discourse/discourse-category-groups-component"
admin = User.find_by!(username: "admin")

theme = Theme.find_by(name: "Category Groups") || RemoteTheme.find_by(remote_url: url)&.theme || RemoteTheme.import_theme(url, admin)
# Attach to all parent themes (Foundation, Horizon, Concord) so it works regardless of user theme choice
Theme.where(component: false).each do |pt|
  pt.add_relative_theme!(:child, theme) unless pt.child_themes.exists?(id: theme.id)
end

def cid(slug)
  Category.find_by!(slug: slug).id
end

def gid(name)
  Group.find_by!(name: name).id
end

# Ensure a dedicated "Open Calls & Opportunities" category exists under the International/IB section
open_calls = Category.find_by(slug: "open-calls")
unless open_calls
  open_calls = Category.create!(
    name: "Open Calls & Opportunities",
    slug: "open-calls",
    color: "F47B20",
    text_color: "FFFFFF",
    user: admin,
    description: "Official Open Calls from the International Board, Committees, and ESN International (OC calls, working groups, representatives, and international opportunities)."
  )
  open_calls.set_permissions(
    "ga_chairing_team" => :full,
    "international_board" => :full,
    "national_boards" => :create_post
  )
  open_calls.save!
  puts "Created category ##{open_calls.id}: #{open_calls.name}"
end

# Move existing International Board Open Call topics (#22 OC GA Autumn 2027, #91 EGM 2027 OC Call) into Open Calls
[22, 91].each do |tid|
  t = Topic.find_by(id: tid, deleted_at: nil)
  if t && t.category_id != open_calls.id
    t.change_category_to_id(open_calls.id)
    puts "Moved Topic ##{t.id} (#{t.title}) -> Open Calls & Opportunities"
  end
end

# Category Groups component requires a "boxes" desktop_category_page_style to activate
SiteSetting.desktop_category_page_style = "categories_boxes"

category_groups = [
  {
    "name" => "From ESN International & Board",
    "categories" => [
      cid("statutory-notices"),
      cid("open-calls"),
      cid("consultations")
    ]
  },
  {
    "name" => "Inside the General Assembly (GA-Only)",
    "categories" => [
      cid("ga-proposals"),
      cid("national-boards-exchange"),
      cid("ga-logistics-qa"),
      cid("governance-reference"),
      cid("ga-guides"),
      cid("ga-chairing-team")
    ]
  },
  {
    "name" => "Outside the General Assembly (Communities & Network)",
    "categories" => [
      cid("esn-communities"),
      cid("it-community"),
      cid("general"),
      cid("blog")
    ]
  },
  {
    "name" => "Staff & Administration (Internal)",
    "categories" => [
      cid("staff"),
      cid("blog-drafts")
    ],
    "visibility" => [
      Group::AUTO_GROUPS[:staff],
      gid("ga_chairing_team")
    ]
  }
]

extra_links = [
  {
    "id" => "esn-guidelines-link",
    "url" => "/guidelines",
    "title" => "ESN Forum Guidelines & Code of Conduct",
    "color" => "2E3192",
    "description" => "Official ESN Code of Conduct, online etiquette rules, and inclusive communication standards.",
    "icon" => "book-open",
    "show_in_group" => "Inside the General Assembly (GA-Only)"
  }
]

theme.update_setting(:category_groups, category_groups)
theme.update_setting(:extra_links, extra_links)
theme.update_setting(:show_on_mobile, true)
theme.update_setting(:show_ungrouped, false)
theme.update_setting(:fancy_styling, true)
theme.save!

puts "=== Updated Category Groups (Theme ##{theme.id}) ==="
theme.get_setting(:category_groups).each do |g|
  names = Category.where(id: g["categories"]).order(:id).pluck(:name)
  puts "  - #{g['name']}: #{names.join(', ')}"
end
