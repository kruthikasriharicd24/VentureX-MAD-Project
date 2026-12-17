# Showcase Guide

## Demo accounts
Create real accounts through the app so passwords never live in the repo:
- Entrepreneur: one account with role **Entrepreneur**, with a country/state/city.
- Reviewer: one account with role **Reviewer**.

Optionally apply `supabase/seed_synthetic_catalogue.sql` to a demo/staging project
for a populated catalogue. Synthetic accounts cannot sign in.

## 5-minute flow
1. **Sign in as Entrepreneur**: show the role-aware profile and workspace menu.
2. **Publish a startup idea**: add title, problem, solution, category, market area
   (country/state/city), features and optional image; confirm it appears in
   discovery.
3. **Sign in as Reviewer**: open the idea and submit structured feedback. Show
   that publish/creator/evaluator routes are not available to this role.
4. **Realtime/refresh**: show the updated rating/review count and the founder
   notification.
5. **Market areas**: filter by country/state/city and compare two areas. Point out
   that competition is published startups, demand is a review-volume proxy, and
   missing evidence is shown as unavailable.
6. **Viability evaluation**: run the evaluator as the Entrepreneur and show the
   explainable score, confidence interval and what-if lab.
7. **Company intelligence**: open a company with 100–150 synthetic reviews and
   show the labelled synthetic feedback and analytics.

## Evidence to show
- Supabase tables populated (profiles, ideas, reviews).
- `supabase/verification/verify_synthetic_reviews.sql` output proving each
  synthetic idea has 100–150 reviews.
- `flutter analyze`, `flutter test`, debug APK and web build outputs.
- A clearly labelled setup-required screen when credentials are absent.
