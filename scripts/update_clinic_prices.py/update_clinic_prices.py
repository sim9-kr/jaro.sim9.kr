"""jaro.sim9.kr 일일 가격 확인 스크립트.

Supabase(jaro_* 테이블)에 검증된 가격 행이 있을 때만 그 행을 요약한다.
공식 페이지 URL이 없는 클리닉은 절대 새로 만들지 않고, 가격도 추측하지 않는다.
GEMINI_API_KEY가 있고 source_url이 있는 클리닉만 Gemini 요약 대상이 된다.
키 값은 코드·파일·로그에 절대 넣지 않는다.
"""
import json
import os
from datetime import date, datetime, timezone
from pathlib import Path

import requests

BASE = Path(__file__).resolve().parent.parent
DATA = BASE / "data"
SUPABASE_URL = os.environ.get("SUPABASE_URL", "").rstrip("/")
SUPABASE_KEY = os.environ.get("SUPABASE_KEY", "")
GEMINI_API_KEY = os.environ.get("GEMINI_API_KEY", "")
SNAPSHOT_DATE = "2026-12-01"  # 제공된 HTML 스냅샷 기준일. 검증된 새 행이 없을 때 기준이다.


def supabase_get(table, params):
    url = f"{SUPABASE_URL}/rest/v1/{table}"
    headers = {"apikey": SUPABASE_KEY, "Authorization": f"Bearer {SUPABASE_KEY}"}
    r = requests.get(url, headers=headers, params=params, timeout=30)
    r.raise_for_status()
    return r.json()


def main():
    today = date.today().isoformat()
    result = {
        "site": "jaro.sim9.kr",
        "checked_at": datetime.now(timezone.utc).isoformat(),
        "snapshot_date": SNAPSHOT_DATE,
        "supabase": "not_configured",
        "verified_price_rows": 0,
        "latest_verified_at": None,
        "clinics_with_source_url": 0,
        "clinics_without_source_url": 0,
        "gemini": "skipped_no_key" if not GEMINI_API_KEY else "ready_if_source_url_exists",
        "note": "가격은 Supabase 검증 행만 사용한다. 새 검증 행이 없으면 2026-12-01 스냅샷이 최신이다.",
    }
    if SUPABASE_URL and SUPABASE_KEY:
        try:
            prices = supabase_get(
                "jaro_clinic_prices",
                {"select": "clinic_id,verified_at", "order": "verified_at.desc", "limit": "1"},
            )
            sources = supabase_get(
                "jaro_clinic_sources", {"select": "clinic_id,source_url"}
            )
            result["supabase"] = "ok"
            result["verified_price_rows"] = len(prices)
            if prices:
                result["latest_verified_at"] = prices[0].get("verified_at")
            result["clinics_with_source_url"] = sum(
                1 for s in sources if s.get("source_url")
            )
            result["clinics_without_source_url"] = sum(
                1 for s in sources if not s.get("source_url")
            )
        except Exception as e:  # 테이블이 아직 없으면 실패가 아니라 '미설정' 상태로 기록
            result["supabase"] = f"unavailable: {type(e).__name__}"
    DATA.mkdir(exist_ok=True)
    (DATA / "last_checked.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
