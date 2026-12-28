# ESN International Accounts OAuth 2.0 Setup

This forum uses Discourse's official bundled **`discourse-oauth2-basic`** plugin configured against **ESN Accounts** (`https://accounts.esn.org/oauth`), following the exact endpoints, scope, and UserInfo claims used in [Piratepie/GA-app](https://github.com/Piratepie/GA-app) (derived from ESNscope by ESN Hungary).

## Pre-Configured ESN Accounts Endpoints & Mappings

| Discourse Setting | Value |
|---|---|
| `oauth2_enabled` | `true` |
| `oauth2_button_title` | `with ESN Accounts` |
| `oauth2_authorize_url` | `https://accounts.esn.org/oauth/authorize` |
| `oauth2_token_url` | `https://accounts.esn.org/oauth/token` (`POST`, form body) |
| `oauth2_scope` | `oauth2_access_to_profile_information` |
| `oauth2_user_json_url` | `https://accounts.esn.org/oauth/v2/userinfo` (`GET`) |
| `oauth2_json_user_id_path` | `sub` |
| `oauth2_json_username_path` | `preferred_username` |
| `oauth2_json_name_path` | `name` |
| `oauth2_json_email_path` | `email` |
| `oauth2_json_email_verified_path` | `email_verified` |
| `oauth2_json_avatar_path` | `picture` |

## Redirect / Callback URL to Register with ESN International (WPA)

- **Local development:** `http://localhost:3000/auth/oauth2_basic/callback`
- **Production:** `https://<your-forum-domain>/auth/oauth2_basic/callback`

## Adding Your Client ID & Client Secret

No real credentials are committed to this repository. To activate real ESN Accounts logins, either:

1. **Via Discourse Admin UI:** Go to **Admin → Settings → Login**, filter by `oauth2`, and replace `oauth2_client_id` and `oauth2_client_secret` with the credentials issued by ESN International's Web Project Administrator (`wpa@esn.org`).
2. **Via CLI Script (`scripts/configure_esn_oauth.rb`):**
   ```bash
   docker cp scripts/configure_esn_oauth.rb discourse_dev:/tmp/configure_esn_oauth.rb
   docker exec -u discourse \
     -e ESN_OAUTH_CLIENT_ID="your-client-id" \
     -e ESN_OAUTH_CLIENT_SECRET="your-client-secret" \
     discourse_dev bash -lc "cd /src && bundle exec rails runner /tmp/configure_esn_oauth.rb"
   ```

*Note: Local demo logins (`enable_local_logins: true`) remain enabled alongside ESN Accounts OAuth for testing; in production you can disable `enable_local_logins` once ESN Accounts OAuth is verified.*
