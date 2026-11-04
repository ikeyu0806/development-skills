#!/usr/bin/env bash
set -u

dns_usage() {
  cat <<'USAGE'
Usage: dns_probe.sh [--public-target hostname] [--help]

Compare A lookups for apple.com and example.com using dig's default resolver
and Google Public DNS (8.8.8.8 / 8.8.4.4), twice each. Also check native name
resolution with bounded, direct HTTPS HEAD requests. No settings are changed.

  --public-target HOST  Also compare a verified public hostname. This explicitly
                        sends that name to Google; never use internal names.
  --help                Show this help.

Queries have short timeouts; an offline run can still take about a minute.
The exit status reports collection/usage errors, not whether DNS is healthy.
USAGE
}

dns_has() {
  command -v "$1" >/dev/null 2>&1
}

dns_query() {
  local domain="$1" server="$2" output status rcode
  # Apple's bundled dig lacks newer flags such as -r. Override query defaults
  # with options supported by macOS rather than depending on a Homebrew build.
  local query_args=(-q "${domain}." -t A
    +time=2 +tries=1 +fail +notrace +recurse +nosearch +notcp +noshort
    +noall +comments +answer +stats)
  [ "$server" = default ] || query_args+=("@$server")
  if output="$(dig "${query_args[@]}" 2>&1)"; then
    status=0
  else
    status=$?
  fi
  rcode="$(printf '%s\n' "$output" | sed -nE 's/.*status: ([A-Z0-9]+),.*/\1/p' | head -n 1)"
  DNS_QUERY_OK=0
  DNS_QUERY_STATE="${rcode:-transport-or-tool-error}"
  if [ "$status" -eq 0 ] && [ "$rcode" = NOERROR ]; then
    if printf '%s\n' "$output" | awk '$3 == "IN" && $4 == "A" {found=1} END {exit !found}'; then
      DNS_QUERY_OK=1
      DNS_QUERY_STATE=address
    else
      DNS_QUERY_STATE=NOERROR-no-A-address
    fi
  fi
  printf '\n### %s via %s\n```text\n' "$domain" "$server"
  printf '%s\nexit_status=%s result=%s\n```\n' "$output" "$status" "$DNS_QUERY_STATE"
}

dns_native_query() {
  local domain="$1" output status
  DNS_NATIVE_STATE=unavailable
  if ! dns_has curl; then
    printf '\nnative_lookup=%s result=unavailable (curl missing)\n' "$domain"
    return
  fi
  # Ignore curlrc and proxies so a proxy does not perform the DNS lookup for us.
  # Do not follow redirects: only the known public hostname is contacted.
  if output="$(curl -q --noproxy '*' -sS -I -o /dev/null \
    --connect-timeout 2 --max-time 4 \
    -w 'remote_ip=%{remote_ip}\nhttp_code=%{http_code}\nlookup_seconds=%{time_namelookup}\n' \
    "https://${domain}/" 2>&1)"; then
    status=0
  else
    status=$?
  fi
  if [ "$status" -eq 6 ]; then
    DNS_NATIVE_STATE=dns-failure
  elif printf '%s\n' "$output" | awk '/^remote_ip=./ {found=1} END {exit !found}'; then
    DNS_NATIVE_STATE=resolved
  else
    DNS_NATIVE_STATE=inconclusive
  fi
  printf '\n### %s via native HTTPS lookup\n```text\n' "$domain"
  printf '%s\nexit_status=%s result=%s\n```\n' "$output" "$status" "$DNS_NATIVE_STATE"
}

