# frozen_string_literal: true
# Enable subcategory boxes on /c/esn-communities/14 and visually group the 6 ESN Communities
# into 3 clean sections matching the Category Groups layout (and preserving strict role isolation).

esn_comm = Category.find_by!(slug: "esn-communities")
esn_comm.update!(
  show_subcategory_list: true,
  subcategory_list_style: "boxes"
)
puts "Updated ESN Communities (##{esn_comm.id}): show_subcategory_list=true, subcategory_list_style='boxes'"

esn_theme = Theme.find_by!(name: "ESN Visual Identity & Accessibility")

# 1. Add JS initializer to group subcategory boxes on /c/esn-communities/14
js_field = esn_theme.theme_fields.find_or_initialize_by(
  target_id: Theme.targets[:extra_js],
  name: "discourse/initializers/esn-community-subgroups.js",
  type_id: ThemeField.types[:js]
)

js_field.value = <<~'JS'
  import { apiInitializer } from "discourse/lib/api";

  const COMMUNITY_SECTIONS = [
    {
      title: "Student Impact & Programmes",
      slugs: ["community-education", "community-ta"],
      color: "#2E3192",
    },
    {
      title: "Network & Financial Operations",
      slugs: ["community-bfc", "community-hrn"],
      color: "#7AC143",
    },
    {
      title: "Brand, Communications & Digital",
      slugs: ["community-communication", "community-it"],
      color: "#00AEEF",
    },
  ];

  function groupCommunitySubcategories() {
    if (!window.location.pathname.includes("/c/esn-communities")) {
      return;
    }

    const container = document.querySelector(
      ".category-boxes, .category-boxes-with-topics"
    );
    if (!container || container.dataset.esnGrouped === "true") {
      return;
    }

    const boxes = Array.from(container.querySelectorAll(":scope > .category-box"));
    if (boxes.length === 0) {
      return;
    }

    const boxBySlug = new Map();
    boxes.forEach((box) => {
      const link = box.querySelector("a[href*='/c/esn-communities/']");
      if (link) {
        const href = link.getAttribute("href") || "";
        const after = href.split("/c/esn-communities/")[1];
        const slug = after ? after.split("/")[0] : null;
        if (slug) {
          boxBySlug.set(slug, box);
        }
      }
    });

    if (boxBySlug.size === 0) {
      return;
    }

    const wrapper = document.createElement("div");
    wrapper.className = "esn-subcat-groups";

    const used = new Set();
    COMMUNITY_SECTIONS.forEach((sec) => {
      const matched = sec.slugs
        .map((s) => boxBySlug.get(s))
        .filter(Boolean);
      if (matched.length === 0) {
        return;
      }

      const sectionEl = document.createElement("section");
      sectionEl.className = "esn-subcat-group";

      const heading = document.createElement("h2");
      heading.className = "esn-subcat-group-title";
      heading.style.borderLeftColor = sec.color;
      heading.textContent = sec.title;

      const grid = document.createElement("div");
      grid.className = "esn-subcat-group-grid";
      matched.forEach((box) => {
        used.add(box);
        grid.appendChild(box);
      });

      sectionEl.appendChild(heading);
      sectionEl.appendChild(grid);
      wrapper.appendChild(sectionEl);
    });

    // Preserve any unexpected subcategories safely
    const remaining = boxes.filter((b) => !used.has(b));
    if (remaining.length > 0) {
      const extraGrid = document.createElement("div");
      extraGrid.className = "esn-subcat-group-grid";
      remaining.forEach((b) => extraGrid.appendChild(b));
      wrapper.appendChild(extraGrid);
    }

    container.dataset.esnGrouped = "true";
    container.innerHTML = "";
    container.classList.add("esn-subcat-groups-host");
    container.appendChild(wrapper);
  }

  export default apiInitializer("1.8.0", (api) => {
    api.onPageChange(() => {
      requestAnimationFrame(() => {
        groupCommunitySubcategories();
        setTimeout(groupCommunitySubcategories, 250);
      });
    });
  });
JS
js_field.save!

# 2. Add matching SCSS for the grouped subcategory sections (Light & Dark mode friendly)
css_field = esn_theme.theme_fields.find_or_initialize_by(
  target_id: Theme.targets[:common],
  name: "scss"
)
marker = "/* ESN Community Subcategory Groups Styling */"
unless css_field.value.to_s.include?(marker)
  css_field.value = <<~SCSS
    #{css_field.value}

    #{marker}
    .esn-subcat-groups-host {
      display: block !important;
      grid-template-columns: none !important;
    }
    .esn-subcat-groups {
      display: flex;
      flex-direction: column;
      gap: 1.75rem;
      margin-bottom: 1.5rem;
    }
    .esn-subcat-group-title {
      font-family: "Oswald", var(--heading-font-family), sans-serif;
      font-size: 1.25rem;
      letter-spacing: 0.03em;
      text-transform: uppercase;
      border-left: 4px solid #2e3192;
      padding-left: 0.65rem;
      margin: 0 0 0.85rem 0;
    }
    .esn-subcat-group-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(320px, 1fr));
      gap: 1rem;
    }
    .esn-subcat-group-grid .category-box {
      width: 100%;
      margin: 0;
    }
  SCSS
  css_field.save!
end

esn_theme.save!
esn_theme.update_javascript_cache!
has_err = esn_theme.javascript_cache&.content.to_s.include?("Theme error") || esn_theme.theme_fields.where.not(error: nil).exists?
puts "Saved ESN Community Subcategory Groups JS & SCSS into Theme ##{esn_theme.id} (#{esn_theme.name}) | JS/SCSS errors: #{has_err}"
