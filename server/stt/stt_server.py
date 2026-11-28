#!/usr/bin/env python3
"""Chatlish 음성 메시지 받아쓰기 서버 — GB10(ASUS GX10)의 Docker 컨테이너 `chatlish-stt` 안에서 돈다.

모델 = openai/whisper-large-v3(다국어 99개, fp16, GPU 메모리 약 3GB). 2026-11-26 사용자 지시
"음성메시지를 인식하는 로컬 모델을 찾아서 GB10에". Qwen 계열 ASR 은 쓰지 않는다.

  POST /transcribe  {"audio": "<base64>", "target": "en", "native": "ko"}
       → {"text": "...", "lang": "en", "sec": 4.2, "ms": 610}
  GET  /health      → {"ok": true, "model": "..."}

- 음성은 메모리에서만 다루고 저장하지 않는다(로그에는 길이·언어·걸린 시간만).
- 언어는 학습 언어·모국어 둘 중에서만 고른다(억양이 있는 학습자 말을 엉뚱한 언어로 듣는 일을 막는다).
  둘 다 Whisper 가 모르는 언어면 자동 감지.
- 한 창(30초)만 읽는다. 앱이 30초에서 녹음을 끊는다.
- Tailscale 주소에만 바인딩한다(GB10 은 공인 IP 가 있다 — 0.0.0.0 금지). 인증은 M6 게이트웨이가 맡는다.
"""
import base64, io, json, os, socket, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import av
import numpy as np
import torch
from transformers import WhisperForConditionalGeneration, WhisperProcessor

MODEL = os.environ.get("STT_MODEL", "openai/whisper-large-v3")
HOST = os.environ.get("STT_HOST", "100.84.94.23")
PORT = int(os.environ.get("STT_PORT", "8793"))
MAX_SEC = 30
MAX_BYTES = 3_000_000
SR = 16000

proc = WhisperProcessor.from_pretrained(MODEL)
model = WhisperForConditionalGeneration.from_pretrained(MODEL, torch_dtype=torch.float16).to("cuda").eval()
tok = proc.tokenizer
SOT = tok.convert_tokens_to_ids("<|startoftranscript|>")
LANG_ID = {}
for code in getattr(tok, "all_language_codes", None) or __import__("transformers.models.whisper.tokenization_whisper", fromlist=["LANGUAGES"]).LANGUAGES.keys():
    i = tok.convert_tokens_to_ids(f"<|{code}|>")
    if i is not None and i != tok.unk_token_id:
        LANG_ID[code] = i
ALIAS = {"zh-TW": "zh", "zh-CN": "zh", "yue": "yue", "nb": "no", "fil": "tl", "he": "he", "iw": "he", "jv": "jw"}
GPU = threading.Lock()


def log(*a):
    print(time.strftime("%Y-%m-%d %H:%M:%S"), *a, flush=True)


def decode(raw):
    """아무 컨테이너(m4a·wav·ogg·webm) → 16kHz 모노 float32."""
    out = []
    with av.open(io.BytesIO(raw)) as c:
        st = next(s for s in c.streams if s.type == "audio")
        rs = av.AudioResampler(format="s16", layout="mono", rate=SR)
        n = 0
        for fr in c.decode(st):
            for r in rs.resample(fr):
                a = r.to_ndarray().reshape(-1)
                out.append(a); n += len(a)
            if n >= MAX_SEC * SR:
                break
    if not out:
        return np.zeros(0, np.float32)
    return (np.concatenate(out)[: MAX_SEC * SR].astype(np.float32)) / 32768.0


def norm(code):
    code = (code or "").strip()
    code = ALIAS.get(code, code.split("-")[0].lower())
    return code if code in LANG_ID else None


