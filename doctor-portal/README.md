# doctor-portal

React + Vite clinician dashboard for VisionAlign. Streams patient profiles, therapy sessions, accuracy trends, and doctor notes live from Firestore.

## Setup

1. Install dependencies:
   ```bash
   npm install
   ```
2. Copy `.env.example` to `.env.local` and fill in your Firebase web config:
   ```bash
   cp .env.example .env.local
   ```
   - `VITE_FB_API_KEY`, `VITE_FB_AUTH_DOMAIN`, `VITE_FB_PROJECT_ID`, `VITE_FB_BUCKET`, `VITE_FB_SENDER_ID`, `VITE_FB_APP_ID` (required)
   - `VITE_FB_MEASUREMENT_ID` (optional)
   - `VITE_DOCTOR_EMAIL`, `VITE_DOCTOR_PASSWORD` (optional — auto-signs in during local `npm run dev` only; production builds always show the login page)
3. Start the dev server:
   ```bash
   npm run dev
   ```

## Scripts

```bash
npm run dev      # local dev server
npm run lint     # ESLint
npm run build    # production build to dist/
npm run preview  # preview dist/ locally
```
