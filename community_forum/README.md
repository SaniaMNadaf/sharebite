# Community Forum

A lightweight React + Tailwind community page for activity feed, post cards, comments/likes, categories, and user profile identity.

## Setup

```bash
cd community_forum
npm install
npm run dev
```

## Files

- `src/App.jsx` — page shell with activity feed and top filter chips
- `src/components/PostCard.jsx` — post card UI with user profile, content, tags, comments, likes
- `src/components/TopNavBar.jsx` — header for the community page
- `src/components/BottomNavBar.jsx` — mobile navigation and DM placeholder
- `tailwind.config.js` — Tailwind setup
- `vite.config.js` — Vite app config

## Notes

This is a standalone UI scaffold. You can wire it up to a backend API or Supabase feed later.
