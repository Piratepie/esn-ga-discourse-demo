# frozen_string_literal: true
# ==============================================================================
# Configure ESN International Accounts OAuth 2.0 Login in Discourse
# Uses the bundled `discourse-oauth2-basic` plugin with the exact ESN Accounts
# endpoints, scope, and UserInfo JSON mappings verified from Piratepie/GA-app
# (derived from ESNscope by ESN Hungary).
#
# Credentials:
#   Pass real credentials via environment variables ESN_OAUTH_CLIENT_ID and
#   ESN_OAUTH_CLIENT_SECRET, or set them in Admin -> Settings -> Login (oauth2_*).
#   Local demo logins remain enabled alongside ESN Accounts OAuth for testing.
# ==============================================================================

puts "==> Configuring ESN Accounts OAuth 2.0 login (discourse-oauth2-basic)..."

client_id     = ENV["ESN_OAUTH_CLIENT_ID"].to_s.strip
client_secret = ENV["ESN_OAUTH_CLIENT_SECRET"].to_s.strip
oauth_base    = (ENV["ESN_OAUTH_URL"].to_s.strip.empty? ? "https://accounts.esn.org/oauth" : ENV["ESN_OAUTH_URL"].to_s.strip).chomp("/")

settings = {
  oauth2_button_title:             "with ESN Accounts",
  oauth2_client_id:                client_id.empty? ? "REPLACE_WITH_ESN_OAUTH_CLIENT_ID" : client_id,
  oauth2_client_secret:            client_secret.empty? ? "REPLACE_WITH_ESN_OAUTH_CLIENT_SECRET" : client_secret,
  oauth2_authorize_url:            "#{oauth_base}/authorize",
  oauth2_token_url:                "#{oauth_base}/token",
  oauth2_token_url_method:         "POST",
  oauth2_send_auth_body:           true,
  oauth2_send_auth_header:         false,
  oauth2_scope:                    "oauth2_access_to_profile_information",
  oauth2_fetch_user_details:       true,
  oauth2_user_json_url:            "#{oauth_base}/v2/userinfo",
  oauth2_user_json_url_method:     "GET",
  oauth2_json_user_id_path:        "sub",
  oauth2_json_username_path:       "preferred_username",
  oauth2_json_name_path:           "name",
  oauth2_json_email_path:          "email",
  oauth2_json_email_verified_path: "email_verified",
  oauth2_json_avatar_path:         "picture",
  oauth2_email_verified:           false,
  oauth2_overrides_email:          true,
  enable_local_logins:             true,
  oauth2_enabled:                  true
}

settings.each do |k, v|
  if SiteSetting.respond_to?("#{k}=")
    SiteSetting.send("#{k}=", v)
    display = k.to_s.include?("secret") ? "[REDACTED]" : v.inspect
    puts "  [oauth2] #{k} = #{display}"
  else
    puts "  [skip] SiteSetting.#{k} not available"
  end
end

puts "\n==> ESN Accounts OAuth 2.0 configured!"
puts "    Callback URL (local):      http://localhost:3000/auth/oauth2_basic/callback"
puts "    Callback URL (production): https://<your-forum-domain>/auth/oauth2_basic/callback"
puts "    Note: Replace client_id & client_secret in Admin -> Settings -> Login with your ESN Accounts credentials."
