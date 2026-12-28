# frozen_string_literal: true
# Wave 4 (Part 1): Create 56 new fictional ESN accounts (bringing total 54 -> 110)
# - 18 additional National Organisations (bringing total NOs from 24 -> 42)
# - 6 Community Managers & Support Structures (populating community_managers)
# - 32 strictly-isolated Local Section volunteers across all 6 ESN Communities

AVATAR_DIR = "/tmp/wave4_avatars"
DEMO_PASSWORD = "EsnDemoPassword2026!"

def ensure_account(username:, name:, email:, title:, no:, role:, pronouns:, groups:, avatar_file:)
  user = User.find_by(username: username)
  unless user
    user = User.new(
      username: username,
      name: name,
      email: email,
      password: DEMO_PASSWORD,
      active: true,
      approved: true,
      trust_level: TrustLevel[2]
    )
    user.save!
    user.activate
    puts "  [+] Created user @#{username} (#{no} — #{role})"
  else
    puts "  [skip] User @#{username} already exists"
  end

  user.update!(title: title) if user.title != title
  user.custom_fields["user_field_1"] = no
  user.custom_fields["user_field_2"] = role
  user.custom_fields["user_field_3"] = pronouns
  user.save_custom_fields(true)

  groups.each do |gname|
    grp = Group.find_by!(name: gname)
    grp.add(user) unless grp.users.exists?(id: user.id)
  end

  avatar_path = File.join(AVATAR_DIR, avatar_file)
  if File.exist?(avatar_path) && user.uploaded_avatar_id.nil?
    File.open(avatar_path, "rb") do |f|
      upload = UploadCreator.new(f, avatar_file, type: "avatar").create_for(user.id)
      if upload && upload.persisted?
        user.create_user_avatar unless user.user_avatar
        user.user_avatar.update!(custom_upload_id: upload.id)
        user.update!(uploaded_avatar_id: upload.id)
      end
    end
  end

  user
end

puts "=== Wave 4 Part 1: Seeding 56 New ESN Accounts ==="

