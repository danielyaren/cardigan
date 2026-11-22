# frozen_string_literal: true

module TwitterSample
  module Styles
    extend Cardigan::StyleSheet

    global(
      ":root",
      "--bg": "#0f1419",
      "--surface": "#16181c",
      "--hover": "#1d2228",
      "--text": "#e7e9ea",
      "--muted": "#71767b",
      "--border": "#2f3336",
      "--accent": "#1d9bf0",
      "--accent-hover": "#1a8cd8",
      "--like": "#f91880",
      "--danger": "#f4212e"
    )
    global("*", box_sizing: "border-box")
    global(
      "body",
      margin: 0,
      font_family: '-apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif',
      background: "var(--bg)",
      color: "var(--text)",
      line_height: 1.5
    )
    global("a", color: "inherit", text_decoration: "none")

    SHELL = rule(
      :shell,
      max_width: "1200px",
      margin: "0 auto",
      display: "grid",
      grid_template_columns: "240px minmax(0, 600px) 320px",
      min_height: "100vh",
      "@media (max-width: 1024px)" => { grid_template_columns: "80px minmax(0, 1fr)" }
    )

    LEFT_RAIL = rule(
      :left_rail,
      padding: "16px 16px 24px",
      display: "flex",
      flex_direction: "column",
      gap: "8px",
      position: "sticky",
      top: 0,
      height: "100vh"
    )

    BRAND = rule(
      :brand,
      font_size: "1.4rem",
      font_weight: 800,
      padding: "10px 14px",
      color: "var(--accent)",
      letter_spacing: "-0.02em"
    )

    NAV_LINK = rule(
      :nav_link,
      display: "flex",
      align_items: "center",
      gap: "12px",
      padding: "11px 16px",
      border_radius: "999px",
      font_size: "1.1rem",
      font_weight: 600,
      "&:hover" => { background: "var(--hover)" }
    )

    FEED_COL = rule(
      :feed_col,
      border_left: "1px solid var(--border)",
      border_right: "1px solid var(--border)",
      min_height: "100vh"
    )

    RIGHT_RAIL = rule(
      :right_rail,
      padding: "16px 20px",
      display: "flex",
      flex_direction: "column",
      gap: "16px",
      "@media (max-width: 1024px)" => { display: "none" }
    )

    PAGE_HEADER = rule(
      :page_header,
      position: "sticky",
      top: 0,
      background: "rgba(15, 20, 25, 0.85)",
      backdrop_filter: "blur(12px)",
      border_bottom: "1px solid var(--border)",
      padding: "14px 18px",
      display: "flex",
      align_items: "center",
      justify_content: "space-between",
      z_index: 10
    )

    PAGE_TITLE = rule(:page_title, margin: 0, font_size: "1.2rem", font_weight: 800)

    TABS = rule(
      :tabs,
      display: "grid",
      grid_template_columns: "1fr 1fr",
      border_bottom: "1px solid var(--border)"
    )

    TAB_BTN = rule(
      :tab_btn,
      background: "transparent",
      border: "none",
      color: "var(--muted)",
      padding: "14px 0",
      font_size: "0.95rem",
      font_weight: 600,
      cursor: "pointer",
      "&:hover" => { background: "var(--hover)", color: "var(--text)" }
    )

    TAB_ACTIVE = rule(
      :tab_active,
      color: "var(--text)",
      box_shadow: "inset 0 -3px 0 var(--accent)"
    )

    COMPOSER = rule(
      :composer,
      display: "flex",
      gap: "12px",
      padding: "16px 18px",
      border_bottom: "1px solid var(--border)"
    )

    COMPOSER_BODY = rule(:composer_body, flex: 1, display: "flex", flex_direction: "column", gap: "10px")

    TEXTAREA = rule(
      :textarea,
      width: "100%",
      background: "transparent",
      border: "none",
      outline: "none",
      color: "var(--text)",
      font_size: "1.1rem",
      font_family: "inherit",
      resize: "none",
      line_height: 1.45
    )

    COMPOSER_FOOTER = rule(
      :composer_footer,
      display: "flex",
      align_items: "center",
      justify_content: "space-between",
      border_top: "1px solid var(--border)",
      padding_top: "10px"
    )

    PRIMARY_BTN = rule(
      :primary_btn,
      background: "var(--accent)",
      color: "#ffffff",
      border: "none",
      border_radius: "999px",
      padding: "8px 18px",
      font_weight: 700,
      font_size: "0.95rem",
      cursor: "pointer",
      "&:hover" => { background: "var(--accent-hover)" },
      "&:disabled" => { opacity: 0.45, cursor: "not-allowed" }
    )

    AVATAR = rule(
      :avatar,
      width: "42px",
      height: "42px",
      border_radius: "999px",
      display: "flex",
      align_items: "center",
      justify_content: "center",
      font_weight: 800,
      font_size: "0.9rem",
      color: "#ffffff",
      flex_shrink: 0
    )

    POST = rule(
      :post,
      display: "flex",
      gap: "12px",
      padding: "14px 18px",
      border_bottom: "1px solid var(--border)",
      "&:hover" => { background: "rgba(255, 255, 255, 0.02)" }
    )

    POST_CONTENT = rule(:post_content, flex: 1, min_width: 0)

    POST_META = rule(
      :post_meta,
      display: "flex",
      align_items: "center",
      gap: "6px",
      flex_wrap: "wrap",
      font_size: "0.92rem"
    )

    POST_NAME = rule(:post_name, font_weight: 700, "&:hover" => { text_decoration: "underline" })
    MUTED = rule(:muted, color: "var(--muted)", font_size: "0.9rem")

    POST_BODY = rule(
      :post_body,
      margin: "4px 0 10px",
      font_size: "0.98rem",
      white_space: "pre-wrap",
      word_break: "break-word"
    )

    ACTIONS = rule(:actions, display: "flex", align_items: "center", gap: "20px")

    ACTION_BTN = rule(
      :action_btn,
      background: "transparent",
      border: "none",
      color: "var(--muted)",
      padding: "4px 8px",
      margin_left: "-8px",
      border_radius: "999px",
      cursor: "pointer",
      font_size: "0.86rem",
      font_weight: 600,
      display: "inline-flex",
      align_items: "center",
      gap: "5px",
      "&:hover" => { background: "var(--hover)", color: "var(--accent)" }
    )

    LIKED = rule(:liked, color: "var(--like)", "&:hover" => { color: "var(--like)" })
    DANGER_BTN = rule(:danger_btn, "&:hover" => { color: "var(--danger)" })

    SIDEBAR_CARD = rule(
      :sidebar_card,
      background: "var(--surface)",
      border: "1px solid var(--border)",
      border_radius: "16px",
      padding: "14px 16px",
      display: "flex",
      flex_direction: "column",
      gap: "12px"
    )

    SIDEBAR_HEADING = rule(:sidebar_heading, margin: 0, font_size: "1.05rem", font_weight: 800)

    WHO_ROW = rule(
      :who_row,
      display: "flex",
      align_items: "center",
      gap: "10px",
      padding: "6px 8px",
      border_radius: "10px",
      "&:hover" => { background: "var(--hover)" }
    )

    SEARCH_INPUT = rule(
      :search_input,
      width: "100%",
      background: "var(--surface)",
      border: "1px solid var(--border)",
      border_radius: "999px",
      padding: "10px 16px",
      color: "var(--text)",
      font_size: "0.95rem",
      outline: "none",
      "&:focus" => { border_color: "var(--accent)" }
    )

    PROFILE_BANNER = rule(
      :profile_banner,
      height: "120px",
      background: "linear-gradient(135deg, #1d9bf0 0%, #b45309 100%)"
    )

    PROFILE_CARD = rule(
      :profile_card,
      padding: "16px 18px 20px",
      border_bottom: "1px solid var(--border)"
    )

    EMPTY = rule(:empty, padding: "40px 24px", text_align: "center", color: "var(--muted)")
  end
end
