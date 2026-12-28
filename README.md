# ESN General Assembly Discourse Demo

A self-contained, GitHub-ready demo package (~15.9 MB) of the **ESN General Assembly Forum** prototype built on **Discourse**, branded to the official **ESN Visual Identity Manual (VIM)** and **ESN Inclusive Communication Manual**, and populated with **110 multi-level ESN accounts**, **511 topics**, **2,029 posts**, **121 polls**, **31 collaborative Wikis**, **38 active Assignments**, **16 real-time Chat & DM channels (61 messages)**, and **11 formal Private Message threads**.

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

### 1. Local Section Level *(44 Strictly Isolated Community Volunteers — Zero GA Access)*
Each local section account belongs to **exactly one** `community_*` group across Europe (Education, BFC, HRN, T&A, Communication, or IT) so they only see their own community:

| Organisation & Role | Username | Password |
|---|---|---|
| **ESN Madrid** *(Local Education Coordinator)* | `local_comm_madrid` | `EsnDemoPassword2026!` |
| **ESN Krakow** *(Local Communication Manager)* | `local_comm_krakow` | `EsnDemoPassword2026!` |
| **ESN Utrecht** *(Local Inclusion Officer)* | `local_comm_utrecht` | `EsnDemoPassword2026!` |
| **ESN Bologna** *(Local Webmaster)* | `local_comm_bologna` | `EsnDemoPassword2026!` |
| **ESN Charles University** *(Local Partnerships — BFC)* | `local_bfc_prague` | `EsnDemoPassword2026!` |
| **ESN Lisboa** *(Local Trainer — T&A)* | `local_ta_lisbon` | `EsnDemoPassword2026!` |
| **ESN Reykjavík** *(Local Digital Tools Lead — IT)* | `local_it_reykjavik` | `EsnDemoPassword2026!` |
*(Plus 37 more isolated local section volunteers across Ghent, Graz, Leuven, Tallinn, Bordeaux, Thessaloniki, Munich, Palermo, Gdańsk, Coimbra, Bratislava, Ljubljana, Zagreb, Belgrade, Brno, Uppsala, Aarhus, Zürich, Vienna, Cork, Debrecen, Sofia, Tartu, Seville, Porto, Antwerp, Köln, Milan, Warsaw, Tampere, Lyon, Bucharest, Vilnius, Ankara, Split, Riga, and Helsinki.)*

### 2. National Level *(42 National Boards — Full GA & Peer Exchange Access)*
Password for all National Board accounts: **`EsnDemoPassword2026!`**
- Covers 42 ESN National Organisations (`nb_demo_belgium`, `nb_demo_germany`, `nb_demo_spain`, `nb_demo_netherlands`, `nb_demo_greece`, `nb_demo_poland`, `nb_demo_italy`, `nb_demo_sweden`, `nb_demo_france`, `nb_demo_portugal`, `nb_demo_czechia`, `nb_demo_finland`, `nb_demo_austria`, `nb_demo_ireland`, `nb_demo_hungary`, `nb_demo_estonia`, `nb_demo_denmark`, `nb_demo_norway`, `nb_demo_switzerland`, `nb_demo_croatia`, `nb_demo_romania`, `nb_demo_lithuania`, `nb_demo_slovenia`, `nb_demo_turkiye`, `nb_demo_bulgaria`, `nb_demo_cyprus`, `nb_demo_georgia`, `nb_demo_iceland`, `nb_demo_latvia`, `nb_demo_liecht`, `nb_demo_luxembourg`, `nb_demo_malta`, `nb_demo_mkd`, `nb_demo_serbia`, `nb_demo_slovakia`, `nb_demo_ukraine`, `nb_demo_uk`, `nb_demo_azerbaijan`, `nb_demo_armenia`, `nb_demo_bosnia`, `nb_demo_albania`, `nb_demo_moldova`).

### 3. ESN International Level *(Statutory Bodies, Community Managers & Support Structures)*
| Body / Structure | Demo Account(s) | Password |
|---|---|---|
| **GA Chairing Team** *(Admins & Moderators)* | `admin` (`admin@localhost.test`), `ga_administrator`, `ga_secretary` | `LocalAdmin123456!` *(admin)* / `EsnDemoPassword2026!` *(others)* |
| **International Board (IB)** | `ib_president`, `ib_treasurer`, `ib_comms`, `ib_vp_dev`, `sir_pixelot` *(WPA)*, `baroness_gavelina` *(VPG)* | `EsnDemoPassword2026!` |
| **Audit Commission (AC)** | `ac_main_auditor`, `ac_procedural` | `EsnDemoPassword2026!` |
| **Arbitration Board (AB)** | `ab_main_arbitrator` | `EsnDemoPassword2026!` |
| **Community Managers & Support Structures** | `cm_bfc`, `cm_comms`, `cm_hrn`, `cm_ta`, `cm_it`, `ss_edu_cm`, `ss_comcom_chair`, `ss_fico_chair`, `ss_rst_coord`, `ss_ice_chair`, `it_demo_dev_nl`, `it_demo_webmaster_es` | `EsnDemoPassword2026!` |

