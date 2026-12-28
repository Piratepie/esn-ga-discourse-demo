# frozen_string_literal: true
# ==============================================================================
# ESN General Assembly Forum — Idempotent Setup & Branding Script
# Target: Local Docker Discourse test instance (discourse_dev, 2026.12.0-latest)
# Standards:
#   - Visual Identity Manual (Other/Visual Identity Manual VIM.pdf, 2020)
#   - Inclusive Communication Manual (Other/ESN Inclusive Communication Manual internal-interactive.pdf, 2020)
#   - Online Communication in ESN (Other/Online Communication in ESN (2023).pdf, 2023)
#   - Taxonomy of Documents in ESN (Other/Taxonomy of Documents in ESN.pdf, 2026 draft)
#   - Statutes & Internal Rules (Legal/Statutes_ESN_July2026.pdf; Legal/Internal_Rules_ESN_July2026.pdf)
#   - Code of Conduct (Legal/Code of Conduct.pdf, 2022)
#   - Events Policy (Legal/Events Policy.pdf, 2025) & Financial Rules
# ==============================================================================

puts "==> Starting ESN General Assembly Discourse setup..."

ASSET_DIR = "/tmp/esn_assets"
system_user = Discourse.system_user
admin_user = User.find_by(username: "admin") || User.where(admin: true).where("id > 0").first || system_user

# ------------------------------------------------------------------------------
# Helper methods
# ------------------------------------------------------------------------------
def safe_set(key, value)
  if SiteSetting.respond_to?("#{key}=")
    SiteSetting.send("#{key}=", value)
    puts "  [setting] #{key} = #{value.is_a?(Upload) ? "Upload##{value.id} (#{value.original_filename})" : value.inspect}"
  else
    puts "  [skip] SiteSetting.#{key} not found"
  end
rescue => e
  puts "  [warn] Could not set #{key}: #{e.message}"
end

def upload_asset(filename, user)
  path = File.join(ASSET_DIR, filename)
  raise "Missing asset file: #{path}" unless File.exist?(path)

  sha1 = Upload.generate_digest(path)
  existing = Upload.find_by(sha1: sha1)
  return existing if existing

  File.open(path, "rb") do |file|
    upload = UploadCreator.new(file, filename, for_site_setting: true).create_for(user.id)
    raise "Upload failed for #{filename}: #{upload.errors.full_messages.join(', ')}" unless upload.persisted?
    upload
  end
end

def upsert_color_scheme(name, base_scheme_id, colors_hash, user_selectable: true)
  scheme = ColorScheme.find_by(name: name)
  unless scheme
    scheme = ColorScheme.new(name: name, base_scheme_id: base_scheme_id, user_selectable: user_selectable)
    scheme.save!
  end
  colors_hash.each do |color_name, hex|
    c = scheme.color_scheme_colors.find_or_initialize_by(name: color_name.to_s)
    c.hex = hex.delete("#").downcase
    c.save!
  end
  scheme.update!(user_selectable: user_selectable)
  puts "  [color_scheme] #{scheme.name} (id=#{scheme.id}, selectable=#{scheme.user_selectable})"
  scheme
end

def upsert_group(attrs)
  group = Group.find_or_initialize_by(name: attrs[:name])
  group.assign_attributes(attrs.except(:name))
  group.save!
  puts "  [group] #{group.name} (id=#{group.id})"
  group
end

def upsert_user_field(name:, description:, field_type: "text", required: false, editable: true, show_on_profile: true, show_on_user_card: true, position: 1)
  field = UserField.find_or_initialize_by(name: name)
  field.description = description
  field.field_type = field_type
  field.requirement = required ? UserField.requirements[:for_all_users] : UserField.requirements[:optional]
  field.editable = editable
  field.show_on_profile = show_on_profile
  field.show_on_user_card = show_on_user_card
  field.searchable = true
  field.position = position
  field.save!
  puts "  [user_field] #{field.name} (id=#{field.id}, required=#{required})"
  field
end

def upsert_category(slug:, name:, color:, text_color:, description:, permissions:, position:, topic_template: nil, enable_solved: false, user:)
  cat = Category.find_by(slug: slug) || Category.new(slug: slug, user: user)
  cat.name = name
  cat.color = color.delete("#").upcase
  cat.text_color = text_color.delete("#").upcase
  cat.position = position
  cat.topic_template = topic_template if topic_template
  cat.set_permissions(permissions)
  cat.save!

  # Update category description topic cleanly
  if cat.topic && description.present?
    first_post = cat.topic.first_post
    if first_post && first_post.raw != description
      first_post.revise(user, { raw: description }, skip_validations: true, bypass_bump: true)
    end
    cat.update_column(:description, PrettyText.cook(description).split("\n").first.to_s[0..400])
  end

  # Toggle Discourse Solved per category
  if enable_solved
    cat.custom_fields["enable_accepted_answers"] = "true"
  else
    cat.custom_fields.delete("enable_accepted_answers")
  end
  cat.save_custom_fields(true)

  puts "  [category] #{cat.name} (id=#{cat.id}, slug=#{cat.slug}, color=##{cat.color}, text=##{cat.text_color})"
  cat
end

def upsert_topic(title:, category:, raw:, user:, tags: [], pinned: false, pinned_globally: false, closed: false)
  topic = Topic.where(category_id: category.id, title: title, deleted_at: nil).first
  if topic
    first_post = topic.first_post
    if first_post && first_post.raw.strip != raw.strip
      first_post.revise(user, { raw: raw }, skip_validations: true, bypass_bump: true)
    end
  else
    post = PostCreator.create!(
      user,
      title: title,
      raw: raw,
      category: category.id,
      skip_validations: true
    )
    topic = post.topic
  end

  if tags.any?
    DiscourseTagging.tag_topic_by_names(topic, Guardian.new(user), tags)
  end

  if pinned
    topic.update_pinned(true, pinned_globally)
  end
  topic.update_status("closed", true, user) if closed && !topic.closed?

  puts "  [topic] #{topic.title} (id=#{topic.id}, category=#{category.slug})"
  topic
end

# ------------------------------------------------------------------------------
# 1. Upload official ESN Brand Assets (extracted read-only from Code of Conduct.pdf)
#    VIM pp. 6-7, 10-11, 20:
#    - Full primary logotype (Star + ESN + Erasmus Student Network) for light/dark headers
#    - Standalone ESN Star (only permitted separate element) for small logo, favicon & PWA icons
# ------------------------------------------------------------------------------
puts "\n==> 1. Uploading ESN brand assets..."
logo_light   = upload_asset("esn_logo_light.png", system_user)
logo_dark    = upload_asset("esn_logo_dark.png", system_user)
star_512     = upload_asset("esn_star_512.png", system_user)
star_180     = upload_asset("esn_star_180.png", system_user)
star_128     = upload_asset("esn_star_128.png", system_user)
star_64      = upload_asset("esn_star_64.png", system_user)

