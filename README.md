# Visitor Security App

The Flutter app uses the FastAPI service and PostgreSQL database configured by
the `web` project. It no longer calls the legacy PHP/MySQL endpoints in
`visitor/server`.

## Configure the API

The default API URL is:

- Flutter web: `http://127.0.0.1:8000/api/v1`
- Android emulator: `http://10.0.2.2:8000/api/v1`

For a physical phone or another deployment, set `API_BASE_URL` to the reachable
FastAPI URL, including `/api/v1`. For example:

```shell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

## Database and security accounts

Run the web project's Alembic migrations against PostgreSQL before using the
mobile app:

```shell
cd web
alembic upgrade head
```

Each mobile security account must have role `security` and an assigned POS in
the admin user page. The current database uses POS ID `2` for `POS 1 - Gerbang
Utama`; this is the default main gate. If another database uses a different POS
ID, configure `MAIN_POS_ID` in `web/.env` to match it. Other assigned POS
accounts are treated as destination posts. Existing accounts need their POS
assignment filled in after applying the migration.

The app and web now share the PostgreSQL visit records and activity log. The
legacy MySQL data is not imported automatically. Multiple visit destinations
are processed in registration order, one at a time. The registration form
offers destination POS only and does not allow selecting the configured main
gate as a visit destination.
