#!/usr/bin/env python3
"""Chatlish 사진인증 서버 — GB10 의 Docker 컨테이너 `chatlish-face` 안에서 돈다(CPU 만 쓴다).

2026-11-26 사용자 지시 "사진인증도 넣고" · 판정은 "자동". 프로필 사진이 본인인지 셀카 두 장으로 확인한다.

  POST /verify {"profile": b64, "front": b64, "pose": b64, "challenge": "turn"|"tilt"}
       → {"result": "pass"|"review"|"fail", "reason": "...", "score": 0.61, "ms": 80, ...}
  POST /detect {"image": b64} → {"faces": 1, "ratio": 0.12, "safety": "ok"|"unsure"|"block", "nsfw": [0.01, 0.02]}
  GET  /health

- profile = 프로필 대표 사진, front = 정면 셀카, pose = 지시한 자세의 셀카(turn = 고개를 옆으로 돌리기, tilt = 고개를 어깨 쪽으로 기울이기).
  자세 셀카는 "그 자리에서 찍었다"는 확인이다(갤러리 사진 한 장으로는 두 자세가 안 나온다).
- 모델(둘 다 상업 이용 가능): 얼굴 찾기 YuNet(MIT) · 얼굴 대조 SFace(Apache-2.0), OpenCV Zoo. InsightFace 기본 모델은 비상업 조건이라 쓰지 않는다.
- 노출 검사(2026-12-18 사용자 "사진 노출 검사를 빌드하자"): 분류 모델 두 개(둘 다 Apache-2.0, ViT) —
  nsfw_adamcodd_384.onnx(AdamCodd/vit-base-nsfw-detector 의 onnx/model.onnx) · nsfw_falconsai_224.onnx(Falconsai/nsfw_image_detection 을 ONNX 로 내보낸 것).
  둘 다 높으면 block, 둘 다 낮으면 ok, 그 사이·엇갈림·검사 실패는 unsure(운영자가 본다 — 사용자 "판단안되면 운영자에게").
  모델 파일(각 약 340MB)은 저장소에 없다 — GB10 `~/chatlish-face/` 에만. 파일이 없으면 safety 를 주지 않는다(예전 동작).
- 사진은 메모리에서만 다루고 저장하지 않는다. 로그에는 결과·점수·걸린 시간만.
- Tailscale 주소에만 바인딩한다(GB10 은 공인 IP 가 있다 — 0.0.0.0 금지). 인증은 M6 게이트웨이가 맡는다.
"""
import base64, json, math, os, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import cv2
import numpy as np

HOST = os.environ.get("FACE_HOST", "100.84.94.23")
PORT = int(os.environ.get("FACE_PORT", "8795"))
DIR = os.environ.get("FACE_MODELS", os.path.dirname(os.path.abspath(__file__)))
MAX_BYTES = 6_000_000
MAX_SIDE = 1024

# 판정 기준(코사인 유사도). OpenCV 가 SFace 에 권하는 같은 사람 기준은 0.363.
SAME_PASS = float(os.environ.get("FACE_PASS", "0.42"))     # 프로필 ↔ 정면 셀카: 이 이상이면 통과
SAME_REVIEW = float(os.environ.get("FACE_REVIEW", "0.33")) # 이 사이는 운영자 검토
POSE_SAME = float(os.environ.get("FACE_POSE_SAME", "0.25"))  # 정면 셀카 ↔ 자세 셀카(고개를 돌리면 점수가 낮아진다)
# 실측(2026-11-26, 공개 초상 사진): 정면 0.02~0.07 · 살짝 돌린 얼굴 0.14 · 확실히 돌린 얼굴 0.45.
FRONT_YAW, FRONT_ROLL = 0.15, 14.0   # 정면으로 보는 한계
TURN_YAW, TILT_ROLL = 0.24, 15.0     # 자세로 인정하는 최소
# ⚠ tilt(기울이기)는 평평한 사진을 돌려 들어도 통과한다(시험에서 확인) — 앱·Worker 는 turn 만 쓴다. turn 은 평평한 사진으로는 안 된다.

lock = threading.Lock()
det = cv2.FaceDetectorYN.create(os.path.join(DIR, "face_detection_yunet_2023mar.onnx"), "", (320, 320), 0.7, 0.3, 50)
rec = cv2.FaceRecognizerSF.create(os.path.join(DIR, "face_recognition_sface_2021dec.onnx"), "")