safe_set(:logo, logo_light)
safe_set(:logo_dark, logo_dark)
safe_set(:mobile_logo, logo_light)
safe_set(:mobile_logo_dark, logo_dark)
safe_set(:digest_logo, logo_light)
safe_set(:logo_small, star_128)
safe_set(:logo_small_dark, star_128)
safe_set(:favicon, star_64)
safe_set(:apple_touch_icon, star_180)
safe_set(:manifest_icon, star_512)
safe_set(:use_site_small_logo_as_system_avatar, true)

# ------------------------------------------------------------------------------
# 2. Core Site Settings, Typography (VIM p. 9) & Private Access Control
# ------------------------------------------------------------------------------
puts "\n==> 2. Configuring core site settings, British English & private access..."
safe_set(:title, "ESN General Assembly Forum")
safe_set(:short_title, "ESN GA")
safe_set(:email_site_title, "ESN General Assembly Forum")
safe_set(:site_description, "Official private discussion and consultation platform for National Boards of the Erasmus Student Network (ESN International), administered by the General Assembly Chairing Team.")
safe_set(:short_site_description, "Private General Assembly workspace for ESN National Boards")
safe_set(:default_locale, "en_GB")

# Typography: VIM p. 9 (Lato content font + Oswald approved digital display substitute for Kelson Sans)
safe_set(:base_font, "lato")
safe_set(:heading_font, "oswald")

# Closed private forum for National Boards (future production SSO: discourse-openid-connect via ESN Accounts)
safe_set(:login_required, true)
safe_set(:invite_only, true)
safe_set(:must_approve_users, true)
safe_set(:prevent_anons_from_downloading_files, true)
safe_set(:tagging_enabled, true)
safe_set(:topic_page_title_includes_category, true)
safe_set(:fixed_category_positions, true)
safe_set(:calendar_first_day_of_week, "monday")

# ------------------------------------------------------------------------------
# 3. ESN Accessible Colour Schemes (VIM p. 8 + Inclusive Communication Manual pp. 24-25)
# ------------------------------------------------------------------------------
puts "\n==> 3. Creating ESN Light & Dark WCAG-compliant colour schemes..."
esn_light = upsert_color_scheme(
  "ESN Light (Official WCAG)",
  defined?(ColorScheme::LIGHT_PALETTE_NAME) ? ColorScheme::LIGHT_PALETTE_NAME : "Light",
  {
    primary:           "1a1a1a", # Near-black text on white (17.4:1)
    secondary:         "ffffff", # White convenience neutral (VIM p. 8)
    tertiary:          "2e3192", # ESN Dark Blue (11.15:1 on white — WCAG AAA)
    quaternary:        "2e3192", # ESN Dark Blue active UI accents
    header_background: "ffffff", # White header for full-colour ESN logotype (VIM p. 11)
    header_primary:    "2e3192", # ESN Dark Blue header controls
    highlight:         "e6f7fd", # Soft ESN Cyan tint for readable dark text
    selected:          "eef0fb", # Soft ESN Dark Blue tint
    hover:             "f3f5fc", # Subtle accessible hover tint
    danger:            "b00068", # Accessible deep magenta for error text (>7:1 on white)
    success:           "2d6a1e", # Accessible deep green for success text (>6.3:1 on white)
    love:              "ec008c"  # Exact ESN Magenta for icons/badges
  },
  user_selectable: true
)

esn_dark = upsert_color_scheme(
  "ESN Dark (Official Accessible)",
  "Dark",
  {
    primary:           "f4f6fa", # High-contrast off-white text (16.5:1)
    secondary:         "141724", # Deep ESN-blue tinted charcoal
    tertiary:          "00aeef", # Exact ESN Cyan (7.6:1 on #141724 — WCAG AAA)
    quaternary:        "00aeef", # ESN Cyan active UI accents
    header_background: "1c2033", # Pairs with dark-background ESN logotype (VIM p. 11)
    header_primary:    "f4f6fa", # High-contrast white header controls
    highlight:         "1f3548", # Dark cyan highlight
    selected:          "232a45", # Selected row surface
    hover:             "1e243b", # Subtle dark hover surface
    danger:            "ff5ca8", # High-contrast light magenta on dark
    success:           "7ac143", # Exact ESN Green (7.8:1 on #141724 — WCAG AAA)
    love:              "ec008c"  # Exact ESN Magenta
  },
  user_selectable: true
)

# Attach ESN colour schemes to the default Foundation theme (id: -1)
foundation_theme = Theme.find_by(id: -1) || Theme.find_by(name: "Foundation") || Theme.where(component: false).first
theme_attrs = { color_scheme_id: esn_light.id, user_selectable: true }
theme_attrs[:dark_color_scheme_id] = esn_dark.id if foundation_theme.respond_to?(:dark_color_scheme_id=)
foundation_theme.update!(theme_attrs)
safe_set(:default_theme_id, foundation_theme.id)
safe_set(:default_dark_mode_color_scheme_id, esn_dark.id) if SiteSetting.respond_to?(:default_dark_mode_color_scheme_id=)

# ------------------------------------------------------------------------------
# 4. ESN Visual Identity & Accessibility Theme Component
#    - Static 5-colour ESN top divider bar (VIM p. 8; no animation per Inclusive Comm. p. 26)
#    - Logotype safe-zone padding & integrity rules (VIM pp. 10, 12-15)
#    - Keyboard focus outlines & left-aligned readable typography (Inclusive Comm. pp. 21-25)
#    - Accessible footer with Guidelines, Accessibility Statement & ESN Wiki links
# ------------------------------------------------------------------------------
puts "\n==> 4. Installing ESN Visual Identity & Accessibility theme component..."
esn_component = Theme.find_or_initialize_by(name: "ESN Visual Identity & Accessibility", component: true)
esn_component.user ||= system_user
esn_component.enabled = true
esn_component.save!

