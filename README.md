

# Signal Desk

## 30-second overview

**Signal Desk is an AI-assisted executive operations dashboard for a growing agency.** It brings project health, client risk, team capacity, and weekly priorities into one place and uses grounded AI explanations rather than letting a model invent operational facts.

**What I built:** a Next.js operations interface, project and client views, computed risk signals, capacity tracking, a weekly executive brief, and a grounded “Ask” experience backed by Supabase and Claude.

**Why it matters:** leaders often have the data they need but not a fast way to see what requires attention. Signal Desk turns structured operating data into a concise decision-support view while explicitly saying when the data is insufficient.


AI-powered executive operations tool for a growing agency. Built with Next.js, TypeScript, Tailwind, Supabase, and the Claude API, deployed on Vercel.

Live demo: https://nine67-exec-ops.vercel.app
Demo login: demo@signaldesk.app

## Stack

Next.js App Router, TypeScript, Tailwind CSS, Supabase (Postgres and Auth), Anthropic Claude API, deployed on Vercel, built with Claude Code.

## What's here

This Week: weekly AI brief plus an attention rail of flagged projects.
Projects: every project with computed signal flags and an explain-risk button.
Clients: client roster with flagged projects, includes an intentional duplicate client to test messy-data handling.
Capacity: team allocation versus capacity, over-allocated leads flagged.
Ask: grounded chat that says not enough data to say when the schema cannot answer.

## Running locally

npm install
Create .env.local with NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_ANON_KEY, ANTHROPIC_API_KEY
For a disposable synthetic Supabase project only: run `supabase/seed.sql` once, then run `supabase/migrations/20261203080100_workspace_read_boundary.sql` and grant the chosen Auth user one workspace membership as described in [the staging checklist](docs/workspace-staging.md). The seed is destructive and must not be rerun against an upgraded or production database.
npm run dev
Visit http://localhost:3000

## Tests

npm test

See NOTES.md for assumptions, what gave me pause, and what I would build next.