@torch.inference_mode()
def transcribe(raw, target, native):
    t0 = time.time()
    wav = decode(raw)
    sec = len(wav) / SR
    if sec < 0.35 or float(np.sqrt((wav ** 2).mean())) < 0.004:   # 너무 짧거나 무음 — Whisper 는 무음에서 문장을 지어낸다
        return {"text": "", "lang": "", "sec": round(sec, 1), "ms": int((time.time() - t0) * 1000), "empty": True}
    feats = proc.feature_extractor(wav, sampling_rate=SR, return_tensors="pt").input_features.to("cuda", torch.float16)
    cands = [c for c in dict.fromkeys([norm(target), norm(native)]) if c]
    with GPU:
        logits = model(feats, decoder_input_ids=torch.tensor([[SOT]], device="cuda")).logits[0, -1].float()
        if len(cands) == 1:
            lang = cands[0]
        else:
            pool = cands or list(LANG_ID)
            lang = max(pool, key=lambda c: logits[LANG_ID[c]].item())
        conf = low = None
        try:
            # 발음 점수용(2026-11-28): 글자 조각마다 모델이 얼마나 확신했는지(인식 신뢰도)를 같이 낸다.
            out = model.generate(feats, language=lang, task="transcribe", max_new_tokens=220, num_beams=1,
                                 do_sample=False, no_repeat_ngram_size=4, output_scores=True, return_dict_in_generate=True)
            ids = out["sequences"] if isinstance(out, dict) else out.sequences
            scores = out["scores"] if isinstance(out, dict) else out.scores
            gen = ids[0][-len(scores):]
            lp = torch.stack([torch.log_softmax(sc[0].float(), -1)[t] for sc, t in zip(scores, gen)])
            keep = gen < tok.eos_token_id          # 글자 조각만(특수 토큰 제외)
            pr = lp[keep].exp()
            pr = pr[torch.isfinite(pr)]
            if len(pr):
                conf = round(float(pr.mean()), 3)
                low = round(float((pr < 0.5).float().mean()), 3)
        except Exception as e:
            log("conf err", type(e).__name__, str(e)[:120])
            ids = model.generate(feats, language=lang, task="transcribe", max_new_tokens=220, num_beams=1,
                                 do_sample=False, no_repeat_ngram_size=4)
    text = tok.decode(ids[0], skip_special_tokens=True).strip()
    return {"text": text, "lang": lang, "sec": round(sec, 1), "conf": conf, "low": low, "ms": int((time.time() - t0) * 1000)}


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def send(self, code, obj):
        b = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def do_GET(self):
        self.send(200, {"ok": True, "model": MODEL, "langs": len(LANG_ID)}) if self.path == "/health" else self.send(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/transcribe":
            return self.send(404, {"error": "not found"})
        try:
            n = int(self.headers.get("Content-Length", "0"))
            if n <= 0 or n > MAX_BYTES * 2:
                return self.send(413, {"error": "too large"})
            body = json.loads(self.rfile.read(n))
            raw = base64.b64decode(body.get("audio", ""))
            if not raw or len(raw) > MAX_BYTES:
                return self.send(413, {"error": "too large"})
            r = transcribe(raw, body.get("target"), body.get("native"))
            log(f"ok {r['sec']}s lang={r['lang'] or '-'} chars={len(r['text'])} conf={r.get('conf')} {r['ms']}ms bytes={len(raw)}")
            self.send(200, r)
        except Exception as e:
            log("err", type(e).__name__, str(e)[:200])
            self.send(500, {"error": type(e).__name__})


if __name__ == "__main__":
    # 예열(첫 호출의 커널 준비 시간을 미리 치른다)
    f = proc.feature_extractor(np.zeros(SR, np.float32), sampling_rate=SR, return_tensors="pt").input_features.to("cuda", torch.float16)
    with torch.inference_mode():
        model.generate(f, language="en", task="transcribe", max_new_tokens=4)
    while True:   # 부팅 직후에는 Tailscale 주소가 아직 없을 수 있다
        try:
            srv = ThreadingHTTPServer((HOST, PORT), H); break
        except OSError as e:
            log("bind wait", e); time.sleep(5)
    log(f"listening {HOST}:{PORT} model={MODEL} langs={len(LANG_ID)}")
    srv.serve_forever()
