# Project log

1. **Initial site:** asked for a static portfolio with 5 project cards (the first is this site), placeholder bio text and a FrontPage 98 / XP space theme. Built an XP-window design with a CSS starfield, taskbar, marquee and counter.
2. **FrontPage 98 pivot:** asked to drop the XP imitation. Redesigned with shared borders, a WordArt-style banner, hover buttons and badges, still in modern CSS.
3. **Period-authentic rebuild:** asked for a site that works in modern browsers but looks built for 1998 ones. Rewrote it as HTML 4.0 with table layouts and `<font>` tags. Added `tools/make_graphics.py` to draw every graphic as a GIF.
4. **Working counter:** the counter is built from per-digit GIFs and set with `data-value` / `data-digits` in the HTML.
5. **Spacing:** removed the gaps left after the nav buttons and footer links were commented out.
6. **Wider layout:** main table is now 90% of the window (max 1280px), with a wider sidebar.
7. **Twinkling stars:** each background tile gets its own random flare schedule, driven by `starfield.js` and sprite GIFs. Kept on even with reduced motion enabled.
8. **Collapsible sections:** header stars minimize and maximize sections (About Me open by default), with a Windows 98-style tooltip.
9. **Section spacing:** made the gaps between sections even.
10. **Fake-data preview:** made `preview.html` with sample About Me data. Later deleted.
11. **Cleanup for shipping:** removed unused images, code, markup and notes. Added `favicon.ico` and `README.md`.
12. **Reflection panel:** styled the project 1 reflection as a separate panel, then reverted it on request.
13. **GitHub:** pushed to `github.com/gibbynorton/artifact1` (placeholder commit email) and enabled GitHub Pages at `https://gibbynorton.github.io/artifact1/`.
14. **Artifact 1 updates:** linked Source Code to the repo. Added `tools/make_thumbnail.py` to regenerate the preview image from a real Firefox screenshot.
15. **Cleanup:** removed an unused font constant and added a `.gitignore`.
16. **Artifact 2 takedown:** replaced the Artifact 2 description with a note that it was voluntarily taken down for compliance with US copyright law, and swapped its thumbnail for a new "Taken Down" image (`images/thumb_removed.gif`, drawn by `thumb_removed()` in `tools/make_graphics.py`). Kept the Visit and Source Code links.
17. **Artifact 3:** filled in the Artifact 3 card (the `artifact3-chat` repo) with its description, reflection, GitHub Pages Visit link and Source Code link. The thumbnail (`images/thumb_artifact3.gif`) is a headless Chrome screenshot of the chat frontend built locally against a mock API with a seeded sample conversation. Updated What's New: Project 3 Added and Project 2 Taken Down are marked NEW, and Projects 1 and 2 are no longer new (Artifact 1's NEW badge removed).
18. **Artifact 4:** replaced the Artifact 4 placeholder with the resume builder (the `artifact4` repo): description, an In Progress status note, Made with list and Source Code link. There is no website proof of concept yet, so Visit is plain "coming soon" text and the thumbnail stays `thumb_soon.gif`. Updated What's New: Project 4 Added (In Progress) is marked NEW, Project 3 Added stays NEW, and Project 2 Taken Down (the oldest NEW item) is no longer new.
19. **Artifact 4 complete:** dropped "(In Progress)" from the Artifact 4 card, replaced the status note with the team reflection, and linked Visit to `https://artifact4.vercel.app/login`. The thumbnail (`images/thumb_artifact4.gif`) is a headless Chromium screenshot of the live login page. Updated What's New: added Project 4 Complete (NEW) on top, Project 4 Added (In Progress) stays NEW, and Project 3 Added is no longer new (Artifact 3's NEW badge removed).
20. **Artifact 5 in progress:** replaced the Artifact 5 placeholder with the cross-platform Jellyfin client (description, reflection, Made with list). It has no website or source code to share, so Visit and Source Code are plain "not available" text and the thumbnail stays `thumb_soon.gif`. Updated What's New: added Project 5 Added (In Progress) (NEW) on top; Project 4 Complete and Project 4 Added (In Progress) are no longer new (Artifact 4's NEW badge removed, Artifact 5 gets one).