# 노출 검사 기준(두 모델의 nsfw 확률). 값은 어림 — 운영하면서 맞춘다.
NSFW_BLOCK = float(os.environ.get("NSFW_BLOCK", "0.85"))   # 둘 다 이 이상이면 거절
NSFW_OK = float(os.environ.get("NSFW_OK", "0.15"))         # 둘 다 이 아래면 통과
NSFW = []   # (이름, 세션, 한 변 크기)
try:
    import onnxruntime as ort
    for name, side in (("nsfw_adamcodd_384.onnx", 384), ("nsfw_falconsai_224.onnx", 224)):
        f = os.path.join(DIR, name)
        if os.path.exists(f):
            o = ort.SessionOptions(); o.intra_op_num_threads = 4
            NSFW.append((name, ort.InferenceSession(f, o, providers=["CPUExecutionProvider"]), side))
except Exception as e:   # 모델이 없거나 못 올리면 검사 없이 돈다
    print("nsfw models not loaded:", type(e).__name__, flush=True)


def body_crops(img, fs):
    """큰 얼굴 둘까지, 얼굴 아래 몸 쪽을 잘라 낸다(사람이 사진에서 작으면 전체 사진만으로는 놓친다 — 12-18 시험)."""
    H, W = img.shape[:2]
    out = []
    for f in fs[:2]:
        x, y, w, h = [float(v) for v in f[:4]]
        x0, x1 = int(max(0, x - 1.8 * w)), int(min(W, x + 2.8 * w))
        y0, y1 = int(max(0, y - 0.3 * h)), int(min(H, y + 8.0 * h))
        if x1 - x0 >= 48 and y1 - y0 >= 48 and (x1 - x0) * (y1 - y0) < 0.85 * W * H:
            out.append(img[y0:y1, x0:x1])
    return out


def safety(img, fs=()):
    """→ ("ok"|"unsure"|"block", [확률…]). 모델이 하나도 없으면 (None, []). 확률 = 전체 사진과 몸 조각 중 가장 높은 값."""
    if not NSFW:
        return None, []
    ps = []
    try:
        parts = [cv2.cvtColor(p, cv2.COLOR_BGR2RGB) for p in [img] + body_crops(img, fs)]
        for _, sess, side in NSFW:
            x = np.stack([((cv2.resize(p, (side, side), interpolation=cv2.INTER_LINEAR).astype(np.float32) / 255.0 - 0.5) / 0.5).transpose(2, 0, 1) for p in parts])
            best = 0.0
            for z in [sess.run(None, {sess.get_inputs()[0].name: x[i:i + 1]})[0][0].astype(np.float64) for i in range(len(parts))]:
                e = np.exp(z - z.max())
                best = max(best, float(e[1] / e.sum()))   # 두 모델 모두 1 = nsfw
            ps.append(round(best, 3))
    except Exception as e:
        print("nsfw error", type(e).__name__, flush=True)
        return "unsure", ps
    if len(ps) < 2:   # 모델이 하나뿐이면 혼자서는 거절하지 않는다
        return ("ok" if ps[0] < NSFW_OK else "unsure"), ps
    if min(ps) >= NSFW_BLOCK:
        return "block", ps
    if max(ps) < NSFW_OK:
        return "ok", ps
    return "unsure", ps


def decode(b64):
    raw = base64.b64decode(b64 or "", validate=False)
    if not raw or len(raw) > MAX_BYTES:
        return None
    img = cv2.imdecode(np.frombuffer(raw, np.uint8), cv2.IMREAD_COLOR)  # EXIF 방향을 따라 돌려 준다
    if img is None:
        return None
    h, w = img.shape[:2]
    s = MAX_SIDE / max(h, w)
    if s < 1:
        img = cv2.resize(img, (int(w * s), int(h * s)), interpolation=cv2.INTER_AREA)
    return img


def faces(img):
    """큰 얼굴부터. 각 행 = x, y, w, h, 오른눈, 왼눈, 코, 입 오른쪽, 입 왼쪽(x, y 씩), 점수."""
    h, w = img.shape[:2]
    det.setInputSize((w, h))
    _, out = det.detect(img)
    if out is None:
        return []
    return sorted(out, key=lambda f: -f[2] * f[3])


def geometry(f):
    """roll = 두 눈을 잇는 선의 기울기(도). yaw = 코가 두 눈의 가운데에서 옆으로 벗어난 정도(눈 사이 거리 대비, 기울기 보정)."""
    rx, ry, lx, ly, nx, ny = (float(v) for v in f[4:10])
    dx, dy = lx - rx, ly - ry
    dist = math.hypot(dx, dy) or 1.0
    roll = math.degrees(math.atan2(dy, dx))
    mx, my = (rx + lx) / 2, (ry + ly) / 2
    ux, uy = dx / dist, dy / dist            # 눈 선 방향
    yaw = ((nx - mx) * ux + (ny - my) * uy) / dist
    return roll, yaw


def embed(img, f):
    return rec.feature(rec.alignCrop(img, f))


