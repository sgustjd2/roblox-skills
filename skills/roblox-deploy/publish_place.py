"""기존 Roblox Place에 빌드 파일을 올린다(Open Cloud Assets API, 표준 라이브러리만).

기본은 "저장만"(플레이어에게 반영 안 됨). --publish를 붙여야 라이브에 게시한다.
키는 환경변수 ROBLOX_API_KEY로만 받는다. 게시는 universe:publish, 저장만은 universe-places:write.
사용: py publish_place.py --place-id 123 --file build/ScenarioEscapeRoom.rbxlx [--publish]
"""
import argparse, json, os, re, sys, time, urllib.error, urllib.request, uuid
from pathlib import Path

BASE = "https://apis.roblox.com/assets/v1"
TYPES = {".rbxlx": "application/xml", ".rbxl": "application/octet-stream"}
MAX_BYTES = 104_857_600


def check_file(path: Path) -> bytes:
    if path.suffix not in TYPES:
        raise SystemExit(f"rbxl 또는 rbxlx만 올릴 수 있습니다: {path.name}")
    data = path.read_bytes()
    if len(data) > MAX_BYTES:
        raise SystemExit(f"100 MB 제한을 넘었습니다: {len(data):,} bytes")
    # 테스트 Place에는 정답 키와 테스트 코드가 있다. rbxl은 압축돼 내용 검사가 안 되므로 이름으로만 막는다.
    if "test" in path.stem.lower() or re.search(rb'<string name="Name">(Tests|RunTests)</string>', data):
        raise SystemExit("테스트 Place로 보입니다. 운영 Place를 빌드해 올리세요.")
    return data


def call(request: urllib.request.Request) -> dict:
    try:
        with urllib.request.urlopen(request, timeout=120) as response:
            return json.load(response)
    except urllib.error.HTTPError as e:
        raise SystemExit(f"HTTP {e.code}: {e.read().decode('utf-8', 'replace')[:500]}")


def upload(place_id: int, path: Path, publish: bool, key: str, wait=2.0, tries=90) -> dict:
    data = check_file(path)
    boundary = uuid.uuid4().hex
    meta = json.dumps({"assetId": place_id, "assetType": "Place", "published": publish})
    body = (
        f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{meta}\r\n'
        f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="place{path.suffix}"\r\n'
        f"Content-Type: {TYPES[path.suffix]}\r\n\r\n"
    ).encode() + data + f"\r\n--{boundary}--\r\n".encode()
    operation = call(urllib.request.Request(
        f"{BASE}/assets/{place_id}", data=body, method="PATCH",
        headers={"x-api-key": key, "Content-Type": f"multipart/form-data; boundary={boundary}"},
    ))
    for _ in range(tries):  # 업로드는 비동기다. done이 될 때까지는 성공이 아니다.
        if operation.get("done"):
            if "error" in operation:
                raise SystemExit(f"처리 실패: {operation['error']}")
            result = operation["response"]
            if publish and not result.get("isPublished"):
                raise SystemExit(f"저장은 됐지만 게시되지 않았습니다: {result}")
            return result
        time.sleep(wait)
        operation = call(urllib.request.Request(f"{BASE}/{operation['path']}", headers={"x-api-key": key}))
    raise SystemExit(f"시간 초과. 결과를 모릅니다. Version History를 확인하세요: {operation['path']}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--place-id", type=int, required=True)
    parser.add_argument("--file", type=Path, required=True)
    parser.add_argument("--publish", action="store_true", help="라이브에 게시(없으면 저장만)")
    args = parser.parse_args()
    key = os.environ.get("ROBLOX_API_KEY")
    if not key:
        raise SystemExit("환경변수 ROBLOX_API_KEY가 없습니다.")
    result = upload(args.place_id, args.file, args.publish, key)
    print(f"{'게시' if args.publish else '저장'} 완료: 버전 {result.get('revisionId')}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
    main()
