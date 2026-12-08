# Open mSupply Hub Blog

Public blog for the Open mSupply Hub, Directorate of Pharmaceutical Services,
Ministry of Health, Sierra Leone. The site is built with Astro and deployed to
GitHub Pages. Existing Markdown stories stay in the repository; invited staff
can also publish posts and photos through Supabase.

## Set up staff publishing

The blog does not create accounts. Only users you invite and add to the
editorial list can sign in or change content. Published stories are public;
drafts are staff-only.

1. Create a Supabase project at [supabase.com](https://supabase.com/). No
   project credentials are included in this repository.
2. In the Supabase Dashboard, open **Authentication → URL Configuration**.
   Set the Site URL to
   `https://fkoroma722-tech.github.io/Open-mSupply-Hub-Blog/` and add these
   allowed redirect URLs:
   - `https://fkoroma722-tech.github.io/Open-mSupply-Hub-Blog/admin/login/`
   - `https://fkoroma722-tech.github.io/Open-mSupply-Hub-Blog/admin/`
   - `http://localhost:4321/Open-mSupply-Hub-Blog/admin/login/`
   - `http://localhost:4321/Open-mSupply-Hub-Blog/admin/`
3. Under **Authentication → Providers / Sign In**, disable public sign-ups.
   Staff accounts must be invited from **Authentication → Users → Invite
   user**. The website intentionally has no sign-up form.
4. Open **SQL Editor**, run the complete `setup.sql` file, then invite your
   first administrator under **Authentication → Users**. In the comments at
   the bottom of `setup.sql`, replace the sample email/name in the first
   administrator statement and run that statement separately. The invited
   user must exist in Supabase Auth before the SQL can add them to `editors`.
5. To invite another staff member, invite them in **Authentication → Users**,
   then sign in as an administrator and add their email under **Staff login →
   Settings → Editorial staff**. Assign them to DPS, NMSA, or the Hub. Editors
   can create and manage stories only for their assigned institution.
   Administrators can manage all institutions, settings, and staff.

`setup.sql` enables database row-level security. Anyone can read published
posts; listed editors can create stories for their assigned institution and
only authors or administrators can edit/delete them. DPS and NMSA have separate
public activity pages at `/dps/` and `/nmsa/`; the homepage continues to show
published stories from every institution. The `post-photos` bucket is private: invited editors can
upload JPEG, PNG, or WebP images up to 10 MB, while public photo access is
limited to images attached to published posts. The site displays those photos
using short-lived signed URLs. Never add a Supabase `service_role` key to the
site, this repository, or GitHub.

## Configure the site

The Supabase URL and anon/publishable key are public browser configuration,
not secrets. They are restricted by the database and storage policies above;
do not use a `service_role` or secret key.

- **Local:** copy `.env.example` to `.env.local` and fill in the project URL
  and anon/publishable key from **Project Settings → API**. `.env.local` is
  ignored by Git.
- **GitHub Pages:** in the repository, open **Settings → Secrets and
  variables → Actions → Variables** and create `PUBLIC_SUPABASE_URL` and
  `PUBLIC_SUPABASE_ANON_KEY` with the same public values. The Pages workflow
  injects them at build time. They are compiled into the public site, so they
  are not credentials; never put the `service_role` key in Variables or
  Secrets.

Once deployed, staff can open the admin page directly at
`https://fkoroma722-tech.github.io/Open-mSupply-Hub-Blog/admin/` and sign in
with their invited account. Use **Forgot your password?** if you need to set
or reset its password; Supabase email delivery and the redirect URLs above
must be configured for invitation and password-reset links to work. The
public blog no longer displays an admin or staff-login link.

In the Story desk, write a post, choose a category and district, optionally
select a photo, then publish it or save it as a draft. Published stories and
their photos appear on the public homepage and on the assigned institution's
page; drafts are only visible to that institution's editors and administrators.
Markdown stories already in `src/content/blog/` remain available as before.

For an existing Supabase project, rerun the **complete, latest** `setup.sql`
from this repository in its SQL Editor to add any missing story columns
(including `institution`), create the blog settings table and institution-scoped
staff-management functions, and refresh storage permissions. Existing posts and
staff are assigned to the Hub by default; administrators can reassign staff in
Settings → Editorial staff. Run it in the same project whose
URL is configured in GitHub Actions. The file is designed to be safe to rerun
and asks Supabase to refresh its schema cache when complete.

Administrators can use the **Settings** tab to change the site name, homepage
copy, footer, categories, default story category/district/layout, preferred
primary action after preview, contact and subscription links, social links,
color theme, office address and phone, optional official DPS/NMSA website links,
the About us destination, Strategy 2030 heading and text, reader languages, and
sourced impact indicators. The staff
panel can add, rename, change roles, or remove existing invited users from the
blog; invite the user in Supabase Authentication first. Removing someone from
blog staff does not delete their Supabase account. Staff can also review and
delete feedback submitted by readers.

The public page includes story search, a Sierra Leone district rollout map,
a resource library for reports attached to published stories, and a feedback form.
The 16-district map shows Open mSupply rollout
status: green for complete, amber for ongoing, and red for yet to be completed.
Statuses are maintained in `src/pages/index.astro`. District boundaries are
from [UN OCHA / HDX Sierra Leone COD-AB v02](https://data.humdata.org/dataset/cod-ab-sle)
(reviewed 2026; source boundaries 2017; CC BY-IGO 3.0). Impact figures are not
prefilled: administrators must enter verified values, periods, and sources in
Settings. Public menu entries DPS, NMSA, and About us are always shown;
the DPS and NMSA entries open their activity pages, with optional official
website links configurable in Settings. About us can be configured there too.
The Strategy 2030 button appears once its text has been added in Settings.

The language selector offers browser-translation guidance for the configured
languages (English, Krio, French, Mandarin Chinese, Spanish by default). It
does not translate or store content itself: readers use their browser's
translation feature, whose supported languages and translation quality vary.
In particular, Krio may not be available in every browser.

The Story desk asks you to preview before saving, scheduling, or publishing.
From the preview you can go back to edit, save a staff-only draft, publish
immediately, or schedule a future publish time (using your browser's local
time). Scheduled stories become public automatically when the time arrives;
no separate scheduler or manual republishing is required. Layout choices are
photo above, photo left, photo right, or text only.

To make words clickable in a story, select the words and use **Insert link**,
then enter a full `https://` or `http://` address. You can also write a
Markdown link such as `[Open mSupply](https://example.com)`.

Reports can be attached as PDF, Word, PowerPoint, Excel, or CSV files up to
25 MB. Attachments are stored privately and public readers receive a download
link only when the story is published. To add a chart, choose Bar, Line, or
Pie in **Add a chart**, enter a title, comma-separated labels and matching
non-negative values, then select **Insert chart at cursor**. The live preview
renders it before you publish.

## Local development and publishing

```sh
npm install
npm run dev
npm run build
npm run preview
```

The site can still be built without Supabase values; the existing Markdown
stories remain available, but staff publishing and database-backed stories
will be inactive until configured.

The site deploys from `main` through `.github/workflows/deploy.yml`.

GitHub Pages URL:
`https://fkoroma722-tech.github.io/Open-mSupply-Hub-Blog/`
