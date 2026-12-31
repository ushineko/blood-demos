#!/usr/bin/env bash
# Talk to `blood lsp` the way an editor does: open a file with an unsaved mistake in it, and print
# the diagnostic that comes back. The file on disk is not changed.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
file="lessons/07-tooling/main.blood"
uri="file://$PWD/$file"

send() { printf 'Content-Length: %d\r\n\r\n%s' "${#1}" "$1" >&"${lsp[1]}"; }

# receive: read one message into $body.
receive() {
    local line length=0
    while IFS= read -r -t 30 line <&"${lsp[0]}"; do
        line="${line%$'\r'}"
        [[ -n "$line" ]] || break
        [[ "$line" == Content-Length:* ]] && length="${line#*: }"
    done
    ((length)) || { printf 'the language server stopped answering\n' >&2; exit 1; }
    LC_ALL=C IFS= read -r -t 30 -N "$length" body <&"${lsp[0]}"
}

# The mistake: a number where the text belongs. This also escapes the file for JSON.
text="$(sed -e 's/count(text)\.len()/count(5).len()/' -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/$/\\n/' "$file" | tr -d '\n')"

coproc lsp { blood lsp --stdio 2>/dev/null; }
server=$!
trap 'kill "$server" 2>/dev/null || true' EXIT
send '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"processId":null,"rootUri":"file://'"$PWD"'","capabilities":{}}}'
receive
send '{"jsonrpc":"2.0","method":"initialized","params":{}}'
send '{"jsonrpc":"2.0","method":"textDocument/didOpen","params":{"textDocument":{"uri":"'"$uri"'","languageId":"blood","version":1,"text":"'"$text"'"}}}'

body=""
until [[ "$body" == *'"textDocument/publishDiagnostics"'*'"message"'* ]]; do receive; done
grep -o '"message":"[^"]*"' <<<"$body" | sort -u
