# VisionAlign Doctor Portal

Web dashboard for clinicians to review patient strabismus therapy progress, session metrics, and send notes.

## Setup

1. Install dependencies:
   ```bash
   npm install
   ```
2. Create your local environment file from the template and fill in your Firebase web config:
   ```bash
   cp .env.example .env.local
   ```
   All configuration lives in `.env.local`:
   - `VITE_FB_API_KEY`, `VITE_FB_AUTH_DOMAIN`, `VITE_FB_PROJECT_ID`, `VITE_FB_BUCKET`, `VITE_FB_SENDER_ID`, `VITE_FB_APP_ID` (required)
   - `VITE_FB_MEASUREMENT_ID` (optional)
   - `VITE_DOCTOR_EMAIL`, `VITE_DOCTOR_PASSWORD` (optional, only used for automatic login during local `npm run dev`)
3. Start the dev server:
   ```bash
   npm run dev
   ```

## Scripts

- `npm run dev` — start local Vite dev server
- `npm run build` — build production bundle into `dist/`
- `npm run lint` — run ESLint
- `npm run preview` — preview production build locally
