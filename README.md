# ESN General Assembly Discourse Demo

A self-contained, GitHub-ready demo package (~8.6 MB) of the **ESN General Assembly Forum** prototype built on **Discourse**, branded to the official **ESN Visual Identity Manual (VIM)** and **ESN Inclusive Communication Manual**, and pre-populated with realistic multi-country National Board discussions.

> **Privacy & Anonymisation Notice:** All demo user accounts, email addresses (`*@localhost.test`), profile details, and contact signatures in this snapshot are 100% fictional and anonymised. No real personal data is included.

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

## Demo Login Credentials

Because the forum is configured as a **private, login-required General Assembly workspace**, sign in with any of these demo accounts:

| Role | Username / Email | Password |
|---|---|---|
| **GA Chair (Admin / Moderator)** | `admin` / `admin@localhost.test` | `LocalAdmin123456!` |
| **ESN Belgium** *(Voting Delegate)* | `nb_demo_belgium` | `EsnDemoPassword2026!` |
| **ESN Germany** *(President)* | `nb_demo_germany` | `EsnDemoPassword2026!` |
| **ESN Spain** *(National Representative)* | `nb_demo_spain` | `EsnDemoPassword2026!` |
| **ESN The Netherlands** *(Treasurer)* | `nb_demo_netherlands` | `EsnDemoPassword2026!` |
| **ESN Greece** *(President)* | `nb_demo_greece` | `EsnDemoPassword2026!` |
| **ESN Poland** *(Vice President)* | `nb_demo_poland` | `EsnDemoPassword2026!` |
| **ESN Italy** *(Communication Manager)* | `nb_demo_italy` | `EsnDemoPassword2026!` |
| **ESN Sweden** *(National Representative)* | `nb_demo_sweden` | `EsnDemoPassword2026!` |

*Try logging in as `nb_demo_belgium` to see the exact National Board experience (the private `GA Chairing Team` category is hidden), and as `admin` to inspect moderation, policy tracking, and ESN theme settings.*

---

## Guided Tour of What Is Inside

- **ESN Visual Identity & WCAG Accessibility:** Official ESN primary logotype (Light and Dark variants), standalone ESN Star icons, static five-colour ESN brand bar, built-in **Lato** + **Oswald** typography, and **ESN Light (WCAG AAA `#2e3192`)** + **ESN Dark (`#00aeef`)** colour schemes.
- **Topic `#18` — Collaborative Wiki Co-Drafting (`16 posts`):** Watch four National Boards co-edit a live Internal Rules amendment draft across **5 tracked revisions** (Post `#5`), complete with inline quoting, footnotes, collapsible diff drawer, checklist, and embedded illustration.
- **Topic `#29` — Travel Fund Rules Reform Debate (`14 posts`):** Multi-round compromise negotiation featuring comparison tables, a second Collaborative Wiki draft (Post `#12`), click-to-reveal spoilers, a non-binding temperature-check poll, and an embedded illustration.
- **Topic `#32` — Semi-Virtual GA & Article 38.13 Safeguards (`14 posts`):** Operational debate with checklists, footnotes, spoilers, poll, and quorum visual.
- **Topic `#33` — Mailing Lists vs. Discourse Forum (`13 posts`):** Candid National Board comparison with collapsible pain-points table, spoilers, rhetorical polls, and comic illustration.
- **Topic `#17` & `#34` — Statutory Notices:** Automatic local-timezone milestone dates (`discourse-local-dates`), interactive **Event RSVPs** (`discourse-events`), and **Policy Read-Acknowledgements** (`discourse-policy`).
- **Topics `#19`, `#26`, `#30` — Authoritative Q&A:** Official GA CT answers highlighted with **Discourse Solved**.
- **`/guidelines` — Community Guidelines & Code of Conduct:** Embeds the ESN Code of Conduct, all 13 Online Etiquette rules, Inclusive Communication standards, and the moderation vs. Arbitration Board sanctioning boundary.

---

## Package Contents
- `backup/discourse_development.dump` — Compressed PostgreSQL dump of the entire demo state (`~6.4 MB`).
- `backup/uploads.tar.gz` — All uploaded ESN logos, 11 custom cartoon avatars, and 4 embedded visuals (`~2.2 MB`).
- `start-demo.sh` / `start-demo.ps1` — Automated restore & launch scripts.
