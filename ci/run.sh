#!/usr/bin/env bash
# Dijalankan DI SERVER (152.118.116.155) oleh workflow CI lewat SSH.
# Ubah isi file ini untuk menambah pemeriksaan.
set -euo pipefail

echo "== Host: $(hostname) | $(date -u +%FT%TZ)"

# 1. Semua file markdown harus ada dan tidak kosong
empty=$(find . -name '*.md' -empty -not -path './.git/*' || true)
if [ -n "$empty" ]; then
  echo "File markdown kosong:"; echo "$empty"; exit 1
fi

# 2. Link relatif [teks](file.md) harus menunjuk ke file yang ada
fail=0
while IFS= read -r f; do
  dir=$(dirname "$f")
  grep -oE '\]\(([^)#: ]+\.md)(#[^)]*)?\)' "$f" 2>/dev/null | sed -E 's/^\]\(([^)#]+).*/\1/' | while read -r link; do
    [ -e "$dir/$link" ] || { echo "Link rusak di $f -> $link"; echo x >> /tmp/ci_broken_$$; }
  done
done < <(find . -name '*.md' -not -path './.git/*')
if [ -e /tmp/ci_broken_$$ ]; then rm -f /tmp/ci_broken_$$; fail=1; fi

# 3. markdownlint jika tersedia di server
if command -v markdownlint >/dev/null 2>&1; then
  markdownlint '**/*.md' --ignore rag || true
fi

exit $fail
