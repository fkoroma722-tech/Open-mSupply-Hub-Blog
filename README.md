# Hub Updates

Public blog for the Open mSupply Hub, Directorate of Pharmaceutical Services, Ministry of Health, Sierra Leone.

Anyone can read it without an account. Hub staff sign in to post, edit and delete updates.

- Hosting: GitHub Pages (free)
- Posts, staff logins and photos: Supabase (free tier)

## Files

| File | What it is |
|---|---|
| `index.html` | The whole website |
| `config.js` | Your Supabase Project URL and anon key go here |
| `supabase/setup.sql` | Creates the database tables, access rules and photo storage |
| `.nojekyll` | Tells GitHub Pages to serve the files as they are |

## Setup (about 20 minutes, once)

### 1. Set up the database in Supabase

1. Sign in at supabase.com and create a new project (choose the region closest to Sierra Leone, e.g. West EU / London).
2. Open **SQL Editor > New query**, paste everything from `supabase/setup.sql`, and click **Run**.
3. Open **Authentication > Sign In / Providers** and switch off **Allow new users to sign up**. Only you will create staff accounts.

### 2. Make yourself the admin

1. Go to **Authentication > Users > Add user > Create new user**. Enter your email and a password, and tick **Auto Confirm User**.
2. In **SQL Editor**, run this with your own email:

```sql
insert into public.editors (user_id, display_name, is_admin)
select id, 'Pharm. Abass Koroma', true from auth.users where email = 'you@example.com';
```

### 3. Connect the site to the database

1. In Supabase open **Project Settings > API** (sometimes called **Data API** / **API Keys**).
2. Copy the **Project URL** and the **anon public** key.
3. Paste both into `config.js`. Never use the `service_role` key.

### 4. Publish on GitHub Pages

1. On github.com create a new **public** repository, e.g. `hub-updates`.
2. Click **Add file > Upload files** and upload `index.html`, `config.js`, `.nojekyll`, `README.md` and the `supabase` folder. Commit.
3. Open **Settings > Pages**. Under **Build and deployment** choose **Deploy from a branch**, branch `main`, folder `/ (root)`, and save.
4. After a minute the site is live at `https://YOUR-GITHUB-NAME.github.io/hub-updates/`.
5. Back in Supabase, open **Authentication > URL Configuration** and set **Site URL** to that address.

## Adding a staff member

1. Supabase **Authentication > Users > Add user**: their email, a temporary password, tick **Auto Confirm User**.
2. SQL Editor:

```sql
insert into public.editors (user_id, display_name)
select id, 'Their Name' from auth.users where email = 'their@email.com';
```

Add `, is_admin` and `true` the same way as above if they should be able to edit or delete everyone's posts.

To remove someone: `delete from public.editors where user_id = (select id from auth.users where email = 'their@email.com');`

## Who can do what

| | Public | Staff (editor) | Admin |
|---|---|---|---|
| Read posts | Yes | Yes | Yes |
| Post an update | | Yes | Yes |
| Edit or delete own posts | | Yes | Yes |
| Edit or delete anyone's posts | | | Yes |

These rules are enforced by the database, so they hold even if someone copies the website code.

## Notes

- Free Supabase projects pause after a week with no activity. Opening the site regularly keeps it awake; if it pauses, restore it from the Supabase dashboard.
- Photos are public once posted. Don't upload pictures showing patients or patient records.
- Draft posts are kept in the browser on the device being used, until published.
