# LockNGo Spring Boot Backend

This optional Java 17 backend sends booking confirmation emails through Gmail SMTP. Frontend booking and account data use Supabase directly.

For complete setup instructions, including safe PowerShell prompts for the database password and Gmail App Password, see [`../SETUP.md`](../SETUP.md).

The email endpoint is `POST /api/email/booking-confirmation`. The backend uses Supabase Postgres when `DB_URL`, `DB_USER`, and `DB_PASSWORD` are configured. Its own JPA tables use the `backend_` prefix. Set `PORT=8082` for local development to match the frontend's `VITE_BACKEND_URL`.

Never commit database passwords or Gmail App Passwords.