accounts = [
  # --- 18 Additional National Organisations (bringing NOs from 24 -> 42) ---
  { username: "nb_demo_bulgaria", name: "Georgi Banitsa-Ivanov (Demo)", email: "nb.bulgaria@localhost.test", title: "National Board", no: "ESN Bulgaria", role: "National Representative", pronouns: "he/him", groups: ["national_boards", "community_education"], avatar_file: "nb_demo_bulgaria.png" },
  { username: "nb_demo_cyprus", name: "Eleni Halloumi-Georgiou (Demo)", email: "nb.cyprus@localhost.test", title: "National Board", no: "ESN Cyprus", role: "President", pronouns: "she/her", groups: ["national_boards", "community_ta"], avatar_file: "nb_demo_cyprus.png" },
  { username: "nb_demo_georgia", name: "Nino Khachapuri-Beridze (Demo)", email: "nb.georgia@localhost.test", title: "National Board", no: "ESN Georgia", role: "National Representative", pronouns: "she/her", groups: ["national_boards", "community_comms"], avatar_file: "nb_demo_georgia.png" },
  { username: "nb_demo_iceland", name: "Jón Geyser-Sigurðsson (Demo)", email: "nb.iceland@localhost.test", title: "National Board", no: "ESN Iceland", role: "Treasurer", pronouns: "he/him", groups: ["national_boards", "community_bfc"], avatar_file: "nb_demo_iceland.png" },
  { username: "nb_demo_latvia", name: "Līga Amber-Bērziņa (Demo)", email: "nb.latvia@localhost.test", title: "National Board", no: "ESN Latvia", role: "Vice President", pronouns: "she/her", groups: ["national_boards", "community_hrn"], avatar_file: "nb_demo_latvia.png" },
  { username: "nb_demo_liecht", name: "Fabian Alpine-Büchel (Demo)", email: "nb.liechtenstein@localhost.test", title: "National Board", no: "ESN Liechtenstein", role: "President", pronouns: "he/him", groups: ["national_boards", "community_bfc"], avatar_file: "nb_demo_liechtenstein.png" },
  { username: "nb_demo_luxembourg", name: "Claire Moselle-Schmit (Demo)", email: "nb.luxembourg@localhost.test", title: "National Board", no: "ESN Luxembourg", role: "National Representative", pronouns: "she/her", groups: ["national_boards", "community_education"], avatar_file: "nb_demo_luxembourg.png" },
  { username: "nb_demo_malta", name: "Matteo Pastizzi-Borg (Demo)", email: "nb.malta@localhost.test", title: "National Board", no: "ESN Malta", role: "Communication Manager", pronouns: "he/him", groups: ["national_boards", "community_comms"], avatar_file: "nb_demo_malta.png" },
  { username: "nb_demo_mkd", name: "Ana Ohrid-Stojanovska (Demo)", email: "nb.north_macedonia@localhost.test", title: "National Board", no: "ESN North Macedonia", role: "National Representative", pronouns: "she/her", groups: ["national_boards", "community_hrn"], avatar_file: "nb_demo_north_macedonia.png" },
  { username: "nb_demo_serbia", name: "Marko Ajvar-Petrović (Demo)", email: "nb.serbia@localhost.test", title: "National Board", no: "ESN Serbia", role: "President", pronouns: "he/him", groups: ["national_boards", "community_ta"], avatar_file: "nb_demo_serbia.png" },
  { username: "nb_demo_slovakia", name: "Zuzana Halušky-Kováčová (Demo)", email: "nb.slovakia@localhost.test", title: "National Board", no: "ESN Slovakia", role: "Treasurer", pronouns: "she/her", groups: ["national_boards", "community_bfc"], avatar_file: "nb_demo_slovakia.png" },
  { username: "nb_demo_ukraine", name: "Olena Varenyky-Shevchenko (Demo)", email: "nb.ukraine@localhost.test", title: "National Board", no: "ESN Ukraine", role: "National Representative", pronouns: "she/her", groups: ["national_boards", "community_education"], avatar_file: "nb_demo_ukraine.png" },
  { username: "nb_demo_uk", name: "Oliver Crumpet-Davies (Demo)", email: "nb.uk@localhost.test", title: "National Board", no: "ESN UK", role: "National Representative", pronouns: "he/him", groups: ["national_boards", "community_it"], avatar_file: "nb_demo_uk.png" },
  { username: "nb_demo_azerbaijan", name: "Leyla Pomegranate-Aliyeva (Demo)", email: "nb.azerbaijan@localhost.test", title: "National Board", no: "ESN Azerbaijan", role: "Vice President", pronouns: "she/her", groups: ["national_boards", "community_comms"], avatar_file: "nb_demo_azerbaijan.png" },
  { username: "nb_demo_armenia", name: "Aram Apricot-Sargsyan (Demo)", email: "nb.armenia@localhost.test", title: "National Board", no: "ESN Armenia", role: "National Representative", pronouns: "he/him", groups: ["national_boards", "community_ta"], avatar_file: "nb_demo_armenia.png" },
  { username: "nb_demo_bosnia", name: "Amra Mostar-Hodžić (Demo)", email: "nb.bosnia@localhost.test", title: "National Board", no: "ESN Bosnia and Herzegovina", role: "President", pronouns: "she/her", groups: ["national_boards", "community_hrn"], avatar_file: "nb_demo_bosnia.png" },
  { username: "nb_demo_albania", name: "Ardit Riviera-Hoxha (Demo)", email: "nb.albania@localhost.test", title: "National Board", no: "ESN Albania", role: "National Representative", pronouns: "he/him", groups: ["national_boards"], avatar_file: "nb_demo_albania.png" },
  { username: "nb_demo_moldova", name: "Doina Mămăligă-Rusu (Demo)", email: "nb.moldova@localhost.test", title: "National Board", no: "ESN Moldova", role: "Vice President", pronouns: "she/her", groups: ["national_boards"], avatar_file: "nb_demo_moldova.png" },

  # --- 6 Community Managers & Support Structures ---
  { username: "cm_bfc", name: "Viktor Balance-Sheet (Demo)", email: "cm.bfc@localhost.test", title: "Community Manager", no: "ESN International (BFC)", role: "BFC Community Manager", pronouns: "he/him", groups: ["community_managers", "support_structures", "community_bfc"], avatar_file: "cm_bfc.png" },
  { username: "cm_comms", name: "Amélie Kerning-Font (Demo)", email: "cm.comms@localhost.test", title: "Community Manager", no: "ESN International (Comms)", role: "Communication Community Manager", pronouns: "she/her", groups: ["community_managers", "support_structures", "community_comms"], avatar_file: "cm_comms.png" },
  { username: "cm_hrn", name: "Sander Care-Pulse (Demo)", email: "cm.hrn@localhost.test", title: "Community Manager", no: "ESN International (HRN)", role: "HR & Network Community Manager", pronouns: "they/them", groups: ["community_managers", "support_structures", "community_hrn"], avatar_file: "cm_hrn.png" },
  { username: "cm_ta", name: "Carmen Flipchart-Spark (Demo)", email: "cm.ta@localhost.test", title: "Community Manager", no: "ESN International (T&A)", role: "T&A Community Manager", pronouns: "she/her", groups: ["community_managers", "support_structures", "community_ta"], avatar_file: "cm_ta.png" },
  { username: "cm_it", name: "Tomasz Deploy-Green (Demo)", email: "cm.it@localhost.test", title: "Community Manager", no: "ESN International (IT)", role: "IT Community Manager", pronouns: "he/him", groups: ["community_managers", "support_structures", "community_it"], avatar_file: "cm_it.png" },
  { username: "ss_ice_chair", name: "Sofia Whistle-Track (Demo)", email: "ss.ice@localhost.test", title: "Support Structure", no: "ESN International (Events)", role: "International Events Coordinator", pronouns: "she/her", groups: ["support_structures", "community_ta"], avatar_file: "ss_ice_chair.png" },

  # --- 32 Strictly Isolated Local Section Volunteers ---
  # EduCom (6)
  { username: "local_edu_ghent", name: "Fien Cuberdon-ECTS (Local Demo)", email: "local.edu.ghent@localhost.test", title: "EduCom", no: "ESN Gent (Local Section)", role: "Local Education Officer", pronouns: "she/her", groups: ["community_education"], avatar_file: "local_edu_ghent.png" },
  { username: "local_edu_graz", name: "Tobias Uhrturm-Buddy (Local Demo)", email: "local.edu.graz@localhost.test", title: "EduCom", no: "ESN Uni Graz (Local Section)", role: "Local Buddy Coordinator", pronouns: "he/him", groups: ["community_education"], avatar_file: "local_edu_graz.png" },
  { username: "local_edu_leuven", name: "Noor Stella-Campus (Local Demo)", email: "local.edu.leuven@localhost.test", title: "EduCom", no: "ESN Leuven (Local Section)", role: "Local Mobility Mentor", pronouns: "they/them", groups: ["community_education"], avatar_file: "local_edu_leuven.png" },
  { username: "local_edu_tallinn", name: "Rasmus OldTown-Grant (Local Demo)", email: "local.edu.tallinn@localhost.test", title: "EduCom", no: "ESN Tallinn (Local Section)", role: "Local Advocacy Officer", pronouns: "he/him", groups: ["community_education"], avatar_file: "local_edu_tallinn.png" },
  { username: "local_edu_bordeaux", name: "Chloé Canelé-Erasmus (Local Demo)", email: "local.edu.bordeaux@localhost.test", title: "EduCom", no: "ESN Bordeaux (Local Section)", role: "Local IRO Liaison", pronouns: "she/her", groups: ["community_education"], avatar_file: "local_edu_bordeaux.png" },
  { username: "local_edu_thess", name: "Kostas Bougatsa-Study (Local Demo)", email: "local.edu.thessaloniki@localhost.test", title: "EduCom", no: "ESN AUTH Thessaloniki (Local Section)", role: "Local Education Coordinator", pronouns: "he/him", groups: ["community_education"], avatar_file: "local_edu_thessaloniki.png" },

  # BFC (5)
  { username: "local_bfc_palermo", name: "Chiara Arancina-Card (Local Demo)", email: "local.bfc.palermo@localhost.test", title: "BFC", no: "ESN Palermo (Local Section)", role: "Local Partnerships Manager", pronouns: "she/her", groups: ["community_bfc"], avatar_file: "local_bfc_palermo.png" },
  { username: "local_bfc_gdansk", name: "Piotr Baltic-Ledger (Local Demo)", email: "local.bfc.gdansk@localhost.test", title: "BFC", no: "ESN Gdańsk (Local Section)", role: "Local Treasurer", pronouns: "he/him", groups: ["community_bfc"], avatar_file: "local_bfc_gdansk.png" },
  { username: "local_bfc_coimbra", name: "Mariana Mondego-Grant (Local Demo)", email: "local.bfc.coimbra@localhost.test", title: "BFC", no: "ESN Coimbra (Local Section)", role: "Local Fundraising Officer", pronouns: "she/her", groups: ["community_bfc"], avatar_file: "local_bfc_coimbra.png" },
  { username: "local_bfc_bratislava", name: "Marek Danube-Audit (Local Demo)", email: "local.bfc.bratislava@localhost.test", title: "BFC", no: "ESN CU Bratislava (Local Section)", role: "Local Treasurer", pronouns: "he/him", groups: ["community_bfc"], avatar_file: "local_bfc_bratislava.png" },
  { username: "local_bfc_ljubljana", name: "Eva Dragon-Sponsor (Local Demo)", email: "local.bfc.ljubljana@localhost.test", title: "BFC", no: "ESN Ljubljana (Local Section)", role: "Local Partnership Coordinator", pronouns: "she/her", groups: ["community_bfc"], avatar_file: "local_bfc_ljubljana.png" },

  # HRN (5)
  { username: "local_hrn_belgrade", name: "Milica Kalemegdan-HR (Local Demo)", email: "local.hrn.belgrade@localhost.test", title: "HRN", no: "ESN BelUPgrade (Local Section)", role: "Local HR Coordinator", pronouns: "she/her", groups: ["community_hrn"], avatar_file: "local_hrn_belgrade.png" },
  { username: "local_hrn_brno", name: "Ondřej Špilberk-Team (Local Demo)", email: "local.hrn.brno@localhost.test", title: "HRN", no: "ESN MUNI Brno (Local Section)", role: "Local Volunteer Care Lead", pronouns: "he/him", groups: ["community_hrn"], avatar_file: "local_hrn_brno.png" },
  { username: "local_hrn_uppsala", name: "Astrid Fika-Onboard (Local Demo)", email: "local.hrn.uppsala@localhost.test", title: "HRN", no: "ESN Uppsala (Local Section)", role: "Local Onboarding Manager", pronouns: "she/her", groups: ["community_hrn"], avatar_file: "local_hrn_uppsala.png" },
  { username: "local_hrn_aarhus", name: "Kasper Hygge-Mentor (Local Demo)", email: "local.hrn.aarhus@localhost.test", title: "HRN", no: "ESN Aarhus (Local Section)", role: "Local HR Manager", pronouns: "he/him", groups: ["community_hrn"], avatar_file: "local_hrn_aarhus.png" },
  { username: "local_hrn_zurich", name: "Lea Limmat-Wellbeing (Local Demo)", email: "local.hrn.zurich@localhost.test", title: "HRN", no: "ESN Zürich (Local Section)", role: "Local Wellbeing Officer", pronouns: "she/her", groups: ["community_hrn"], avatar_file: "local_hrn_zurich.png" },

  # T&A (5)
  { username: "local_ta_cork", name: "Ciarán Rebel-Quiz (Local Demo)", email: "local.ta.cork@localhost.test", title: "T&A", no: "ESN UCC Cork (Local Section)", role: "Local Events Coordinator", pronouns: "he/him", groups: ["community_ta"], avatar_file: "local_ta_cork.png" },
  { username: "local_ta_debrecen", name: "Eszter Hortobágy-Cause (Local Demo)", email: "local.ta.debrecen@localhost.test", title: "T&A", no: "ESN Debrecen (Local Section)", role: "Local Causes Coordinator", pronouns: "she/her", groups: ["community_ta"], avatar_file: "local_ta_debrecen.png" },
  { username: "local_ta_sofia", name: "Viktor Vitosha-Hike (Local Demo)", email: "local.ta.sofia@localhost.test", title: "T&A", no: "ESN Sofia University (Local Section)", role: "Local Activities Lead", pronouns: "he/him", groups: ["community_ta"], avatar_file: "local_ta_sofia.png" },
  { username: "local_ta_tartu", name: "Kadi Emajõgi-Train (Local Demo)", email: "local.ta.tartu@localhost.test", title: "T&A", no: "ESN Tartu (Local Section)", role: "Local Trainer", pronouns: "she/her", groups: ["community_ta"], avatar_file: "local_ta_tartu.png" },
  { username: "local_ta_seville", name: "Javier Triana-Culture (Local Demo)", email: "local.ta.seville@localhost.test", title: "T&A", no: "ESN Sevilla (Local Section)", role: "Local Cultural Events Lead", pronouns: "he/him", groups: ["community_ta"], avatar_file: "local_ta_seville.png" },

  # Communication (5)
  { username: "local_comms_antwerp", name: "Lukas Diamond-Reel (Local Demo)", email: "local.comms.antwerp@localhost.test", title: "Communication", no: "ESN Antwerp (Local Section)", role: "Local Social Media Manager", pronouns: "he/him", groups: ["community_comms"], avatar_file: "local_comms_antwerp.png" },
  { username: "local_comms_cologne", name: "Mila Dom-Palette (Local Demo)", email: "local.comms.cologne@localhost.test", title: "Communication", no: "ESN Köln (Local Section)", role: "Local Graphic Designer", pronouns: "she/her", groups: ["community_comms"], avatar_file: "local_comms_cologne.png" },
  { username: "local_comms_milan", name: "Matteo Duomo-Lens (Local Demo)", email: "local.comms.milan@localhost.test", title: "Communication", no: "ESN Politecnico Milano (Local Section)", role: "Local Photographer & Video", pronouns: "he/him", groups: ["community_comms"], avatar_file: "local_comms_milan.png" },
  { username: "local_comms_warsaw", name: "Natalia Vistula-Copy (Local Demo)", email: "local.comms.warsaw@localhost.test", title: "Communication", no: "ESN UW Warsaw (Local Section)", role: "Local Communication Manager", pronouns: "she/her", groups: ["community_comms"], avatar_file: "local_comms_warsaw.png" },
  { username: "local_comms_tampere", name: "Eetu Sauna-Caption (Local Demo)", email: "local.comms.tampere@localhost.test", title: "Communication", no: "ESN FINT Tampere (Local Section)", role: "Local Comms Officer", pronouns: "they/them", groups: ["community_comms"], avatar_file: "local_comms_tampere.png" },

  # IT (6)
  { username: "local_it_bucharest", name: "Vlad Dâmbovița-Docker (Local Demo)", email: "local.it.bucharest@localhost.test", title: "IT Community", no: "ESN UniBuc Bucharest (Local Section)", role: "Local Webmaster", pronouns: "he/him", groups: ["community_it"], avatar_file: "local_it_bucharest.png" },
  { username: "local_it_vilnius", name: "Dovydas Gediminas-API (Local Demo)", email: "local.it.vilnius@localhost.test", title: "IT Community", no: "ESN Vilnius University (Local Section)", role: "Local IT Coordinator", pronouns: "he/him", groups: ["community_it"], avatar_file: "local_it_vilnius.png" },
  { username: "local_it_ankara", name: "Zeynep Simit-Cloud (Local Demo)", email: "local.it.ankara@localhost.test", title: "IT Community", no: "ESN METU Ankara (Local Section)", role: "Local Backend Volunteer", pronouns: "she/her", groups: ["community_it"], avatar_file: "local_it_ankara.png" },
  { username: "local_it_split", name: "Luka Diocletian-CSS (Local Demo)", email: "local.it.split@localhost.test", title: "IT Community", no: "ESN Split (Local Section)", role: "Local Webmaster", pronouns: "he/him", groups: ["community_it"], avatar_file: "local_it_split.png" },
  { username: "local_it_riga", name: "Kārlis Daugava-Auth (Local Demo)", email: "local.it.riga@localhost.test", title: "IT Community", no: "ESN Riga (Local Section)", role: "Local Sysadmin", pronouns: "he/him", groups: ["community_it"], avatar_file: "local_it_riga.png" },
  { username: "local_it_reykjavik", name: "Sigrún Aurora-Git (Local Demo)", email: "local.it.reykjavik@localhost.test", title: "IT Community", no: "ESN Reykjavík (Local Section)", role: "Local Digital Tools Lead", pronouns: "she/her", groups: ["community_it"], avatar_file: "local_it_reykjavik.png" }
]

accounts.each { |a| ensure_account(**a) }

# Ensure community_managers can also create polls
cm_group = Group.find_by(name: "community_managers")
if cm_group
  allowed = SiteSetting.poll_create_allowed_groups.to_s.split("|").map(&:to_i)
  unless allowed.include?(cm_group.id)
    SiteSetting.poll_create_allowed_groups = (allowed + [cm_group.id]).uniq.join("|")
  end
end

puts "\n=== Wave 4 Part 1 Complete: Active Users = #{User.where('id > 0').count} ==="