dns_probe_main() {
  local public_target="" label domain round index server default_ok google_ok
  local default_successes=0 google_successes=0 native_failures=0 native_resolved=0
  local control_mismatches=0 native_mismatches=0 target_mismatch=0
  local target_failures=0 target_native_failures=0
  local domains=(apple.com example.com)
  local mismatches=(0 0 0) native_mismatch_counts=(0 0 0)

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --public-target)
        if [ "$#" -lt 2 ] || [ -n "$public_target" ]; then
          printf '%s\n' '--public-target requires one public hostname' >&2
          return 2
        fi
        public_target="$(printf '%s' "${2%.}" | tr '[:upper:]' '[:lower:]')"
        if [ -z "$public_target" ]; then
          printf '%s\n' '--public-target requires a nonempty public hostname' >&2
          return 2
        fi
        shift
        ;;
      --help|-h) dns_usage; return 0 ;;
      *) printf 'Unknown argument: %s\n' "$1" >&2; return 2 ;;
    esac
    shift
  done

  if [ -n "$public_target" ]; then
    if [ "${#public_target}" -gt 253 ] || ! [[ "$public_target" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,63}$ ]]; then
      printf 'Invalid public hostname: %s\n' "$public_target" >&2
      return 2
    fi
    local labels
    IFS=. read -r -a labels <<< "$public_target"
    for label in "${labels[@]}"; do
      if [ "${#label}" -gt 63 ]; then
        printf '%s\n' 'Hostname labels must be at most 63 characters' >&2
        return 2
      fi
    done
    case "$public_target" in
      *.local|*.localhost|*.internal|*.lan|*.test|*.invalid|*.arpa|*.onion)
        printf '%s\n' 'Internal/reserved hostnames must not be sent to public DNS' >&2
        return 2 ;;
    esac
    case "$public_target" in
      apple.com|example.com) ;;
      *) domains+=("$public_target") ;;
    esac
  fi

  printf '\n## DNS Resolver Comparison\n'
  printf 'timestamp=%s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
  printf '%s\n' 'Two rounds; public controls only unless --public-target is supplied.'
  if dns_has scutil; then
    printf '\n### macOS resolver routing (including scoped/VPN resolvers)\n```text\n'
    scutil --dns 2>&1 || true
    printf '```\n'
  fi
  if ! dns_has dig; then
    printf '\nassessment=unavailable\ndig is missing; DNS health was not established.\n'
    return 1
  fi

  for round in 1 2; do
    printf '\n## DNS Round %s\n' "$round"
    for index in "${!domains[@]}"; do
      domain="${domains[$index]}"
      dns_query "$domain" default
      default_ok="$DNS_QUERY_OK"
      google_ok=0
      for server in 8.8.8.8 8.8.4.4; do
        dns_query "$domain" "$server"
        google_ok=$((google_ok + DNS_QUERY_OK))
      done
      dns_native_query "$domain"
      if [ "$default_ok" -eq 0 ] && [ "$google_ok" -gt 0 ]; then
        mismatches[$index]=$((mismatches[index] + 1))
      fi
      if [ "$default_ok" -eq 1 ] && [ "$google_ok" -gt 0 ] && [ "$DNS_NATIVE_STATE" = dns-failure ]; then
        native_mismatch_counts[$index]=$((native_mismatch_counts[index] + 1))
      fi
      # An optional affected domain must not turn a domain fault into an outage.
      if [ "$index" -lt 2 ]; then
        default_successes=$((default_successes + default_ok))
        [ "$google_ok" -eq 0 ] || google_successes=$((google_successes + 1))
        [ "$DNS_NATIVE_STATE" != dns-failure ] || native_failures=$((native_failures + 1))
        [ "$DNS_NATIVE_STATE" != resolved ] || native_resolved=$((native_resolved + 1))
      else
        if [ "$default_ok" -eq 0 ] && [ "$google_ok" -eq 0 ]; then
          target_failures=$((target_failures + 1))
        fi
        [ "$DNS_NATIVE_STATE" != dns-failure ] || target_native_failures=$((target_native_failures + 1))
      fi
    done
  done

  for index in 0 1; do
    [ "${mismatches[$index]}" -lt 2 ] || control_mismatches=$((control_mismatches + 1))
    [ "${native_mismatch_counts[$index]}" -lt 2 ] || native_mismatches=$((native_mismatches + 1))
  done
  [ "${mismatches[2]}" -lt 2 ] || target_mismatch=1
  printf '\n## DNS Assessment\n'
  if [ "$control_mismatches" -eq 2 ] && [ "$native_failures" -eq 4 ]; then
    printf '%s\n' 'assessment=configured-dns-path-suspected' \
      'Both controls repeatedly failed on the default/native path while Google answered.' \
      'A Google DNS workaround is plausible. The ISP itself is not yet proven responsible.'
  elif [ "$control_mismatches" -eq 2 ] && [ "$native_resolved" -gt 0 ]; then
    printf '%s\n' 'assessment=dig-default-discrepancy' \
      'Default dig queries failed but native resolution worked for at least one control.' \
      'Check macOS cache, scoped resolvers, VPN, and DNS proxy routing before changing DNS.'
  elif [ "$control_mismatches" -eq 2 ]; then
    printf '%s\n' 'assessment=resolver-discrepancy' \
      'Default dig queries repeatedly failed while Google answered; native evidence is incomplete.'
  elif [ "$native_mismatches" -eq 2 ]; then
    printf '%s\n' 'assessment=macos-resolver-path-suspected' \
      'Native DNS repeatedly failed although default dig and Google returned addresses.'
  elif [ "$control_mismatches" -gt 0 ] || [ "$target_mismatch" -eq 1 ]; then
    printf '%s\n' 'assessment=domain-specific-resolver-discrepancy' \
      'A repeated discrepancy affects one domain; a general provider outage is not established.'
  elif [ "$target_failures" -eq 2 ] || [ "$target_native_failures" -eq 2 ]; then
    printf '%s\n' 'assessment=target-dns-failure' \
      'The affected public target repeatedly failed resolution; inspect its results separately from the controls.'
  elif [ "$default_successes" -eq 4 ] && [ "$google_successes" -eq 0 ]; then
    printf '%s\n' 'assessment=public-dns-unavailable' \
      'Default DNS answered; Google did not. Public DNS traffic may be blocked or unreachable.'
  elif [ "$default_successes" -eq 4 ] && [ "$google_successes" -eq 4 ] && [ "$native_failures" -eq 0 ]; then
    printf '%s\n' 'assessment=no-dns-failure-observed' \
      'Public control A lookups succeeded in both rounds; this does not rule out intermittent faults.'
  else
    printf '%s\n' 'assessment=inconclusive-or-intermittent' \
      'Compare gateway/direct-IP reachability, error codes, and repeat observations before assigning cause.'
  fi
  cat <<'NOTES'
- No DNS settings or caches were changed. This is an on-demand sample, not continuous monitoring.
- Default dig uses resolv.conf, not macOS scoped DNS routing. Native curl bypasses proxies for this probe only; browsers may use separate secure DNS.
- NOERROR without an A address is not a successful A lookup; CNAME alone is insufficient. Missing AAAA alone is not an outage.
- Different CDN answer IPs are normal. SERVFAIL can involve DNSSEC or authoritative DNS, not just the ISP.
- Both Google addresses share one provider. If all paths fail, investigate connectivity, filtering, VPN, or sandbox limits; do not declare an ISP DNS outage.
NOTES
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin:${PATH:-}"
  dns_probe_main "$@"
fi
