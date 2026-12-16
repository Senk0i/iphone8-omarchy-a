#!/usr/bin/env bash
# Scan what is staged for commit for anything that looks like a secret.
# Installed as .git/hooks/pre-commit by bootstrap.sh; also run it by hand.
# Exit 1 on a hit. After reviewing a false positive, commit with
#   SECRET_SCAN_REVIEWED=1 git commit ...
set -uo pipefail

# Words that need a human look, plus the shapes of real credentials.
pattern='(api[_-]?key|token|passw(or)?d|secret|private[_-]?key|BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-ant-[A-Za-z0-9_-]{10,}|AKIA[0-9A-Z]{16}|psk=|wpa-psk|bearer [A-Za-z0-9._-]{20,})'

# Hard stops: files that must never be staged, whatever their content.
forbidden='(^|/)(\.claude/|\.claude\.json|\.credentials\.json|\.ssh/|hosts\.yml|system-connections/|[^/]*\.nmconnection|[^/]*\.env|\.env|id_(rsa|ed25519|ecdsa))'

status=0
if git diff --cached --name-only | grep -E "$forbidden"; then
  echo "secret-scan: forbidden file(s) staged (above). Unstage them." >&2
  exit 1
fi

# Added lines only, with their file names; the scanner itself is skipped.
hits=$(git diff --cached -U0 -- . ':!scripts/secret-scan.sh' |
  awk '/^\+\+\+ b\//{f=substr($0,7)} /^\+[^+]/{print f": "substr($0,2)}' |
  grep -inE "$pattern" || true)

if [[ -n $hits ]]; then
  echo "secret-scan: review these staged lines:" >&2
  echo "$hits" >&2
  if [[ ${SECRET_SCAN_REVIEWED:-0} == 1 ]]; then
    echo "secret-scan: SECRET_SCAN_REVIEWED=1, continuing." >&2
  else
    status=1
  fi
else
  echo "secret-scan: clean." >&2
fi
exit $status
