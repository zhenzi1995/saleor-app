#!/usr/bin/env python3
"""Logto → Saleor SSO 测试脚本。

推荐: python3 logto_saleor_test.py auto
（需先在 Logto 应用里添加 Redirect URI: http://127.0.0.1:8765/callback）
"""

from __future__ import annotations

import base64
import hashlib
import json
import secrets
import subprocess
import sys
import threading
import urllib.parse
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

CLIENT_ID = "94j0d77yu6z5t55nbvb8a"
REDIRECT_URI_LOCAL = "http://127.0.0.1:8765/callback"
REDIRECT_URI_REMOTE = "https://lynkvape.com/callback"
AUTH_BASE = "https://9xi4um.logto.app/oidc/auth"
TOKEN_URL = "https://9xi4um.logto.app/oidc/token"
SALEOR_URL = "https://lynkvape.com/graphql/"
STATE_FILE = Path.home() / ".logto_saleor_pkce.json"


def _pkce_pair() -> tuple[str, str]:
    verifier = base64.urlsafe_b64encode(secrets.token_bytes(32)).rstrip(b"=").decode()
    challenge = (
        base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest())
        .rstrip(b"=")
        .decode()
    )
    return verifier, challenge


def _curl(args: list[str]) -> str:
    result = subprocess.run(
        ["curl", "-sS", *args],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr or result.stdout)
        raise SystemExit(1)
    return result.stdout


def _exchange_code(code: str, verifier: str, redirect_uri: str) -> dict:
    body = urllib.parse.urlencode(
        {
            "grant_type": "authorization_code",
            "client_id": CLIENT_ID,
            "redirect_uri": redirect_uri,
            "code": code,
            "code_verifier": verifier,
        }
    )
    raw = _curl(
        [
            "-X",
            "POST",
            TOKEN_URL,
            "-H",
            "Content-Type: application/x-www-form-urlencoded",
            "--data-binary",
            body,
        ]
    )
    return json.loads(raw)


def _test_saleor(access_token: str) -> None:
    gql = json.dumps({"query": "{ me { id email } }"})
    print("\n测 Saleor me:")
    print(
        _curl(
            [
                "-X",
                "POST",
                SALEOR_URL,
                "-H",
                "Content-Type: application/json",
                "-H",
                f"Authorization: Bearer {access_token}",
                "--data-binary",
                gql,
            ]
        )
    )


def cmd_auto() -> int:
    verifier, challenge = _pkce_pair()
    holder: dict[str, str | None] = {"code": None, "error": None}

    class CallbackHandler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlparse(self.path)
            if parsed.path != "/callback":
                self.send_error(404)
                return

            query = urllib.parse.parse_qs(parsed.query)
            if query.get("error"):
                holder["error"] = query["error"][0]
            else:
                codes = query.get("code")
                holder["code"] = codes[0] if codes else None

            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(
                b"<html><body><h2>Login OK. You can close this tab.</h2></body></html>"
            )

        def log_message(self, format: str, *args) -> None:  # noqa: A003
            return

    params = {
        "client_id": CLIENT_ID,
        "redirect_uri": REDIRECT_URI_LOCAL,
        "response_type": "code",
        "scope": "openid profile email",
        "state": "auto",
        "code_challenge": challenge,
        "code_challenge_method": "S256",
    }
    auth_url = f"{AUTH_BASE}?{urllib.parse.urlencode(params)}"

    server = HTTPServer(("127.0.0.1", 8765), CallbackHandler)
    thread = threading.Thread(target=server.handle_request, daemon=True)
    thread.start()

    print("本地回调: ", REDIRECT_URI_LOCAL)
    print("若 Logto 未配置此 Redirect URI，会登录失败。")
    print("打开浏览器登录...\n", auth_url)
    webbrowser.open(auth_url)

    thread.join(timeout=180)
    server.server_close()

    if holder["error"]:
        raise SystemExit(f"登录失败: {holder['error']}")
    if not holder["code"]:
        raise SystemExit("180 秒内没收到回调，请重试")

    print("收到 code，正在换 token...")
    token_payload = _exchange_code(holder["code"], verifier, REDIRECT_URI_LOCAL)
    print(json.dumps(token_payload, indent=2, ensure_ascii=False))

    access_token = token_payload.get("access_token")
    if access_token:
        _test_saleor(access_token)
    return 0


def cmd_start() -> int:
    verifier, challenge = _pkce_pair()
    params = {
        "client_id": CLIENT_ID,
        "redirect_uri": REDIRECT_URI_REMOTE,
        "response_type": "code",
        "scope": "openid profile email",
        "state": "auto",
        "code_challenge": challenge,
        "code_challenge_method": "S256",
    }
    auth_url = f"{AUTH_BASE}?{urllib.parse.urlencode(params)}"
    STATE_FILE.write_text(
        json.dumps(
            {
                "code_verifier": verifier,
                "code_challenge": challenge,
                "redirect_uri": REDIRECT_URI_REMOTE,
            }
        ),
        encoding="utf-8",
    )

    print("已保存 PKCE 到:", STATE_FILE)
    print("challenge:", challenge)
    print("\n必须用下面这个链接登录（不要打开旧标签页）：")
    print(auth_url)
    webbrowser.open(auth_url)
    print(
        f"\n登录后立刻执行:\n"
        f"python3 {Path(__file__).resolve()} finish '<完整回调URL>'"
    )
    return 0


def _parse_code(callback_url: str) -> str:
    if callback_url.startswith("code="):
        return callback_url.split("=", 1)[1]
    parsed = urllib.parse.urlparse(callback_url)
    query = urllib.parse.parse_qs(parsed.query)
    codes = query.get("code")
    if not codes or not codes[0]:
        raise SystemExit("回调 URL 里没有 code 参数")
    return codes[0]


def cmd_finish(callback_url: str) -> int:
    if not STATE_FILE.exists():
        raise SystemExit(
            f"找不到 {STATE_FILE}，请先运行: python3 {Path(__file__).resolve()} start"
        )

    state = json.loads(STATE_FILE.read_text(encoding="utf-8"))
    verifier = state.get("code_verifier")
    redirect_uri = state.get("redirect_uri", REDIRECT_URI_REMOTE)
    if not verifier:
        raise SystemExit("state 文件里没有 code_verifier，请重新 start")

    code = _parse_code(callback_url)
    print("redirect_uri:", redirect_uri)
    print("code_verifier 前缀:", verifier[:8] + "...")

    token_payload = _exchange_code(code, verifier, redirect_uri)
    print(json.dumps(token_payload, indent=2, ensure_ascii=False))

    access_token = token_payload.get("access_token")
    if access_token:
        _test_saleor(access_token)

    STATE_FILE.unlink(missing_ok=True)
    return 0


def main(argv: list[str]) -> int:
    if len(argv) < 2 or argv[1] in {"-h", "--help"}:
        print(
            "用法:\n"
            f"  python3 {Path(__file__).name} auto     # 推荐，本地回调一键完成\n"
            f"  python3 {Path(__file__).name} start    # 手动两步\n"
            f"  python3 {Path(__file__).name} finish '<回调URL>'"
        )
        return 0

    if argv[1] == "auto":
        return cmd_auto()
    if argv[1] == "start":
        return cmd_start()
    if argv[1] == "finish":
        if len(argv) < 3:
            raise SystemExit("请提供完整回调 URL")
        return cmd_finish(argv[2])

    raise SystemExit(f"未知命令: {argv[1]}")


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
