# Local Setup: Prodapt Admin UI + Spring Boot Backend

This sets up two repos talking to each other on your machine:

- **Backend** — `killbill springboot` (Spring Boot, Kill Bill-compatible API), port `7070`
- **Frontend** — `killbill-admin-ui` (this repo, KAUI/Prodapt UI), port `3000`

Frontend calls backend over HTTP. Backend uses an in-memory H2 database (no setup
needed). Frontend needs its own MySQL/MariaDB database for its own tables
(users, tenants, sessions) — separate from anything the backend stores.

```
┌─────────────────────┐        HTTP :7070        ┌──────────────────────┐
│  killbill-admin-ui   │ ────────────────────────▶│  killbill springboot │
│  (Rails, port 3000)  │   /1.0/kb/...             │  (Spring Boot)       │
└──────────┬───────────┘                           └──────────┬───────────┘
           │ MySQL/MariaDB :3306                               │ H2 (in-memory)
           ▼                                                   ▼
     kaui_users, kaui_tenants, ...                    accounts, invoices, ...
```

---

## 1. Prerequisites

| Tool | Version | Check |
|---|---|---|
| Java | 17+ | `java -version` |
| Maven | (wrapper included, no install needed) | — |
| Ruby | 3.2.2+ | `ruby -v` |
| rbenv | any | `rbenv -v` |
| Docker | any | `docker -v` |
| Homebrew | any (macOS) | `brew -v` |

If Ruby isn't 3.2.2+, install via rbenv:

```bash
brew install rbenv ruby-build
rbenv install 3.2.2
cd killbill-admin-ui
rbenv local 3.2.2
eval "$(rbenv init -)"
```

The `mysql2` gem needs a MySQL client library to compile its native extension:

```bash
brew install mysql-client
```

---

## 2. Database setup (frontend's own DB, via Docker)

KAUI (the frontend) needs a MySQL/MariaDB instance for its own tables
(`kaui_users`, `kaui_tenants`, `kaui_allowed_users`, ...). This is **not** the
backend's database — the backend uses its own in-memory H2 DB automatically.

```bash
docker run -d --name kaui-mysql \
  -p 3306:3306 \
  -e MYSQL_ROOT_PASSWORD=root \
  -e MYSQL_DATABASE=kaui \
  mariadb:10.11
```

Verify it's up:

```bash
docker exec kaui-mysql mysqladmin ping -uroot -proot
```

To stop/remove it later:

```bash
docker stop kaui-mysql && docker rm kaui-mysql
```

---

## 3. Backend setup & run (`killbill springboot`)

No external database needed — the `local` Spring profile uses an in-memory H2
database that resets on every restart, and a bootstrap tenant is created
automatically.

```bash
cd "killbill springboot"

# compile (sanity check)
./mvnw -q compile

# run (foreground — leave this terminal open)
./mvnw spring-boot:run
```

Runs on **http://127.0.0.1:7070**. Default credentials, already wired to match
the frontend's defaults:

| | |
|---|---|
| Root user (login) | `admin` / `password` |
| Bootstrap tenant | api key `bob` / api secret `lazar` |

Sanity check once it's up:

```bash
curl -u admin:password \
  -H "X-Killbill-ApiKey: bob" -H "X-Killbill-ApiSecret: lazar" \
  http://127.0.0.1:7070/1.0/kb/security/permissions
```

Should return a JSON array of permission strings with HTTP 200.

### Run it detached (background), if you don't want to keep a terminal open

```bash
cd "killbill springboot"
nohup ./mvnw -q spring-boot:run > /tmp/springboot_server.log 2>&1 &
disown
```

Check logs: `tail -f /tmp/springboot_server.log`
Stop it: `lsof -ti :7070 | xargs kill`

---

## 4. Frontend setup & run (`killbill-admin-ui`)

This repo is a Rails **engine** (not a standalone app) — it's run via the
`test/dummy` host app that ships in the repo.

```bash
cd killbill-admin-ui
eval "$(rbenv init -)"

# point mysql2's native build at the brew-installed client lib
bundle config build.mysql2 \
  --with-mysql-dir=/opt/homebrew/opt/mysql-client \
  --with-mysql-config=/opt/homebrew/opt/mysql-client/bin/mysql_config

bundle install
```

Run migrations against the MariaDB container from step 2:

```bash
RAILS_ENV=development DB_HOST=127.0.0.1 DB_USER=root DB_PASSWORD=root DB_PORT=3306 \
  bundle exec rails db:migrate
```

Start the server (make sure the backend from step 3 is already running):

```bash
RAILS_ENV=development DB_HOST=127.0.0.1 DB_USER=root DB_PASSWORD=root DB_PORT=3306 \
  bundle exec rails s -p 3000
```

Open **http://127.0.0.1:3000/kaui** — log in with `admin` / `password`.

The backend URL defaults to `http://127.0.0.1:7070` (see
`test/dummy/config/initializers/killbill_client.rb`). Override with
`KILLBILL_URL=http://some-other-host:port` if needed.

### Run it detached (background)

```bash
cd killbill-admin-ui
eval "$(rbenv init -)"
nohup env RAILS_ENV=development DB_HOST=127.0.0.1 DB_USER=root DB_PASSWORD=root DB_PORT=3306 \
  bundle exec rails s -p 3000 -b 0.0.0.0 > /tmp/kaui_server.log 2>&1 &
disown
```

Check logs: `tail -f /tmp/kaui_server.log`
Stop it: `lsof -ti :3000 | xargs kill`

### First login — register the tenant

On first login, KAUI has no tenant registered yet and will redirect you to
**Admin → Tenants → New**. Fill in:

- API key: `bob`
- API secret: `lazar`
- Name: anything (e.g. `local`)

This is a one-time step; KAUI stores it (encrypted) in its own database.

---

## 5. Everything in order (quick reference)

```bash
# 1. DB for frontend
docker run -d --name kaui-mysql -p 3306:3306 \
  -e MYSQL_ROOT_PASSWORD=root -e MYSQL_DATABASE=kaui mariadb:10.11

# 2. Backend (separate terminal)
cd "killbill springboot" && ./mvnw spring-boot:run

# 3. Frontend (separate terminal, after backend is up)
cd killbill-admin-ui
eval "$(rbenv init -)"
RAILS_ENV=development DB_HOST=127.0.0.1 DB_USER=root DB_PASSWORD=root DB_PORT=3306 \
  bundle exec rails s -p 3000
```

Then open http://127.0.0.1:3000/kaui and log in with `admin` / `password`.

---

## 6. Troubleshooting

**`mysql2` fails to install / native extension build error**
Install the MySQL client lib and point bundler at it (see step 4):
`brew install mysql-client` then the `bundle config build.mysql2 ...` command above.

**Backend: `Web server failed to start. Port 7070 was already in use.`**
A previous instance is still running. Find and stop it:
`lsof -ti :7070 | xargs kill`

**Frontend: `Failed to open TCP connection to 127.0.0.1:7070`**
The backend isn't running (or died). Start/restart it first — the frontend
has nothing to talk to otherwise.

**Frontend 500 on login, `Connection refused`**
Same as above — check the backend is actually listening: `lsof -i :7070`.

**Long-running background processes getting killed unexpectedly**
Use `nohup ... & disown` (as shown above) rather than a plain backgrounded
shell command, so the process survives independent of the shell/session that
started it.