esn_scss = <<~SCSS
  /* ==========================================================================
     ESN Visual Identity & Accessibility Component
     Sources: Visual Identity Manual (2020) & ESN Inclusive Communication Manual (2020)
     Official ESN Palette (unalterable hex codes, VIM p. 8):
       Cyan #00aeef | Magenta #ec008c | Green #7ac143 | Orange #f47b20 | Dark Blue #2e3192
     ========================================================================== */

  :root {
    --esn-cyan: #00aeef;
    --esn-magenta: #ec008c;
    --esn-green: #7ac143;
    --esn-orange: #f47b20;
    --esn-dark-blue: #2e3192;
  }

  /* 1. Static 5-colour ESN brand bar (exact order of ESN official PDFs; no flashing/animation) */
  .d-header {
    border-top: 4px solid transparent;
    border-image: linear-gradient(
      to right,
      #f47b20 0%, #f47b20 20%,
      #7ac143 20%, #7ac143 40%,
      #00aeef 40%, #00aeef 60%,
      #ec008c 60%, #ec008c 80%,
      #2e3192 80%, #2e3192 100%
    ) 1;
    box-shadow: 0 1px 4px rgba(46, 49, 146, 0.10);
  }

  /* Ensure logged-out / login-required pages also show the static 5-colour ESN bar */
  .login-fullpage::before,
  body.static-login::before {
    content: "";
    display: block;
    position: fixed;
    top: 0;
    left: 0;
    right: 0;
    height: 4px;
    z-index: 1001;
    pointer-events: none;
    background: linear-gradient(
      to right,
      #f47b20 0%, #f47b20 20%,
      #7ac143 20%, #7ac143 40%,
      #00aeef 40%, #00aeef 60%,
      #ec008c 60%, #ec008c 80%,
      #2e3192 80%, #2e3192 100%
    );
  }

  /* Guarantee WCAG AAA sticky-header topic title & metadata contrast in both Light and Dark modes */
  .d-header .extra-info-wrapper .topic-link,
  .d-header .extra-info-wrapper .header-title,
  .d-header .extra-info-wrapper .badge-category__name,
  .d-header .extra-info-wrapper .discourse-tag {
    color: var(--header_primary) !important;
  }

  /* Prevent awkward ellipsis truncation on /categories cards */
  .category-list .category-title-link,
  .category-boxes .category-box-heading h3,
  .category-boxes .category-box-heading .category-name {
    white-space: normal;
    overflow: visible;
    text-overflow: clip;
  }

  /* 2. Logotype safe-zone padding & integrity (VIM pp. 10, 12-15: no stretching, shadows or cropping) */
  .d-header #site-logo.logo-big {
    max-height: 44px;
    width: auto;
    padding: 4px 10px 4px 2px;
    box-shadow: none !important;
    filter: none !important;
  }

  .d-header #site-logo.logo-small {
    max-height: 36px;
    width: auto;
    padding: 3px 6px;
    box-shadow: none !important;
  }

  /* 3. Accessible typography & left-aligned prose (VIM p. 9; Inclusive Comm. Manual pp. 21-22) */
  .topic-body .cooked {
    text-align: left;
    line-height: 1.6;
  }

  h1, h2, h3, .topic-title, .category-name, .d-header-title {
    letter-spacing: 0.015em;
  }

  /* 4. High-visibility keyboard focus outlines (Inclusive Comm. Manual p. 25) */
  a:focus-visible,
  button:focus-visible,
  input:focus-visible,
  select:focus-visible,
  textarea:focus-visible,
  [tabindex]:focus-visible {
    outline: 2px solid var(--tertiary) !important;
    outline-offset: 2px !important;
  }

  /* 5. Accessible primary buttons & link underline clarity */
  .btn-primary {
    font-weight: 600;
  }

  .topic-body .cooked a {
    text-decoration: underline;
    text-underline-offset: 2px;
  }

  /* 6. Subtle ESN governance footer */
  .esn-ga-footer {
    margin: 2rem auto 1.5rem;
    padding: 1rem 1.25rem;
    max-width: var(--d-max-width, 1110px);
    border-top: 2px solid var(--primary-low);
    font-size: 0.875rem;
    line-height: 1.5;
    color: var(--primary-high);
    display: flex;
    flex-wrap: wrap;
    justify-content: space-between;
    align-items: center;
    gap: 0.75rem 1.5rem;
  }

  .esn-ga-footer__links {
    display: flex;
    flex-wrap: wrap;
    gap: 0.5rem 1.25rem;
  }

  .esn-ga-footer__links a {
    color: var(--tertiary);
    text-decoration: underline;
    font-weight: 500;
  }

  .esn-ga-footer__note {
    font-size: 0.8125rem;
    color: var(--primary-medium);
  }
SCSS

esn_footer_html = <<~HTML
  <footer class="esn-ga-footer" role="contentinfo" aria-label="ESN General Assembly Forum information">
    <div>
      <strong>Erasmus Student Network (ESN International)</strong> — General Assembly Forum
      <div class="esn-ga-footer__note">
        Private workspace for National Boards, administered by the General Assembly Chairing Team. Designed for WCAG AA accessibility.
      </div>
    </div>
    <nav class="esn-ga-footer__links" aria-label="Governance and accessibility links">
      <a href="/guidelines">Community Guidelines &amp; Code of Conduct</a>
      <a href="/c/governance-reference">Governance Reference &amp; Accessibility Statement</a>
      <a href="https://wiki.esn.org" target="_blank" rel="noopener noreferrer">ESN Wiki (Official Archive)</a>
      <a href="https://www.esn.org/code-of-conduct" target="_blank" rel="noopener noreferrer">Report a Code of Conduct Concern</a>
    </nav>
  </footer>
HTML

esn_component.set_field(target: :common, name: :scss, value: esn_scss)
esn_component.set_field(target: :common, name: :footer, value: esn_footer_html)
esn_component.save!

unless foundation_theme.child_themes.include?(esn_component)
  foundation_theme.add_relative_theme!(:child, esn_component)
end
puts "  [theme_component] Attached '#{esn_component.name}' (id=#{esn_component.id}) to '#{foundation_theme.name}' (id=#{foundation_theme.id})"

# ------------------------------------------------------------------------------
# 5. Groups ("Only National Boards" + GA CT; optional statutory groups scaffolded)
# ------------------------------------------------------------------------------
puts "\n==> 5. Creating ESN groups..."
ga_ct_group = upsert_group(
  name: "ga_chairing_team",
  full_name: "General Assembly Chairing Team (GA CT)",
  title: "GA Chairing Team",
  bio_raw: "Non-voting team administering the General Assembly and moderating this forum (Statutes Art. 34.2, Art. 50.3; Internal Rules Art. 7.3.1).",
  visibility_level: Group.visibility_levels[:logged_on_users],
  members_visibility_level: Group.visibility_levels[:logged_on_users],
  mentionable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  primary_group: true,
  grant_trust_level: 4
)

nb_group = upsert_group(
  name: "national_boards",
  full_name: "National Boards (ESN NOs)",
  title: "National Board",
  bio_raw: "Verified National Board representatives and NO Delegates of ESN International's National Organisations (Statutes Art. 18.1, Art. 34.1). Auto-grants Trust Level 2.",
  visibility_level: Group.visibility_levels[:logged_on_users],
  members_visibility_level: Group.visibility_levels[:logged_on_users],
  mentionable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:members_mods_and_admins],
  primary_group: true,
  grant_trust_level: 2
)

# Scaffolded statutory oversight groups (empty & no category permissions until explicitly granted)
upsert_group(
  name: "international_board",
  full_name: "International Board (IB) — Optional",
  title: "International Board",
  bio_raw: "Optional statutory group for the International Board (Statutes Art. 34.6, Art. 41). Currently unassigned to categories per the National Boards-only test scope.",
  visibility_level: Group.visibility_levels[:staff],
  members_visibility_level: Group.visibility_levels[:staff],
  mentionable_level: Group::ALIAS_LEVELS[:mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:mods_and_admins]
)

upsert_group(
  name: "audit_commission",
  full_name: "Audit Commission (AC) — Optional",
  title: "Audit Commission",
  bio_raw: "Optional statutory group for the Audit Commission (Statutes Art. 37.7, Art. 56). Currently unassigned to categories per the National Boards-only test scope.",
  visibility_level: Group.visibility_levels[:staff],
  members_visibility_level: Group.visibility_levels[:staff],
  mentionable_level: Group::ALIAS_LEVELS[:mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:mods_and_admins]
)

