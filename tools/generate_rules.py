#!/usr/bin/env python3
"""
Safari 콘텐츠 차단 규칙(JSON) 생성기.

공개 차단 목록을 내려받아 Safari Content Blocker 형식으로 변환합니다.
  - AdBlocker/ads-rules.json        : 광고·추적기 (HaGeZi Multi LIGHT + 국내 광고망)
  - ThreatBlocker/threat-rules.json : 악성·피싱·사기 도메인 (HaGeZi Threat Intelligence Feeds mini)

사용법 (프로젝트 루트에서):
    python3 tools/generate_rules.py

Safari는 확장 하나당 규칙 150,000개까지만 허용하므로 그보다 적게 자릅니다.
"""
import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXT = ROOT / "Extensions"

MAX_RULES = 140_000  # Safari 한도(150k)보다 여유 있게

SOURCES = {
    "ads": [
        "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/light-onlydomains.txt",
    ],
    "threat": [
        "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/tif.mini-onlydomains.txt",
    ],
}

# 국내에서 자주 보이는 광고·팝업 광고망 (하위 도메인 포함 차단)
EXTRA_ADS = [
    "mobon.net", "mediacategory.com", "dable.io", "realclick.co.kr",
    "adop.cc", "cauly.co.kr", "tenping.kr", "adpnut.com",
    "popads.net", "popcash.net", "propellerads.com", "adsterra.com",
    "exoclick.com", "juicyads.com", "trafficjunky.net", "hilltopads.net",
    "clickadu.com", "popmyads.com", "adcash.com", "onclickads.net",
]

# 절대 차단하면 안 되는 도메인 (로그인·결제·필수 서비스)
NEVER_BLOCK = {
    "apple.com", "icloud.com", "google.com", "gstatic.com", "googleapis.com",
    "naver.com", "kakao.com", "daum.net", "kakaocdn.net", "pstatic.net",
    "inicis.com", "kcp.co.kr", "tosspayments.com", "toss.im", "nicepay.co.kr",
    "kakaopay.com", "payco.com", "danalpay.com", "paypal.com",
}

DOMAIN_RE = re.compile(r"^(?=.{1,253}$)([a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9-]{2,63}$")


def fetch(url: str) -> list[str]:
    print(f"  ↓ {url}", file=sys.stderr)
    req = urllib.request.Request(url, headers={"User-Agent": "rules-generator"})
    with urllib.request.urlopen(req, timeout=60) as r:
        text = r.read().decode("utf-8", "replace")
    out = []
    for line in text.splitlines():
        line = line.strip().lower()
        if not line or line.startswith(("#", "!")):
            continue
        # hosts 형식("0.0.0.0 example.com")도 허용
        parts = line.split()
        d = parts[-1] if parts[0] in ("0.0.0.0", "127.0.0.1") else parts[0]
        d = d.lstrip("*.").rstrip(".")
        if DOMAIN_RE.match(d):
            out.append(d)
    return out


def is_protected(d: str) -> bool:
    return any(d == p or d.endswith("." + p) for p in NEVER_BLOCK)


def collapse(domains) -> list[str]:
    """상위 도메인이 이미 있으면 하위 도메인은 제거 (규칙이 하위 도메인까지 차단하므로)."""
    s = set(domains)
    kept = []
    for d in s:
        labels = d.split(".")
        if any(".".join(labels[i:]) in s for i in range(1, len(labels) - 1)):
            continue
        kept.append(d)
    return sorted(kept)


def rule(domain: str) -> dict:
    esc = domain.replace(".", "\\.")
    return {
        "trigger": {"url-filter": f"^https?://([a-z0-9.-]+\\.)?{esc}[:/]"},
        "action": {"type": "block"},
    }


def build(name: str, extra=()) -> list[dict]:
    domains = list(extra)
    for url in SOURCES[name]:
        domains += fetch(url)
    domains = [d for d in collapse(domains) if not is_protected(d)]
    # extra(국내 광고망)는 잘리지 않도록 앞에 둔다
    extra_set = set(extra)
    ordered = [d for d in domains if d in extra_set] + [d for d in domains if d not in extra_set]
    if len(ordered) > MAX_RULES:
        print(f"  ! {len(ordered)}개 → {MAX_RULES}개로 자름", file=sys.stderr)
        ordered = ordered[:MAX_RULES]
    return [rule(d) for d in ordered]


def write(path: Path, rules: list[dict]):
    path.write_text(json.dumps(rules, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"  ✓ {path.relative_to(ROOT)}: 규칙 {len(rules):,}개, {path.stat().st_size / 1e6:.1f} MB", file=sys.stderr)


def main():
    print("광고 목록 생성…", file=sys.stderr)
    write(EXT / "AdBlocker" / "ads-rules.json", build("ads", EXTRA_ADS))
    print("유해 사이트 목록 생성…", file=sys.stderr)
    write(EXT / "ThreatBlocker" / "threat-rules.json", build("threat"))


if __name__ == "__main__":
    main()
