#!/usr/bin/env bash
# Usage: ./browser-handoff.sh start   (prints a one-time link)
#        ./browser-handoff.sh stop    (kills the link)
D="$HOME/.handoff"
PORT="${HANDOFF_PORT:-8790}"   # change if the port is taken
TTL="${HANDOFF_TTL:-30m}"          # link expires by itself after this

stop() {
  for f in "$D"/*.pid; do [ -f "$f" ] && kill "$(cat "$f")" 2>/dev/null; done
  rm -rf "$D"
}

start() {
  stop
  umask 077; mkdir -p "$D"
  KEY=$(openssl rand -hex 24)

  cat > "$D/Caddyfile" <<CFG
{
    admin off
}
:$PORT {
    @login query key=$KEY
    handle @login {
        header Set-Cookie "key=$KEY; Path=/; HttpOnly; Secure; SameSite=Lax"
        redir * / 302
    }
    @ok header_regexp Cookie (^|;\s*)key=$KEY(;|\$)
    handle @ok {
        reverse_proxy localhost:9223 {
            header_up Host localhost:9223
        }
    }
    handle {
        respond "Forbidden" 403
    }
}
CFG

  nohup timeout "$TTL" playwright-cli show --port=9223 >"$D/show.log" 2>&1 & echo $! >"$D/show.pid"
  nohup timeout "$TTL" caddy run --config "$D/Caddyfile" --adapter caddyfile >"$D/caddy.log" 2>&1 & echo $! >"$D/caddy.pid"
  nohup timeout "$TTL" cloudflared tunnel --url http://localhost:$PORT >"$D/tunnel.log" 2>&1 & echo $! >"$D/tunnel.pid"

  for _ in $(seq 30); do
    URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$D/tunnel.log" | grep -v '//api\.' | head -1)
    [ -n "$URL" ] && { echo "$URL/?key=$KEY"; return; }
    sleep 1
  done
  echo "Tunnel failed. See $D/tunnel.log" >&2; cat "$D/tunnel.log" >&2; stop; exit 1
}

case "$1" in
  start) start ;;
  stop) stop ;;
  *) echo "Usage: $0 start|stop" >&2; exit 1 ;;
esac