upsert_group(
  name: "arbitration_board",
  full_name: "Arbitration Board (AB) — Optional",
  title: "Arbitration Board",
  bio_raw: "Optional statutory group for the Arbitration Board (Statutes Art. 58; Code of Conduct Art. 5.3.2). Currently unassigned to categories per the National Boards-only test scope.",
  visibility_level: Group.visibility_levels[:staff],
  members_visibility_level: Group.visibility_levels[:staff],
  mentionable_level: Group::ALIAS_LEVELS[:mods_and_admins],
  messageable_level: Group::ALIAS_LEVELS[:mods_and_admins]
)

# Ensure admin user is in GA CT group
ga_ct_group.add(admin_user) unless ga_ct_group.users.include?(admin_user)

# ------------------------------------------------------------------------------
# 6. Plugin Configuration (using pre-installed Discourse plugins)
# ------------------------------------------------------------------------------
puts "\n==> 6. Configuring GA plugins..."
safe_set(:policy_enabled, true)
safe_set(:create_policy_allowed_groups, "#{Group::AUTO_GROUPS[:staff]}|#{ga_ct_group.id}")
safe_set(:solved_enabled, true)
safe_set(:allow_solved_on_all_topics, false)
safe_set(:assign_enabled, true)
safe_set(:assign_allowed_on_groups, "#{Group::AUTO_GROUPS[:staff]}|#{ga_ct_group.id}")
safe_set(:discourse_templates_enabled, true)
safe_set(:poll_enabled, true)
safe_set(:poll_create_allowed_groups, "#{Group::AUTO_GROUPS[:staff]}|#{ga_ct_group.id}|#{nb_group.id}")
safe_set(:post_voting_enabled, true)
safe_set(:post_voting_comment_enabled, true)
safe_set(:discourse_post_event_enabled, true)
safe_set(:discourse_post_event_allowed_on_groups, "#{Group::AUTO_GROUPS[:staff]}|#{ga_ct_group.id}|#{nb_group.id}")
safe_set(:chat_enabled, false)
safe_set(:discourse_gamification_enabled, false)

# ------------------------------------------------------------------------------
# 7. Data-Minimised Custom User Fields (Inclusive Communication Manual pp. 17-18)
# ------------------------------------------------------------------------------
puts "\n==> 7. Creating custom user fields (NO, Board Role, Optional Pronouns)..."
uf_no = upsert_user_field(
  name: "National Organisation (NO)",
  description: "The ESN National Organisation you represent (e.g. ESN Belgium, ESN Germany). Displayed on your profile and user card to identify your delegation.",
  required: true,
  position: 1
)

uf_role = upsert_user_field(
  name: "National Board Role",
  description: "Your current National Board position or GA Delegate status (e.g. President, National Representative, Voting Delegate).",
  required: true,
  position: 2
)

uf_pronouns = upsert_user_field(
  name: "Preferred Pronouns",
  description: "Optional. Share the personal pronouns you would like others to use (e.g. she/her, he/him, they/them), or leave blank.",
  required: false,
  position: 3
)

# Populate admin's custom fields cleanly
admin_user.custom_fields["user_field_#{uf_no.id}"] = "ESN International (GA Chairing Team)"
admin_user.custom_fields["user_field_#{uf_role.id}"] = "GA Chair"
admin_user.save_custom_fields(true)

# ------------------------------------------------------------------------------
# 8. GA Categories & Permissions (Strictly ga_chairing_team + national_boards)
#    All badge text colours verified >= 4.5:1 WCAG AA contrast!
# ------------------------------------------------------------------------------
puts "\n==> 8. Creating GA categories and permissions..."
FULL        = CategoryGroup.permission_types[:full]
CREATE_POST = CategoryGroup.permission_types[:create_post]
READONLY    = CategoryGroup.permission_types[:readonly]

proposal_template = <<~MD
  **Proposing National Organisation (NO):** [e.g. ESN Country]
  **Document Type (Taxonomy of Documents):** [Statutory Amendment / Internal Rules Amendment / Policy / Strategy / Plan / Concept Note / Guidelines / Recommendations]
  **Target GA Meeting:** [e.g. Spring GA 2027]
  **Statutory / Internal Rules Reference:** [e.g. Statutes Art. 70.1 b) / Internal Rules Art. 71.1]

  ### 1. Summary & Rationale
  *Explain clearly what problem or opportunity this proposal addresses, avoiding unexplained acronyms.*

  ### 2. Proposed Text / Changes
  *Include the exact current wording (if amending an existing document) and the exact proposed wording.*

  ### 3. Pre-Submission Checklist
  - [ ] Checked compliance with the ESN Statutes and Internal Rules.
  - [ ] For Statute / Internal Rules amendments: consulted or scheduled review with the **Language Auditors** (Internal Rules Art. 20.3).
  - [ ] Added descriptive tags (Document Type, GA Cycle, Workflow Status).

  ### 4. Call to Action
  *State clearly what feedback, co-sponsorship, or amendments you are inviting from fellow National Boards, and by what date.*
MD

qa_template = <<~MD
  **National Organisation (NO):** [e.g. ESN Country]
  **Topic Area:** [Registration & Spots / Travel Fund / Reimbursement / Delegates & Proxies / Onboarding / Other]

  ### Question
  *Describe your question clearly and include any relevant dates or document references.*
MD

cat_notices = upsert_category(
  slug: "statutory-notices",
  name: "Statutory Notices & Announcements",
  color: "2E3192",     # ESN Dark Blue
  text_color: "FFFFFF", # 11.15:1 WCAG AAA
  position: 1,
  description: "Official statutory notices published by the General Assembly Chairing Team (GA CT): convening notices (120/60 days), provisional and final agendas (30/7 days), NO voting-weight documents, NO compliance reminders, post-GA reports and minutes (30 days), and Section Consultation / Sections' Initiative / Referendum calls. National Boards may reply to request clarifications.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => CREATE_POST },
  user: admin_user
)

cat_proposals = upsert_category(
  slug: "ga-proposals",
  name: "GA Proposals, Amendments & Elections",
  color: "00AEEF",     # ESN Cyan
  text_color: "000000", # 8.1:1 WCAG AAA
  position: 2,
  description: "Structured preparation for upcoming General Assembly meetings: topic proposals (60–35 days), Statute and Internal Rules amendments (31 days) and sub-amendments (16 days, following Language Auditor consultation under Internal Rules Art. 20.3), non-statutory proposals (31 days), transitional procedures (8 days), statutory candidacies (35 days), and GA/EGM Organising Committee Q&A.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => FULL },
  topic_template: proposal_template,
  user: admin_user
)

cat_consultations = upsert_category(
  slug: "consultations",
  name: "Consultations & Policy Discussion",
  color: "EC008C",     # ESN Magenta
  text_color: "000000", # 5.02:1 WCAG AA
  position: 3,
  description: "Early consultations and strategic discussions on ESN's Vision 2031, Three-Year Strategy 2025–2028, Action Plan 2026–2027, draft policies, concept notes, and Section Consultation / Sections' Initiative topics prior to formal GA motions.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => FULL },
  user: admin_user
)

