# MeChat – Xano backend setup (Step 1)

> **Status: built.** The backend lives as XanoScript in `xano/` and is pushed with the Xano CLI
> (`xano workspace push -d ./xano --dry-run`, then without `--dry-run`).
> - Base URL: `https://x8ki-letl-twmt.n7.xano.io/api:mechat-app`
> - API group `mechat` (canonical `mechat-app`); the starter template's email "Authentication" group was removed.
> - `user` keeps its optional `email`/`password` fields from the template (unused, nullable); `phone` is added with a unique index.
> - Responses return users as `{id, created_at, name, phone}` only (no password hash).
> - `auth/verify_code`: `name` is optional (only used when the phone signs in for the first time).
> - `POST chats` also returns 404 `User not found` for an unknown `user_id`.
> - Free plan rate limit: 10 requests per 20 seconds.
>
> The manual click-through steps below are kept for reference.

The app talks to one Xano API group. Everything below is what the iOS code will expect,
so keep the **names exactly as written** (tables, fields, endpoint paths, inputs).

Design choices for v1:
- Login = phone + SMS code. For now the backend accepts the fixed code `123456`;
  real SMS (Twilio) can be added later inside `auth/send_code` without changing the app.
- Chats are 1-to-1 (two users). Group chats can come later with a `chat_member` table.
- Timestamps are Xano's default: milliseconds since 1970 (integer).

---

## 1. Workspace

1. Create a new workspace in Xano (e.g. "MeChat").
2. Open **API** → create an API group named `mechat`.
3. Copy the group's **Base URL**. It looks like
   `https://x1a2-b3c4-d5e6.n7.xano.io/api:AbCdEfGh` — the app needs this.

## 2. Tables (Database → Add Table)

### `user`
A new workspace usually already has a `user` table with **Authentication enabled** — keep that setting on.
- Keep: `id`, `created_at`, `name` (text)
- Add: `phone` (text) → add a **unique index** on `phone`
- Delete `email` and `password` (we don't use them; an empty unique `email` would also block a 2nd user)

### `chat`
| field | type |
|---|---|
| `id`, `created_at` | (automatic) |
| `user1_id` | table reference → `user` |
| `user2_id` | table reference → `user` |
| `last_message_text` | text |
| `last_message_at` | timestamp |

### `message`
| field | type |
|---|---|
| `id`, `created_at` | (automatic) |
| `chat_id` | table reference → `chat` |
| `sender_id` | table reference → `user` |
| `text` | text |
| `client_id` | text (UUID made by the phone, used to match "sending…" messages) |

Add an index on `message.chat_id` (+ `created_at`).

---

## 3. Endpoints (in API group `mechat`)

"Auth: user" = in the endpoint settings turn on **Authentication** and pick the `user` table.
Then the signed-in user's id is available as `$auth.id`.

### POST `auth/send_code` — Auth: none
- Inputs: `phone` (text)
- Functions: none for now (later: generate code + send SMS via Twilio)
- Response: `ok` = `true`

### POST `auth/verify_code` — Auth: none
- Inputs: `phone` (text), `code` (text), `name` (text)
- Functions:
  1. **Precondition**: `$input.code` equals `123456` → error type *Access denied*, message `Wrong code`
  2. **Get Record** from `user`, field `phone` = `$input.phone` → variable `user`
  3. **Conditional**: if `user` == `null`
     - **Add Record** in `user`: `name` = `$input.name`, `phone` = `$input.phone` → variable `new_user`
     - **Update Variable** `user` = `new_user`
  4. **Create Authentication Token**: table `user`, id = `$user.id`, expiration `2592000` (30 days) → variable `authToken`
- Response: `authToken` = `$authToken`, `user` = `$user`

### GET `auth/me` — Auth: user
- **Get Record** from `user`, `id` = `$auth.id` → `user`
- Response: `$user`

### GET `users` — Auth: user
- **Query All Records** from `user`, custom query: `db:user.id != $auth.id`
- Response: the list
- (Dev shortcut: returns everyone. Later we replace it with a lookup by the phone numbers in the device contacts.)

### GET `chats` — Auth: user
- **Query All Records** from `chat`, custom query:
  `db:chat.user1_id = $auth.id` **OR** `db:chat.user2_id = $auth.id`
- Sort: `last_message_at` descending
- Response: the list

### POST `chats` — Auth: user  (create or reuse a 1-to-1 chat)
- Inputs: `user_id` (integer)
- Functions:
  1. **Precondition**: `$input.user_id` != `$auth.id` → message `Can't chat with yourself`
  2. **Query All Records** from `chat`, return type **single**, custom query (two groups joined by OR):
     (`db:chat.user1_id = $auth.id` AND `db:chat.user2_id = $input.user_id`)
     OR (`db:chat.user1_id = $input.user_id` AND `db:chat.user2_id = $auth.id`) → variable `chat`
  3. **Conditional**: if `chat` == `null`
     - **Add Record** in `chat`: `user1_id` = `$auth.id`, `user2_id` = `$input.user_id` → `new_chat`
     - **Update Variable** `chat` = `new_chat`
- Response: `$chat`

### GET `messages` — Auth: user
- Inputs: `chat_id` (integer), `since` (integer, default `0`)
- Functions:
  1. **Get Record** from `chat`, `id` = `$input.chat_id` → `chat`
  2. **Precondition**: `chat` != null AND (`chat.user1_id` = `$auth.id` OR `chat.user2_id` = `$auth.id`) → error *Access denied*
  3. **Query All Records** from `message`, custom query:
     `db:message.chat_id = $input.chat_id` AND `db:message.created_at > $input.since`,
     sort `created_at` ascending
- Response: the list

### POST `messages` — Auth: user
- Inputs: `chat_id` (integer), `text` (text), `client_id` (text)
- Functions:
  1–2. Same Get Record + Precondition as GET `messages`
  3. **Precondition**: `$input.text` is not empty
  4. **Add Record** in `message`: `chat_id`, `sender_id` = `$auth.id`, `text`, `client_id` → `message`
  5. **Edit Record** in `chat` (id = `$input.chat_id`): `last_message_text` = `$message.text`,
     `last_message_at` = `$message.created_at`
- Response: `$message`

---

## 4. Test it (Run & Debug in Xano)

1. `auth/verify_code` with `{"phone": "+15551112222", "code": "123456", "name": "Test One"}` → you get an `authToken`.
2. Do it again with a second phone/name so there are two users.
3. With user 1's token: `POST chats {"user_id": 2}` → a chat. Call it again → **same** chat id.
4. `POST messages {"chat_id": 1, "text": "Hi", "client_id": "test-1"}`, then `GET messages?chat_id=1`.
5. `GET chats` → the chat with `last_message_text` = "Hi".

When this works, send the Base URL (and paste any endpoint response that looks different from the above).
