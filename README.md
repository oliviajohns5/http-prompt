# http-prompt

Interactive HTTP request builder — build, send, and replay requests from your terminal. Like `curl` with a REPL.

No config files, no state, no dependencies. Just pure Bash.

## Usage

```bash
bash http-prompt.sh                           # Interactive mode
bash http-prompt.sh https://api.example.com   # Start with a URL
```

## Commands

| Command | Example | What it does |
|---------|---------|-------------|
| `GET <url>` | `GET https://api.example.com/users` | Set method + URL |
| `POST <url>` | `POST https://api.example.com/users` | POST request |
| `PUT <url>` | `PUT https://api.example.com/users/1` | PUT request |
| `DELETE <url>` | `DELETE https://api.example.com/users/1` | DELETE request |
| `header <h>: <v>` | `header Authorization: Bearer token123` | Add a header |
| `body <text>` | `body hello world` | Set raw body |
| `json <json>` | `json {"name":"Alice"}` | Set JSON body + auto-adds Content-Type |
| `send` | — | Execute the request |
| `last` | — | Re-run the previous request |
| `copy` | — | Show the curl command (paste anywhere) |
| `clear` | — | Reset method, URL, headers, body |
| `help` | — | Show command reference |
| `quit` / `exit` | — | Exit |

## Example session

```
$ bash http-prompt.sh

http → help
http → GET https://jsonplaceholder.typicode.com/todos/1
http GET https://... → header Authorization: Bearer mytoken
http GET https://... (h:1) → send

→ GET https://jsonplaceholder.typicode.com/todos/1
  Headers:
    Authorization: Bearer mytoken
──────────────────────────────────────────────────
{
  "userId": 1,
  "id": 1,
  "title": "delectus aut autem",
  "completed": false
}
--- HTTP 200 · 0.04s ---
──────────────────────────────────────────────────

http GET https://... (h:1) → copy

curl -s -w "\n--- HTTP %{http_code} · %{time_total}s ---\n" \
  -X GET \
  -H "Authorization: Bearer mytoken" \
  "https://jsonplaceholder.typicode.com/todos/1"

http GET https://... (h:1) → quit
bye
```

## Why not just use curl?

`http-prompt` is for iterating — when you're building an API call and need to tweak headers, change the body, switch methods, and re-send without editing a giant curl command or digging through bash history.

## Requirements

- Bash 4+
- `curl`

## License

MIT