cat_logistics = upsert_category(
  slug: "ga-logistics-qa",
  name: "GA Logistics, Travel Fund & Q&A",
  color: "F47B20",     # ESN Orange
  text_color: "000000", # 7.6:1 WCAG AAA
  position: 4,
  description: "Practical questions and official answers on GA registration and spot allocation (120/90 days), Delegates and written proxies, the GA Travel Fund, reimbursement procedures (reimbursement.esn.org), and onboarding for new National Board representatives (Internal Rules Art. 7.3.3). Official answers are marked as Solved.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => FULL },
  topic_template: qa_template,
  enable_solved: true,
  user: admin_user
)

cat_nb_exchange = upsert_category(
  slug: "national-boards-exchange",
  name: "National Boards Exchange",
  color: "7AC143",     # ESN Green
  text_color: "000000", # 9.5:1 WCAG AAA
  position: 5,
  description: "Non-statutory peer-to-peer space for National Boards (mirroring national-boards@esn.org in Online Communication in ESN, pp. 5–6): sharing best practices, National Assembly invitations, open calls, training opportunities, and mutual advice — kept separate from statutory GA business.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => FULL },
  user: admin_user
)

cat_reference = upsert_category(
  slug: "governance-reference",
  name: "Governance Reference & Guides",
  color: "2E3192",     # ESN Dark Blue
  text_color: "FFFFFF", # 11.15:1 WCAG AAA
  position: 6,
  description: "Read-only orientation hub maintained by the GA Chairing Team: links to ESN Wiki (canonical document archive), Forum User Guide, Accessibility Statement, and the General Assembly Glossary & Acronym Reference.",
  permissions: { "ga_chairing_team" => FULL, "national_boards" => READONLY },
  user: admin_user
)

cat_ct_private = upsert_category(
  slug: "ga-chairing-team",
  name: "GA Chairing Team (Private)",
  color: "4A4E69",     # Neutral Dark Slate
  text_color: "FFFFFF", # 8.2:1 WCAG AAA
  position: 7,
  description: "Private internal workspace restricted strictly to the General Assembly Chairing Team for agenda preparation, GA task list management (Internal Rules Art. 7.3.2), and moderation coordination.",
  permissions: { "ga_chairing_team" => FULL },
  user: admin_user
)

# Clean up default seeded categories (General, Site Feedback) so homepage stays focused on ESN GA categories
if (general_cat = Category.find_by(slug: "general"))
  general_cat.set_permissions({ "ga_chairing_team" => FULL })
  general_cat.position = 99
  general_cat.save!
  puts "  [category] Restricted legacy 'general' to GA CT only"
end

if (sf_cat = Category.find_by(slug: "site-feedback"))
  if sf_cat.topics.where("id != ?", sf_cat.topic_id.to_i).count == 0
    sf_cat.destroy!
    puts "  [category] Removed unused pre-seeded 'site-feedback' category"
  else
    sf_cat.update_column(:position, 98)
    puts "  [category] Moved 'site-feedback' to bottom (has topics)"
  end
end

# ------------------------------------------------------------------------------
# 9. Tag Groups (Aligned with Taxonomy of Documents in ESN.pdf, pp. 2-9)
# ------------------------------------------------------------------------------
puts "\n==> 9. Creating ESN Tag Groups..."
tag_groups_spec = {
  "ESN Document Type" => %w[
    statutory-amendment internal-rules policy strategy plan
    concept-note guidelines recommendations handbook manual memo
  ],
  "GA Cycle & Area" => %w[
    ga-autumn-2026 ga-spring-2027 between-ga elections
    travel-fund oc-call no-compliance
  ],
  "Workflow Status" => %w[
    draft consultation open-for-amendments final-agenda decided action-required
  ]
}

tag_groups_spec.each do |group_name, tag_names|
  tg = TagGroup.find_or_initialize_by(name: group_name)
  tg.tag_names = tag_names
  tg.save!
  puts "  [tag_group] #{tg.name} (#{tag_names.size} tags)"
end