def verify(body):
    t0 = time.time()
    ch = body.get("challenge")
    if ch not in ("turn", "tilt"):
        return {"result": "fail", "reason": "bad_challenge"}
    imgs = {k: decode(body.get(k)) for k in ("profile", "front", "pose")}
    for k, v in imgs.items():
        if v is None:
            return {"result": "fail", "reason": "bad_image_" + k}
    with lock:
        fs = {k: faces(v) for k, v in imgs.items()}
        for k in ("profile", "front", "pose"):
            if not fs[k]:
                return {"result": "fail", "reason": "no_face_" + k}
        # 셀카에 얼굴이 둘이면(둘째가 첫째의 절반 넘는 크기) 받지 않는다.
        for k in ("front", "pose"):
            if len(fs[k]) > 1 and fs[k][1][2] * fs[k][1][3] > 0.5 * fs[k][0][2] * fs[k][0][3]:
                return {"result": "fail", "reason": "two_faces_" + k}
        fp, ff, fo = fs["profile"][0], fs["front"][0], fs["pose"][0]
        h, w = imgs["front"].shape[:2]
        if ff[2] * ff[3] < 0.03 * w * h:
            return {"result": "fail", "reason": "face_too_small"}
        e_p, e_f, e_o = embed(imgs["profile"], fp), embed(imgs["front"], ff), embed(imgs["pose"], fo)
        score = float(rec.match(e_p, e_f, cv2.FaceRecognizerSF_FR_COSINE))
        pose_same = float(rec.match(e_f, e_o, cv2.FaceRecognizerSF_FR_COSINE))
    f_roll, f_yaw = geometry(ff)
    o_roll, o_yaw = geometry(fo)
    out = {"score": round(score, 3), "poseSame": round(pose_same, 3),
           "front": [round(f_roll, 1), round(f_yaw, 2)], "pose": [round(o_roll, 1), round(o_yaw, 2)],
           "ms": int((time.time() - t0) * 1000)}
    if abs(f_yaw) > FRONT_YAW or abs(f_roll) > FRONT_ROLL:
        return {**out, "result": "fail", "reason": "front_not_straight"}
    pose_ok = abs(o_yaw) >= TURN_YAW if ch == "turn" else abs(o_roll) >= TILT_ROLL
    if not pose_ok:
        return {**out, "result": "fail", "reason": "pose_not_done"}
    if pose_same < POSE_SAME:
        return {**out, "result": "fail", "reason": "pose_other_person"}
    if score >= SAME_PASS:
        return {**out, "result": "pass", "reason": "ok"}
    if score >= SAME_REVIEW:
        return {**out, "result": "review", "reason": "unsure"}
    return {**out, "result": "fail", "reason": "not_same_person"}


class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _send(self, code, obj):
        data = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self._send(200, {"ok": True, "models": ["yunet_2023mar", "sface_2021dec"] + [n for n, _, _ in NSFW]}) if self.path == "/health" else self._send(404, {})

    def do_POST(self):
        if self.path == "/detect":
            # 프로필 사진 올리기 전 검사(2026-11-27): 얼굴이 보이는 사진만 받는다. 사진은 저장하지 않는다.
            n = int(self.headers.get("Content-Length") or 0)
            if n <= 0 or n > 2 * MAX_BYTES:
                return self._send(413, {"error": "too large"})
            try:
                img = decode(json.loads(self.rfile.read(n)).get("image"))
                if img is None:
                    return self._send(200, {"faces": 0, "ratio": 0, "bad": True})
                fs = faces(img)
                h, w = img.shape[:2]
                ratio = float(fs[0][2] * fs[0][3]) / float(h * w) if len(fs) else 0.0
                with lock:
                    sf, ps = safety(img, fs)
                print(time.strftime("%m-%d %H:%M:%S"), "detect", len(fs), round(ratio, 3), sf, ps, flush=True)
                out = {"faces": len(fs), "ratio": round(ratio, 4)}
                if sf:
                    out.update(safety=sf, nsfw=ps)
                return self._send(200, out)
            except Exception as e:
                print("error", type(e).__name__, flush=True)
                return self._send(500, {"error": "detect failed"})
        if self.path != "/verify":
            return self._send(404, {})
        n = int(self.headers.get("Content-Length") or 0)
        if n <= 0 or n > 3 * MAX_BYTES:
            return self._send(413, {"error": "too large"})
        try:
            r = verify(json.loads(self.rfile.read(n)))
        except Exception as e:
            print("error", type(e).__name__, flush=True)
            return self._send(500, {"error": "verify failed"})
        print(time.strftime("%m-%d %H:%M:%S"), r.get("result"), r.get("reason"), r.get("score"), r.get("poseSame"), r.get("ms"), flush=True)
        self._send(200, r)


if __name__ == "__main__":
    print("face server on", HOST, PORT, flush=True)
    ThreadingHTTPServer((HOST, PORT), H).serve_forever()
