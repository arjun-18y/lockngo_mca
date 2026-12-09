# LockNGo Local Setup

This guide covers the React frontend, Supabase project, and optional Spring Boot email backend.

## Requirements

- Node.js and npm
- Java 17
- Maven
- A Supabase project for authentication and app data
- A Gmail account with 2-Step Verification and an App Password, if booking emails are needed

## 1. Install frontend dependencies

From the repository root:

```powershell
npm.cmd install
```

On Windows, use `npm.cmd` if PowerShell blocks the `npm` script.

## 2. Configure Supabase

Create or select a Supabase project. In **Project Settings → API Keys**, copy the Project URL and the **publishable** key. The legacy `anon` key also works. Never use a `service_role` or `secret` key in the frontend.

Copy `.env.example` to `.env` in the repository root, then set your own project's values. Do not commit `.env`:

```env
VITE_SUPABASE_URL=https://<project-ref>.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=<publishable-key-or-legacy-anon-key>
VITE_BACKEND_URL=http://localhost:8082
```

These `VITE_*` values are exposed to the browser. Only put the Supabase URL, publishable/anon key, and local backend URL here. Do not put database passwords, Gmail App Passwords, or Supabase secret keys in this file.

### Set up the database schema

For a **new, empty Supabase project**, open its SQL Editor and run the migration files below, one at a time, in filename order:

1. `supabase/migrations/20251109072522_32db03a4-3d34-4c44-889b-a91f99d8e5c8.sql`
2. `supabase/migrations/20260307223000_booking_lifecycle_controls.sql`
3. `supabase/migrations/20260308091500_admin_incidents.sql`
4. `supabase/migrations/20260312110000_dynamic_locker_sizes_and_station_seed.sql`
5. `supabase/migrations/20260312123000_india_50_station_seed_and_size_dimensions.sql`
6. `supabase/migrations/20260312133000_auto_seed_india_50_stations.sql`
7. `supabase/migrations/20260316194500_atomic_booking_reservation.sql`

These create the app tables, policies, booking functions, incident support, and sample station/locker data. Don’t rerun the initial schema migration on a project that already has these tables.

### Configure local authentication

In Supabase Auth settings, set the local Site URL to `http://localhost:8080` and allow that URL for redirects. For local development, you can turn off email confirmation. Supabase’s default email sender is restricted; configure a custom SMTP provider if confirmation emails must reach users outside your Supabase organization.

Users from another Supabase project do not transfer automatically. Sign up again in this project. To make a user an admin, copy their UUID from **Authentication → Users** and run:

```sql
insert into public.user_roles (user_id, role)
values ('<USER_UUID>', 'admin')
on conflict (user_id, role) do nothing;
```

## 3. Run the frontend

From the repository root:

```powershell
npm.cmd run dev -- --host 127.0.0.1
```

Open `http://127.0.0.1:8080`. Keep this terminal open. Restart the Vite server after changing `.env`.

## 4. Configure booking confirmation email (optional)

Booking data is saved in Supabase. Sending the confirmation email is a separate optional feature provided by the Spring Boot backend at `http://localhost:8082`.

### Gmail setup

Use a Gmail account you control; it does not need to be a special `noreply` account. Turn on Google 2-Step Verification, then create an App Password from your Google Account’s **Security → App passwords** page. Use that App Password, not your normal Gmail password. Keep it private and revoke it if it is exposed.

### Start the backend

The backend also needs a database connection. In Supabase, open **Connect → Session pooler** and copy the host and username. Use the database password for the project. The backend stores its own tables with the `backend_` prefix.

Open a **second PowerShell window** in the repository root and run the following, replacing the pooler host, username, and Gmail address. The password prompts hide what you type. Run each line as shown; do not add trailing backslashes.

```powershell
Set-Location .\backend
$env:PORT = "8082"
$env:DB_URL = "jdbc:postgresql://<session-pooler-host>:5432/postgres?sslmode=require"
$env:DB_USER = "<session-pooler-username>"
$db = Read-Host "Supabase database password" -AsSecureString
$env:DB_PASSWORD = [System.Net.NetworkCredential]::new("", $db).Password
$env:MAIL_USERNAME = "<your-gmail-address>"
$mail = Read-Host "Google App Password" -AsSecureString
$env:MAIL_APP_PASSWORD = ([System.Net.NetworkCredential]::new("", $mail).Password).Replace(" ", "")
$env:MAIL_FROM = $env:MAIL_USERNAME
mvn spring-boot:run
```

Keep this terminal open. A successful start shows `Started LockNGoBackendApplication`. The database and mail variables must be set in the same PowerShell window that runs Maven. They are not stored in `.env`.

If you change `VITE_BACKEND_URL`, restart the frontend too. A booking can succeed even if email delivery fails; the booking is not emailed retroactively after fixing SMTP.

## Troubleshooting

- **Cannot reach Supabase:** Check the URL/key in `.env`, confirm Supabase Auth and PostgREST are healthy, then restart Vite.
- **Email HTTP 404:** The Spring backend is not running at `VITE_BACKEND_URL`, or the URL points to a frontend server. Start the backend on port 8082.
- **Email authentication failed:** Verify `MAIL_USERNAME` is the account that created the App Password, 2-Step Verification is enabled, and the newly generated App Password was entered at the hidden prompt. Do not put the password in the prompt text.
- **Backend database connection failed:** Recheck the Session pooler host, username, project database password, and port from Supabase’s Connect dialog.
- **Email confirmation signup is restricted:** Supabase’s default SMTP is limited. Disable confirmation for local-only development or configure custom SMTP for wider delivery.