# ------------------------------------------------------------------------------
# 10. Custom Community Guidelines (/guidelines)
#     Combines Code of Conduct.pdf + Online Communication in ESN (2023) Sec. 4 + Inclusive Communication Manual
# ------------------------------------------------------------------------------
puts "\n==> 10. Updating Community Guidelines (/guidelines)..."
guidelines_raw = <<~MD
  # ESN General Assembly Forum — Community Guidelines & Code of Conduct

  Welcome to the **ESN General Assembly Forum**, the private online workspace for **National Boards** of the Erasmus Student Network (ESN International), administered by the **General Assembly Chairing Team (GA CT)**.

  By participating on this forum, all users agree to uphold the **ESN Code of Conduct**, **ESN Online Etiquette**, and **ESN Inclusive Communication Standards**.

  ---

  ## 1. ESN Code of Conduct

  The ESN Code of Conduct applies to all ESN volunteers, students, and third parties across all ESN-related activities, explicitly including **online communication and official ESN online channels** (*Code of Conduct*, Article 3, p. 2).

  ### Core Behavioural Standards (*Code of Conduct*, Article 2, p. 1)
  - Respect for inherent dignity;
  - Non-discrimination;
  - Full and effective participation and inclusion in ESN;
  - Respect for difference and acceptance as part of human diversity and humanity;
  - Equality and equal treatment.

  ### Zero Tolerance for Discrimination & Prohibited Behaviour (*Code of Conduct*, Articles 4.1–4.2, pp. 2–3)
  Discrimination based on age, disabilities, (chronic) illness, education or socio-economic background, ethics/values/political or religious beliefs, gender (including sex, gender identity, or gender expression), sexual orientation, language and literacy, physical appearance, race/colour/nationality/ethnicity/origin, role or experience within ESN, or choice to consume or not consume alcohol is strictly prohibited.

  Bullying, harassment, intimidation, physical violence, abuse, nuisance, and defamation are strictly prohibited.

  ### Reporting a Suspected Violation (*Code of Conduct*, Article 5.1, pp. 3–4)
  - **Online / Outside Events:** Submit a formal report via [www.esn.org/code-of-conduct](https://www.esn.org/code-of-conduct) or contact the **Arbitration Board** directly at `arbitration-board@esn.org`.
  - **During International Events (such as GAs):** Report in first instance to the event **Point of Contact (PoC)** (or your National Delegate as mediator), followed by a written report via the online form.
  - **Anti-Retaliation Policy (*Article 5.1.4, p. 4*):** Retaliation against anyone who reports a concern or participates in an incident report in good faith is strictly prohibited and subject to sanction.

  ### Moderation vs. Formal Sanctions (*Code of Conduct*, Articles 5.3.1–5.3.2, pp. 4–5)
  - **Operational Forum Moderation (GA CT):** The General Assembly Chairing Team administers this platform (*Internal Rules*, Article 7.3.1, p. 5) and may move off-topic threads, add tags, temporarily hide disruptive posts, or pause heated discussions to preserve constructive debate.
  - **Formal Disciplinary Sanctions (Arbitration Board):** The competence to impose formal international sanctions — including warnings, suspension, or permanent removal of access from ESN International's tools and services — lies **exclusively with the Arbitration Board**.

  ---

  ## 2. ESN Online Etiquette (*Online Communication in ESN*, Section 4, p. 10)

  When posting or replying on this forum, please follow all thirteen ESN Online Etiquette principles:

  1. **Be respectful, kind, and professional** — there is a real volunteer behind every screen.
  2. **Respect others' opinions** — constructive disagreement strengthens GA decisions.
  3. **Maintain a positive tone** — focus on solutions rather than personal criticism.
  4. **Avoid negativity, complaints, and condescending messages.**
  5. **Avoid ALL CAPS and excessive exclamation marks** — they read as shouting.
  6. **Proofread your message** before posting.
  7. **Avoid unexplained abbreviations and online slang** — our community works in English as a second language across many countries.
  8. **Be careful with humour and sarcasm** — tone is easily misunderstood in writing.
  9. **Consider how your message may be perceived** across different cultural contexts.
  10. **Stick to the point and keep posts concise** — clearly state your question or call to action.
  11. **Verify your facts** and cite exact articles or documents where possible.
  12. **Be forgiving** of honest mistakes, especially from newer National Board members.
  13. **Keep statutory matters separate from peer exchange** — post GA business in statutory categories and non-statutory NB exchanges in *National Boards Exchange*.

  ---

  ## 3. Inclusive Communication Standards (*ESN Inclusive Communication Manual*)

  - **Gender-neutral & people-first language** (*pp. 12–16*): Use inclusive phrasing (e.g. "Chair" rather than "Chairman"; "volunteers with disabilities").
  - **Respect personal pronouns** (*p. 18*): Users may optionally share their preferred pronouns on their profile; please respect them when addressing colleagues.
  - **Expand acronyms on first use** (*p. 29*): Write out abbreviations such as *National Organisation (NO)* or *Sections' Initiative (SI)* the first time you use them in a topic, or consult the pinned **GA Glossary**.
  - **Accessible links & images** (*pp. 22–25*): Use descriptive link text (avoid "click here") and add concise alternative text (under 125 characters, without starting with "image of...") to every meaningful image or chart you upload.

  ---

  ## 4. Important Notice on Polls & Post Voting vs. Statutory GA Voting & Live GA Tools

  - **Informal Polls & Post Voting Only:** Polls and **Post Voting** (upvoteable brainstorming/prioritisation threads) on this forum are enabled strictly for **asynchronous between-GA consultations, temperature checks, and idea prioritisation**. They are **non-binding** and do **not** constitute formal General Assembly votes or remote electronic voting under *Statutes_ESN_July2026.pdf* (Articles 38–39, pp. 24–27).
  - **Not for Live GA Questions:** During a live General Assembly meeting, live plenary questions and speakers' interactions are handled through the **GA App** — do not use forum Post Voting for live GA Q&A.
MD

guidelines_topic = Topic.find_by(id: SiteSetting.guidelines_topic_id)
if guidelines_topic && guidelines_topic.first_post
  guidelines_topic.first_post.revise(system_user, { raw: guidelines_raw }, skip_validations: true, bypass_bump: true)
  puts "  [guidelines] Updated topic##{guidelines_topic.id} (/guidelines)"
end

# ------------------------------------------------------------------------------
# 11. Pinned Governance Reference Topics
# ------------------------------------------------------------------------------
puts "\n==> 11. Creating pinned Governance Reference topics..."

upsert_topic(
  title: "Welcome & How to Use the ESN General Assembly Forum",
  category: cat_reference,
  user: admin_user,
  tags: %w[handbook guidelines],
  pinned: true,
  pinned_globally: true,
  raw: <<~MD
    Welcome to the **ESN General Assembly Forum** — a dedicated, private workspace for **National Boards (NBs)** of the Erasmus Student Network (ESN International), administered by the **General Assembly Chairing Team (GA CT)**.

    ## Relationship with Other ESN Communication Tools
    In line with *Online Communication in ESN (2023)* (pp. 3, 5–6):
    - **ESN Wiki (`wiki.esn.org`)** remains the **canonical document archive and information library** for ESN's statutes, policies, minutes, and official records. Always link to official documents hosted on ESN Wiki rather than uploading outdated copies.
    - **This Forum** is designed for **structured discussion, consultation, proposal drafting, Q&A, and statutory notices** — keeping conversations organised, searchable, and traceable across National Board handovers.
    - **Production Authentication Note:** This local test instance uses invite-only accounts. In production, authentication should connect to **ESN Accounts** via OpenID Connect (*Online Communication in ESN*, p. 2) so membership updates automatically with annual NB elections.

    ## Category Guide
    1. **Statutory Notices & Announcements** — Official notices, convening calls, agendas, voting weights, and post-GA minutes published by the GA CT.
    2. **GA Proposals, Amendments & Elections** — Pre-GA topic proposals, Statute/Internal Rules amendment drafts, candidacies, and OC Q&A.
    3. **Consultations & Policy Discussion** — Early feedback on strategies, policies, concept notes, and Section Consultations.
    4. **GA Logistics, Travel Fund & Q&A** — Registration, spot allocation, Travel Fund rules, reimbursements, and new delegate onboarding (official answers marked *Solved*).
    5. **National Boards Exchange** — Non-statutory peer exchange between National Boards (best practices, National Assembly invitations, open calls).
    6. **Governance Reference & Guides** — Read-only guides, Accessibility Statement, and GA Glossary.

    ## Non-Binding Polls & Between-GA Post Voting
    - **Polls** are for **informal consultations and temperature checks** with fixed options.
    - **Post Voting** (available per topic when creating a new topic) is for **asynchronous between-GA brainstorming and prioritisation** — for example, crowdsourcing Small Session themes or ranking National Board best practices, where any NO can add an idea and upvote others.
    - **Live GA Questions Stay in the GA App:** During a live General Assembly, live questions are handled via the **GA App**, not forum Post Voting.
    - Neither Polls nor Post Voting carry NO voting weights or constitute binding General Assembly votes under *Statutes_ESN_July2026.pdf* (Articles 38–39).
  MD
)

upsert_topic(
  title: "Accessibility Statement",
  category: cat_reference,
  user: admin_user,
  tags: %w[guidelines],
  pinned: true,
  raw: <<~MD
    # Accessibility Statement

    In accordance with the **ESN Inclusive Communication Manual** (p. 26) and the **ESN Code of Conduct** (Article 2 — *Full and effective participation and inclusion in ESN*), the **ESN General Assembly Forum** is designed to be accessible to volunteers with disabilities.

    ## Accessibility Measures Implemented
    - **Colour Contrast (WCAG AA/AAA):** Both **ESN Light** (using ESN Dark Blue `#2e3192` for links and primary actions, 11.15:1 contrast on white) and **ESN Dark** (using ESN Cyan `#00aeef`, 7.6:1 contrast on dark slate) are configured to meet or exceed the 4.5:1 contrast ratio recommended in the *ESN Inclusive Communication Manual* (pp. 24–25).
    - **Non-Colour Identifiers:** All categories and statuses combine ESN brand colours with clear text labels so information is never conveyed by colour alone (*p. 24, 29*).
    - **Readable Typography & User Scaling:** Uses clean sans-serif fonts (**Lato** for body text and **Oswald** for headings per *Visual Identity Manual*, p. 9), left-aligned text, and user-adjustable text sizes under **Preferences → Interface → Text Size**.
    - **Keyboard Navigation:** Full keyboard navigation with visible high-contrast focus outlines (*p. 25*).
    - **No Flashing or Autoplay Media:** Visual dividers and banners are strictly static (*p. 26*).
    - **Inclusive Profiles:** Users may optionally display their preferred personal pronouns on their profile and user card (*p. 18*).

    ## Reporting an Accessibility Barrier
    If you encounter any barrier while using this forum — or need GA documents in an alternative accessible format — please message `@ga_chairing_team` or post in **GA Logistics, Travel Fund & Q&A**.
  MD
)

upsert_topic(
  title: "ESN General Assembly Glossary & Acronyms",
  category: cat_reference,
  user: admin_user,
  tags: %w[handbook],
  pinned: true,
  raw: <<~MD
    To ensure clear, inclusive communication for both experienced and newly elected National Board representatives (*ESN Inclusive Communication Manual*, p. 29; *Internal Rules*, Article 7.3.3, p. 5), common General Assembly acronyms are expanded below.

    | Acronym | Full Expansion | Governing Reference |
    |---|---|---|
    | **AB** | **Arbitration Board** — Dispute resolution, binding document interpretation, and international Code of Conduct sanctioning body. | *Statutes*, Arts. 58–62; *Code of Conduct*, Art. 5.3.2 |
    | **AC** | **Audit Commission** — Internal financial and procedural compliance audit body. | *Statutes*, Arts. 53–57; *Internal Rules*, Arts. 4, 9–20 |
    | **EGM** | **Erasmus Generation Meeting** — ESN's annual flagship conference (4 days, at least 2 weeks before Spring GA). | *Events Policy*, pp. 23–28 |
    | **GA** | **General Assembly** — Supreme decision-making body of ESN International, composed of the National Organisations. | *Statutes*, Arts. 34–35 |
    | **GA CT** | **General Assembly Chairing Team** — Non-voting team (GA Chair, GA Administrator, GA Secretary) administering GA work and chairing meetings. | *Statutes*, Arts. 34.2, 50–52; *Internal Rules*, Arts. 5–7 |
    | **IB** | **International Board** — Elected executive board of ESN International (3–6 directors). | *Statutes*, Arts. 41–49 |
    | **IR** | **Internal Rules** — Standing Orders implementing the Statutes. | *Internal Rules*, Art. 1.1 |
    | **NA** | **National Assembly** — Highest decision-making body of a National Organisation. | *Statutes*, Art. 18.2 |
    | **NB** | **National Board** — Elected executive board coordinating a National Organisation. | *Statutes*, Arts. 18.1, 20.1 h) |
    | **NO** | **National Organisation** — National not-for-profit member organisation uniting ESN Sections in one state (or a recognised One-section NO). | *Statutes*, Arts. 18, 22 |
    | **OC** | **Organising Committee** — Local volunteer committee managing event logistics. | *Statutes*, Art. 36.1; *Events Policy*, pp. 5, 7 |
    | **PoC** | **Point of Contact** — First-instance Code of Conduct reporting contacts during international events. | *Code of Conduct*, Art. 5.1.1 |
    | **SI** | **Sections' Initiative** — Procedure allowing ESN Sections to place topics on a GA agenda (10% / 25% thresholds). | *Internal Rules*, Art. 32 |
    | **TFR** | **Travel Fund Rules** — Rules governing travel reimbursement support for NO representatives attending GAs. | *Travel Fund Rules (GA 2022)*; *Internal Rules*, Art. 7.3.6 |
    | **VIM** | **Visual Identity Manual** — Official ESN brand guidelines for colours, logos, and typography. | *Visual Identity Manual VIM* |
  MD
)

