#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$repo_root/mac-diagnostics/scripts/dns_probe.sh"
test_root="$(mktemp -d "${TMPDIR:-/tmp}/mac-dns-tests.XXXXXX")"
trap 'rm -rf "$test_root"' EXIT
probe_log="$test_root/probes"

# Mock only network/system commands, leaving query parsing and assessment real.
scutil() {
  printf 'resolver #1\n  nameserver[0] : 192.0.2.53\n'
}

dig() {
  local server=default domain="" arg expect_domain=0 status=NOERROR
  for arg in "$@"; do
    case "$arg" in
      @*) server="${arg#@}" ;;
      -q) expect_domain=1 ;;
      *) if [ "$expect_domain" -eq 1 ]; then domain="${arg%.}"; expect_domain=0; fi ;;
    esac
  done
  printf 'dig %s %s\n' "$server" "$domain" >> "$probe_log"
  case "$DNS_SCENARIO:$server:$domain" in
    all-fail:*|provider-timeout:default:*|native-works:default:*|public-blocked:8.*|google-primary-blocked:8.8.8.8:*)
      printf ';; connection timed out; no servers could be reached\n'
      return 9 ;;
    servfail:default:*) status=SERVFAIL ;;
    refused:default:*) status=REFUSED ;;
    nxdomain:default:*) status=NXDOMAIN ;;
    single-domain:default:apple.com|target-only:*:affected.example.com) status=NXDOMAIN ;;
    transient:default:apple.com)
      if [ "$(awk '$1 == "dig" && $2 == "default" && $3 == "apple.com" {n++} END {print n+0}' "$probe_log")" -eq 1 ]; then
        status=SERVFAIL
      fi ;;
  esac
  printf ';; ->>HEADER<<- opcode: QUERY, status: %s, id: 1\n' "$status"
  if [ "$status" = NOERROR ]; then
    case "$DNS_SCENARIO:$server" in
      nodata:default) ;;
      cname-only:default) printf '%s. 60 IN CNAME alias.example.com.\n' "$domain" ;;
      *) printf '%s. 60 IN A 192.0.2.10\n' "$domain" ;;
    esac
  fi
  printf ';; Query time: 12 msec\n;; SERVER: %s#53\n' "$server"
  # DNS SERVFAIL/NXDOMAIN are often successful command executions.
  return 0
}

curl() {
  local domain="" arg
  for arg in "$@"; do
    case "$arg" in https://*) domain="${arg#https://}"; domain="${domain%/}" ;; esac
  done
  printf 'curl native %s\n' "$domain" >> "$probe_log"
  case "$DNS_SCENARIO:$domain" in
    provider-timeout:*|servfail:*|refused:*|nxdomain:*|nodata:*|cname-only:*|all-fail:*|native-fails:*|target-only:affected.example.com)
      printf 'curl: (6) Could not resolve host\nremote_ip=\nhttp_code=000\n'
      return 6 ;;
    single-domain:apple.com)
      printf 'curl: (6) Could not resolve host\nremote_ip=\nhttp_code=000\n'
      return 6 ;;
    https-fails:*)
      printf 'curl: (60) TLS certificate failure\nremote_ip=192.0.2.10\nhttp_code=000\n'
      return 60 ;;
    native-inconclusive:*)
      printf 'curl: (28) Connection timed out\nremote_ip=\nhttp_code=000\n'
      return 28 ;;
  esac
  printf 'remote_ip=192.0.2.10\nhttp_code=200\nlookup_seconds=0.01\n'
}

assert_assessment() {
  local scenario="$1" expected="$2" output
  shift 2
  : > "$probe_log"
  output="$(DNS_SCENARIO="$scenario" dns_probe_main "$@")"
  if ! printf '%s\n' "$output" | grep -Fxq "assessment=$expected"; then
    printf 'FAIL: %s expected %s\n%s\n' "$scenario" "$expected" "$output" >&2
    exit 1
  fi
  if [ "$(awk '$1 == "dig" {n++} END {print n+0}' "$probe_log")" -lt 12 ]; then
    printf 'FAIL: missing repeated comparisons\n' >&2
    exit 1
  fi
  printf 'PASS: %s -> %s\n' "$scenario" "$expected"
}

assert_assessment healthy no-dns-failure-observed
for scenario in provider-timeout servfail refused nxdomain nodata cname-only; do
  assert_assessment "$scenario" configured-dns-path-suspected
done
assert_assessment native-works dig-default-discrepancy
assert_assessment native-fails macos-resolver-path-suspected
assert_assessment public-blocked public-dns-unavailable
assert_assessment google-primary-blocked no-dns-failure-observed
assert_assessment all-fail inconclusive-or-intermittent
assert_assessment single-domain domain-specific-resolver-discrepancy
assert_assessment transient inconclusive-or-intermittent
assert_assessment https-fails no-dns-failure-observed
assert_assessment native-inconclusive no-dns-failure-observed
assert_assessment target-only target-dns-failure --public-target affected.example.com

for target in '' intranet foo.local corp.internal app.test host.invalid private.home.arpa bad.example/ 'bad.example;id' 192.0.2.1; do
  : > "$probe_log"
  if DNS_SCENARIO=healthy dns_probe_main --public-target "$target" > /dev/null 2>&1; then
    printf 'FAIL: accepted private/invalid target %s\n' "$target" >&2
    exit 1
  fi
  if [ -s "$probe_log" ]; then
    printf 'FAIL: invalid/private target caused network probes\n' >&2
    exit 1
  fi
done
printf 'PASS: private and invalid targets rejected before probing\n'

output="$(
  dns_has() { [ "$1" != curl ]; }
  DNS_SCENARIO=provider-timeout dns_probe_main
)"
printf '%s\n' "$output" | grep -Fxq 'assessment=resolver-discrepancy'
printf 'PASS: missing native evidence does not establish an application DNS failure\n'

output="$(
  dns_has() { [ "$1" != dig ]; }
  dns_probe_main || [ "$?" -eq 1 ]
)"
printf '%s\n' "$output" | grep -Fxq 'assessment=unavailable'
printf 'PASS: missing dig is unavailable, not healthy\n'