### 30-Second Permission Isolation Walkthrough
1. Log in as **`local_comm_bologna`** (`community_it` only) → verify you see **only `General` (shared ESN lounge) and `ESN Communities → IT`** (cannot see Communication, Education, BFC, HRN, T&A, or any GA/NB categories).
2. Log in as **`local_comm_madrid`** (`community_education` only) → verify you see **only `ESN Communities → Education (EduCom)`**.
3. Log in as **`nb_demo_italy`** (`national_boards` + `community_comms`) → verify you see all **6 GA & National Board categories + `Communication` only** among communities (zero IT, Education, BFC, HRN, or T&A leakage).
4. Log in as **`admin`** → inspect moderation tools, Policy acknowledgement trackers, Staff Assignments, Wiki revision controls, ESN Accounts OAuth 2.0 settings, and ESN VIM theme settings.

### ESN International Accounts OAuth 2.0
The login screen is pre-configured with **`Log in with ESN Accounts`** (`discourse-oauth2-basic` against `https://accounts.esn.org/oauth`). See [OAUTH_SETUP.md](OAUTH_SETUP.md) for the exact endpoints, scope, UserInfo mappings, callback URL, and how to plug in your Client ID and Client Secret.

---

## Guided Tour of Flagship Threads & Features

- **ESN Visual Identity & WCAG Accessibility:** Official ESN primary logotype (Light & Dark variants), standalone ESN Star icons, static five-colour ESN brand bar, built-in **Lato** + **Oswald** typography, and **ESN Light (WCAG AAA `#2e3192`)** + **ESN Dark (`#00aeef`)** colour schemes.
- **Topic `#18` — Collaborative Wiki Co-Drafting (`18 posts`):** Multi-NO co-editing across **5 tracked Wiki revisions** (Post `#5`), inline quotes, footnotes, collapsible diff drawer, checklist, rhetorical poll, and embedded illustration.
- **Visual Category Grouping (Official `discourse-category-groups-component` + ESN Communities Subgroups):**
  - `/categories` is visually split into **3 clear ESN governance zones** (*From ESN International & Board*, *Inside the General Assembly (GA-Only)*, *Outside the General Assembly (Communities & Network)*) plus *Staff & Administration (Internal)*, with an extra link row to `/guidelines`.
  - `/c/esn-communities/14` groups the 6 isolated communities into **3 matching visual sections** (*Student Impact & Programmes*, *Network & Financial Operations*, *Brand, Communications & Digital*) while hiding empty sections per user role.
- **Real-Time Chat, DM Channels & Group Inboxes (`/chat`, `/u/admin/messages`, `/g/ga_chairing_team/messages`):**
  - **10 real-time Chat DM channels** (5 one-on-one DMs with `@admin` + 5 multi-person Group DMs), **6 Category Chat channels** (inheriting strict per-category permissions), and **11 formal Private Message threads** including 3 confidential `ga_chairing_team` Group Inbox requests.
- **Topic `#29` — 82-Post GA Mega-Thread (4+ Full Discourse Pages):** Travel Fund Rules Reform debate with **45 unique participants** (all 42 NOs + GA CT), threaded quote-replies, budget-neutral 3-Tier Distance & Green Travel simulation table, mid-thread compromise poll, **3 Post-Level Assignments** (`#50`, `#57`, `#60`), and 11 formal NO co-sponsor sign-ons.
- **Discourse Assign Showcase (`38 active assignments`):** Full **`New` / `In Progress` / `Done`** status badges across 35 Topic assignments, 3 Post-level assignments inside `#29`, and 2 Group assignments (`@ga_chairing_team` on `#231` and `@community_it` on `#213`).
- **`General` Lounge (`32 topics`):** Shared network-wide watercooler open to all logged-in ESN members (`trust_level_0`) with introductions, personal Erasmus stories, city hidden gems, comfort-food & travel polls, and collaborative Wikis.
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
- `backup/discourse_development.dump` (`~8.3 MB`) — Complete PostgreSQL dump of the 110-user / 511-topic / 2,029-post / 121-poll / 31-Wiki / 38-assignment / 16-chat-channel / Category Groups demo.
- `backup/uploads.tar.gz` (`~7.6 MB`) — All official ESN logos, 108+ custom avatars, and 4 embedded visuals.
- `scripts/` — Reproducible Ruby setup, isolation, OAuth 2.0, Assign showcase, mega-thread, DM/Chat, Category/Subcategory Groups, and Wave 1–5 seeding scripts.
- `start-demo.sh` / `start-demo.ps1` — Automated restore & launch scripts.
- **Upgrade-Safe Design:** Zero core Discourse code edits; uses only official bundled plugins and database/theme settings, so production upgrades run via one click in Admin → Upgrade (or `./launcher rebuild app` for major releases).