# ------------------------------------------------------------------------------
# 12. Demo National Board Accounts & Realistic Sample GA Topics (for testing)
# ------------------------------------------------------------------------------
puts "\n==> 12. Seeding demo National Board test accounts & sample GA topics..."

def upsert_demo_user(username:, name:, email:, password:, group:, uf_no:, no_val:, uf_role:, role_val:, uf_pronouns:, pronouns_val:)
  u = User.find_by(username: username)
  unless u
    u = User.create!(
      username: username,
      name: name,
      email: email,
      password: password,
      active: true,
      approved: true,
      trust_level: TrustLevel[2]
    )
    u.email_tokens.update_all(confirmed: true)
  end
  group.add(u) unless group.users.include?(u)
  u.custom_fields["user_field_#{uf_no.id}"] = no_val
  u.custom_fields["user_field_#{uf_role.id}"] = role_val
  u.custom_fields["user_field_#{uf_pronouns.id}"] = pronouns_val if pronouns_val.present?
  u.save_custom_fields(true)
  puts "  [demo_user] @#{u.username} (#{no_val} — #{role_val})"
  u
end

demo_be = upsert_demo_user(
  username: "nb_demo_belgium",
  name: "Alex Janssens (Demo)",
  email: "nb.belgium@localhost.test",
  password: "EsnDemoPassword2026!",
  group: nb_group,
  uf_no: uf_no, no_val: "ESN Belgium",
  uf_role: uf_role, role_val: "National Representative (Voting Delegate)",
  uf_pronouns: uf_pronouns, pronouns_val: "they/them"
)

demo_de = upsert_demo_user(
  username: "nb_demo_germany",
  name: "Hannah Weber (Demo)",
  email: "nb.germany@localhost.test",
  password: "EsnDemoPassword2026!",
  group: nb_group,
  uf_no: uf_no, no_val: "ESN Germany",
  uf_role: uf_role, role_val: "President",
  uf_pronouns: uf_pronouns, pronouns_val: "she/her"
)

# Sample 1: Convening Notice with discourse-policy acknowledgement & local-dates timeline
upsert_topic(
  title: "[Sample] Convening Notice & Statutory Deadlines — Spring General Assembly 2027",
  category: cat_notices,
  user: admin_user,
  tags: %w[ga-spring-2027 action-required memo],
  raw: <<~MD
    > *Note: This is a demonstration topic illustrating how the GA Chairing Team can publish statutory notices with local-timezone deadlines and National Board read-acknowledgements.*

    Dear National Boards,

    In accordance with *Statutes_ESN_July2026.pdf* (Article 37.4, p. 24) and *Events Policy.pdf* (pp. 11–13), please find below the indicative statutory timeline ahead of **Spring General Assembly 2027** (example Day 1: [date=2027-04-22 timezone="Europe/Brussels"]).

    ## Key Statutory Milestones (Displayed in Your Local Timezone)
    - **120 calendar days before GA:** Convening Notice issued & GA registration opens (`200`-participant cap) — [date=2026-12-23 timezone="Europe/Brussels"]
    - **90 calendar days before GA:** Vacancy notice for IB, GA CT, AC, and AB positions (*Statutes* Art. 42.1) & registration closes — [date=2027-01-22 timezone="Europe/Brussels"]
    - **60 calendar days before GA:** IB Statute/Internal Rules amendments distributed & GA topic proposal window opens — [date=2027-02-21 timezone="Europe/Brussels"]
    - **35 calendar days before GA:** Statutory candidacies (*Statutes* Art. 42.3) & topic proposal window close — [date=2027-03-18 timezone="Europe/Brussels"]
    - **31 calendar days before GA:** Deadline for NO Statute/Internal Rules amendments and general proposals (*Statutes* Arts. 70.1 b), 71.1, 72.1) — [date=2027-03-22 timezone="Europe/Brussels"]
    - **30 calendar days before GA:** Provisional Agenda, supporting documents, and voting-weight reference date (*Statutes* Arts. 37.5, 38.3) — [date=2027-03-23 timezone="Europe/Brussels"]
    - **16 calendar days before GA:** Amendments to initial amendments due (after consultation with **Language Auditors**, *Internal Rules* Art. 20.3) — [date=2027-04-06 timezone="Europe/Brussels"]
    - **7 calendar days before GA:** Final Agenda, transitional procedures, and NO voting-weight document sent — [date=2027-04-15 timezone="Europe/Brussels"]

    ## Action Required by National Boards
    Please confirm below that your National Board has received this convening notice and noted the statutory deadlines.

    [policy groups="national_boards" accept="Acknowledge Receipt" revoke="Undo" reminder="weekly"]
    Our National Board has reviewed the Spring GA 2027 convening notice and statutory submission deadlines.
    [/policy]
  MD
)

