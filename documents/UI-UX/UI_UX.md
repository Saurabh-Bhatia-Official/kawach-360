# UI/UX Design Notes

- **Tone & Contrast:** Calm navy primary (`#0F2942`), high-contrast slate/white surfaces, emerald-teal (`#0F766E`) dedicated to individual **Call** actions, crimson (`#DC2626`) reserved for destructive actions and Medical badges.
- **Responsive Navigation:**
  - Width ≥ 880px (desktop/web): Left navigation rail with live API status indicator.
  - Width < 880px (mobile/narrow web): Bottom `NavigationBar` with 4 primary destinations.
- **Screens Implemented:**
  1. Optional local passcode login screen
  2. Dashboard (summary stats, quick search, category summary, recent added/called)
  3. Contact management (search, category & favorite chips, cards with individual Call button)
  4. Add/Edit contact form (validated inputs)
  5. Contact details (primary/alt call & copy, calling method info, per-contact history)
  6. Call history (searchable log, status updates, delete)
  7. Settings (localhost API URL, calling method per platform, theme, categories, JSON backup/restore)
