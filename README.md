# ESN General Assembly Discourse Demo

A self-contained, GitHub-ready demo package (~10.7 MB) of the **ESN General Assembly Forum** prototype built on **Discourse**, branded to the official **ESN Visual Identity Manual (VIM)** and **ESN Inclusive Communication Manual**, and populated with **38 multi-level ESN accounts**, **90 topics**, and **254 posts**.

> **Privacy & Anonymisation Notice:** All demo user accounts, email addresses (`*@localhost.test`), profile details, avatars, and contact signatures in this snapshot are 100% fictional and anonymised. No real personal data is included.

---

## Quick Start (Run Locally in ~2 Minutes)

### Prerequisites
- **Docker Desktop** (running)
- **Git**
- *(Windows users: WSL2 enabled, as recommended by Discourse's official Docker dev setup)*

### Option A: macOS, Linux, or Windows WSL2 (Recommended)
```bash
git clone https://github.com/Piratepie/esn-ga-discourse-demo.git
cd esn-ga-discourse-demo
chmod +x start-demo.sh
./start-demo.sh
```

### Option B: Windows PowerShell (if `discourse_dev` is already set up)
```powershell
.\start-demo.ps1
```

Once running, open **`http://localhost:3000`** in your browser *(MailHog test email inbox is available at `http://localhost:8025`)*.

---

## Multi-Level Demo Accounts (Try Switching Roles!)

Because the forum is a **private, login-required workspace**, sign in with any of the accounts below to experience ESN's three organisational levels and strict role-based isolation:

### 1. Local Section Level *(Community-Only — Zero GA Access)*
| Organisation & Role | Username | Password |
|---|---|---|
| **ESN Madrid** *(Local Education Coordinator)* | `local_comm_madrid` | `EsnDemoPassword2026!` |
| **ESN Krakow** *(Local Communication Manager)* | `local_comm_krakow` | `EsnDemoPassword2026!` |
| **ESN Utrecht** *(Local Inclusion Officer)* | `local_comm_utrecht` | `EsnDemoPassword2026!` |
| **ESN Bologna** *(Local Webmaster)* | `local_comm_bologna` | `EsnDemoPassword2026!` |

### 2. National Level *(16 National Boards — Full GA & Peer Exchange Access)*
Password for all National Board accounts: **`EsnDemoPassword2026!`**
- `nb_demo_belgium` (*ESN Belgium*), `nb_demo_germany` (*ESN Germany*), `nb_demo_spain` (*ESN Spain*), `nb_demo_netherlands` (*ESN The Netherlands*), `nb_demo_greece` (*ESN Greece*), `nb_demo_poland` (*ESN Poland*), `nb_demo_italy` (*ESN Italy*), `nb_demo_sweden` (*ESN Sweden*), `nb_demo_france` (*ESN France*), `nb_demo_portugal` (*ESN Portugal*), `nb_demo_czechia` (*ESN Czech Republic*), `nb_demo_finland` (*ESN Finland*), `nb_demo_austria` (*ESN Austria*), `nb_demo_ireland` (*ESN Ireland*), `nb_demo_hungary` (*ESN Hungary*), `nb_demo_estonia` (*ESN Estonia*).

### 3. ESN International Level *(Statutory Bodies & Support Structures)*
| Body / Structure | Demo Account(s) | Password |
|---|---|---|
| **GA Chairing Team** *(Admins & Moderators)* | `admin` (`admin@localhost.test`), `ga_administrator`, `ga_secretary` | `LocalAdmin123456!` *(admin)* / `EsnDemoPassword2026!` *(others)* |
| **International Board (IB)** | `ib_president`, `ib_treasurer`, `ib_comms`, `ib_vp_dev`, `sir_pixelot` *(WPA)*, `baroness_gavelina` *(VPG)* | `EsnDemoPassword2026!` |
| **Audit Commission (AC)** | `ac_main_auditor`, `ac_procedural` | `EsnDemoPassword2026!` |
| **Arbitration Board (AB)** | `ab_main_arbitrator` | `EsnDemoPassword2026!` |
| **Support Structures** | `ss_comcom_chair` *(ComCom)*, `ss_fico_chair` *(FICO)*, `ss_rst_coord` *(RST)*, `ss_edu_cm` *(Education CM)* | `EsnDemoPassword2026!` |

### 30-Second Permission Isolation Walkthrough
1. Log in as **`local_comm_bologna`** (`community_it` only) → verify you see **only `ESN Communities → IT`** (cannot see Communication, Education, BFC, HRN, T&A, or any GA/NB categories).
2. Log in as **`local_comm_madrid`** (`community_education` only) → verify you see **only `ESN Communities → Education (EduCom)`**.
3. Log in as **`nb_demo_italy`** (`national_boards` + `community_comms`) → verify you see all **6 GA & National Board categories + `Communication` only** among communities (zero IT, Education, BFC, HRN, or T&A leakage).
4. Log in as **`admin`** → inspect moderation tools, Policy acknowledgement trackers, Staff Assignments, Wiki revision controls, ESN Accounts OAuth 2.0 settings, and ESN VIM theme settings.

### ESN International Accounts OAuth 2.0
The login screen is pre-configured with **`Log in with ESN Accounts`** (`discourse-oauth2-basic` against `https://accounts.esn.org/oauth`). See [OAUTH_SETUP.md](OAUTH_SETUP.md) for the exact endpoints, scope, UserInfo mappings, callback URL, and how to plug in your Client ID and Client Secret.

---

## Guided Tour of Flagship Threads & Features

- **ESN Visual Identity & WCAG Accessibility:** Official ESN primary logotype (Light & Dark variants), standalone ESN Star icons, static five-colour ESN brand bar, built-in **Lato** + **Oswald** typography, and **ESN Light (WCAG AAA `#2e3192`)** + **ESN Dark (`#00aeef`)** colour schemes.
- **Topic `#18` — Collaborative Wiki Co-Drafting (`18 posts`):** Multi-NO co-editing across **5 tracked Wiki revisions** (Post `#5`), inline quotes, footnotes, collapsible diff drawer, checklist, rhetorical poll, and embedded illustration.
- **Topic `#29` — Travel Fund Rules Reform Debate (`15 posts`):** Multi-country compromise negotiation with comparison tables, a second Collaborative Wiki draft (Post `#12`), click-to-reveal spoilers, poll chart, and embedded illustration.
- **Topic `#32` (`15 posts`) & `#33` (`14 posts`):** Semi-Virtual GA & Article 38.13 safeguards and candid Mailing Lists vs. Forum feedback with spoilers, polls, and visuals.
- **Topics `#89`–`/t/94` — Five Multi-Layered Showcase Threads:**
  - `/t/89` — *2027 Annual Budget Overview & Line-Item Q&A* (EUR budget variance table, IB Treasurer, AC, FICO, NO Treasurers)
  - `/t/90` — *Statutory Amendment Walkthrough (Statutes Art. 70)* (quorum & majority thresholds table, Language Auditors checklist, readiness poll)
  - `/t/91` — *EGM 2027 OC Online Candidacy Presentation Call* (Event RSVP + Policy acknowledgement)
  - `/t/92` — *Collaborative Wiki Template: Annual NO GA Report* (editable Wiki template under Statutes Art. 20.1 f)(i))
  - `/t/94` — *Action Plan 2026–2027 Mid-Term Accountability Tracker* (status table across Actions 2.5, 3.6, 3.15, and 5.20, Event RSVP, and priority pulse poll)
- **Topics `#85`–`/t/87` (`ESN Communities`):** Local Section + Support Structure collaboration (Education welcome surveys, ComCom VIM contrast clinic, FICO & RST corner).
- **Topics `#19`, `#26`, `#30`, `#81`, `#82`:** Authoritative GA CT Q&As highlighted with **Discourse Solved**.
- **Topic `#88` (`Governance Reference & Guides`) & `/guidelines`:** Role-Based Permissions, Email Digests & Mobile App guide plus custom ESN Code of Conduct & 13 Online Etiquette rules.

---

## Package Contents & Upgrade Notes
- `backup/discourse_development.dump` (`~6.5 MB`) — Complete PostgreSQL dump of the 38-user / 90-topic / 254-post demo.
- `backup/uploads.tar.gz` (`~4.2 MB`) — All official ESN logos, 36 custom avatars, and 4 embedded visuals.
- `start-demo.sh` / `start-demo.ps1` — Automated restore & launch scripts.
- **Upgrade-Safe Design:** Zero core Discourse code edits; uses only official bundled plugins and database/theme settings, so production upgrades run via one click in Admin → Upgrade (or `./launcher rebuild app` for major releases).