# Sample 2: Draft Amendment from a National Board using the proposal structure
upsert_topic(
  title: "[Sample] Draft Internal Rules Amendment — Pre-GA Online Consultation Period",
  category: cat_proposals,
  user: demo_be,
  tags: %w[internal-rules ga-spring-2027 draft consultation],
  raw: <<~MD
    > *Note: This is a demonstration topic illustrating how a National Board submits a structured pre-GA amendment draft for peer feedback.*

    **Proposing National Organisation (NO):** ESN Belgium
    **Document Type (Taxonomy of Documents):** Internal Rules Amendment
    **Target GA Meeting:** Spring GA 2027
    **Statutory / Internal Rules Reference:** *Statutes_ESN_July2026.pdf*, Article 71.1 (p. 42)

    ### 1. Summary & Rationale
    To improve preparation quality and reduce last-minute floor amendments, we propose establishing a standard 14-day pre-GA online feedback window on this forum for all non-urgent policy and Internal Rules proposals before the 31-day statutory submission deadline.

    ### 2. Proposed Text / Changes
    Draft wording to be refined following National Board feedback in this thread and subsequently reviewed with the **Language Auditors** for English–French correspondence (*Internal Rules_ESN_July2026.pdf*, Article 20.3, p. 9).

    ### 3. Pre-Submission Checklist
    - [x] Checked alignment with the ESN Statutes (*Statutes_ESN_July2026.pdf*, Art. 71).
    - [ ] Language Auditors review scheduled prior to final submission.
    - [x] Added Taxonomy, GA Cycle, and Status tags.

    ### 4. Informal Temperature Check *(Non-Binding)*
    [poll type=regular results=always chartType=bar]
    # Would your National Board support piloting a structured 14-day pre-GA feedback window?
    * Yes — would help our National Board prepare
    * Yes, with modifications (please comment below)
    * Unsure / need more detail
    * No — prefer to keep current informal timelines
    [/poll]
  MD
)

# Sample 3: Q&A topic with GA CT official Solved answer flagging the 2022 TFR vs 2025 EP conflict
qa_topic = upsert_topic(
  title: "[Sample] Travel Fund Application Window and Reimbursement Steps for GA Delegates",
  category: cat_logistics,
  user: demo_de,
  tags: %w[travel-fund ga-spring-2027],
  raw: <<~MD
    > *Note: This is a demonstration Q&A topic showing the Solved workflow in GA Logistics, Travel Fund & Q&A.*

    **National Organisation (NO):** ESN Germany
    **Topic Area:** Travel Fund & Reimbursement

    ### Question
    Could the General Assembly Chairing Team clarify which application deadline applies to the GA Travel Fund and what steps delegates must follow after the GA to receive reimbursement?
  MD
)

if qa_topic.posts.count == 1
  reply = PostCreator.create!(
    admin_user,
    topic_id: qa_topic.id,
    raw: <<~MD,
      Thank you for raising this, @nb_demo_germany! Here is the current guidance based on the official documents:

      1. **Travel Fund Application Window (Flagged Document Conflict):**
         - *Travel Fund Rules - GA 2022.pdf* (p. 6) states that applications open with event registration or at least 60 days before Day 1 and close with registration (no later than 30 days before Day 1).
         - However, *Events Policy.pdf* (April 2025, pp. 11–12) sets GA registration at **120 to 90 days** before Day 1.
         - Because the 2025 Events Policy is more recent at the same norm level (*Statutes_ESN_July2026.pdf*, Art. 68.6, p. 41), the GA CT and Treasurer will always announce the exact harmonised Travel Fund opening and closing dates in **Statutory Notices & Announcements** alongside registration opening.

      2. **Post-GA Reimbursement Steps (*Reimbursement rules.pdf*, pp. 1–7):**
         - Submit all travel receipts, boarding passes/tickets, and invoices in a single claim via **`reimbursement.esn.org`** (logged in with your ESN Account) within **14 days** after the GA.
         - Wait for validation (within **14 days**).
         - Sign and upload the validated PDF digitally within **7 days** (or post originals to ESN HQ in Brussels within **14 days**).
         - Payment is issued within **20 days** of receiving all complete documents.
    MD
    skip_validations: true
  )
  # Mark reply as Accepted Answer (Solved)
  if defined?(DiscourseSolved) && DiscourseSolved.respond_to?(:accept_answer!)
    DiscourseSolved.accept_answer!(reply, admin_user)
    puts "  [solved] Marked GA CT reply post##{reply.id} as Solved"
  end
end

# Sample 4: Internal GA CT checklist topic in private workspace
upsert_topic(
  title: "[Sample] GA Chairing Team — Pre-GA Preparation Task List",
  category: cat_ct_private,
  user: admin_user,
  tags: %w[ga-spring-2027 no-compliance],
  raw: <<~MD
    Internal coordination topic for the General Assembly Chairing Team (*Internal Rules_ESN_July2026.pdf*, Article 7.3.2, p. 5 — maintaining and monitoring the GA task list).

    - [ ] Coordinate NO Duties compliance review with the Vice President for Governance ahead of **31 January 2027** (*Action Plan 2026–2027*, Action 3.15, p. 13).
    - [ ] Confirm GA registration dates and Travel Fund window with IB Treasurer.
    - [ ] Publish 120-day Convening Notice in **Statutory Notices & Announcements**.
    - [ ] Prepare onboarding guide for newly elected National Board representatives (*Internal Rules*, Art. 7.3.3, p. 5).
  MD
)

puts "\n==> ESN General Assembly Discourse setup completed successfully!"
puts "    URL: http://127.0.0.1:3000"
puts "    Admin: admin (admin@localhost.test)"
puts "    Demo NB accounts: nb_demo_belgium / nb_demo_germany (Password: EsnDemoPassword2026!)"
