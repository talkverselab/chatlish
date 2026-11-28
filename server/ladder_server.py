# /ladder/match — expression-ladder retrieval server.
#
# Implements the API contract locked in _PREBURST_to_data_room.md /
# _RESPONSE_preburst_from_data_room.md:
#
#   POST /ladder/match
#     req:  { "draft": "<user draft in target lang>", "target_lang": "en|ko|..." }
#     resp: { "meaning_id": <int|null>, "score": <0..1 cosine> }
#
# Pipeline: draft -> bge-m3 (same model/pooling as the centroid build, per
# manifest) -> cosine top-1 over meaning_vectors.f32 -> tau gate.
# tau source of truth = manifest tau_report.recommended_tau (0.866), override
# with env LADDER_TAU.
#
# Setup (once, needs internet for the ~2GB model):
#   pip install fastapi uvicorn numpy FlagEmbedding
# Run (from app/):
#   python server/ladder_server.py
#   # phone on the same Wi-Fi: flutter run --dart-define=LADDER_BACKEND=http \
#   #   --dart-define=LADDER_ENDPOINT=http://<PC-IP>:8000/ladder/match
import json
import os
from pathlib import Path

import numpy as np
from fastapi import FastAPI
from pydantic import BaseModel

OUT_DIR = Path(os.environ.get(
    "LADDER_OUT_DIR",
    Path(__file__).resolve().parents[2] / "grammar_std" / "_out",
))

manifest = json.loads((OUT_DIR / "manifest.json").read_text(encoding="utf-8"))
DIM = manifest["dim"]
IDS = np.asarray(manifest["ids"], dtype=np.int64)
TAU = float(os.environ.get("LADDER_TAU", manifest["tau_report"]["recommended_tau"]))

# L2-normalized float32 rows, row i <-> IDS[i] (manifest vectors_order=ids[]).
VECS = np.memmap(OUT_DIR / manifest["vectors_file"], dtype=np.float32, mode="r")
VECS = VECS.reshape(len(IDS), DIM)

print(f"[ladder] {len(IDS)} centroids, dim={DIM}, tau={TAU}, model={manifest['model']}")
print("[ladder] loading bge-m3 (first run downloads ~2GB)...")
from FlagEmbedding import BGEM3FlagModel  # noqa: E402 — heavy import after fast-fail checks

model = BGEM3FlagModel("BAAI/bge-m3", use_fp16=True)
print("[ladder] ready")

app = FastAPI(title="talkverse /ladder/match")


class MatchReq(BaseModel):
    draft: str
    target_lang: str = "en"


@app.post("/ladder/match")
def match(req: MatchReq):
    draft = req.draft.strip()
    if not draft:
        return {"meaning_id": None, "score": 0.0}
    # dense vector is already L2-normalized by FlagEmbedding -> dot = cosine
    q = model.encode([draft])["dense_vecs"][0].astype(np.float32)
    scores = VECS @ q
    top = int(np.argmax(scores))
    score = float(scores[top])
    return {
        "meaning_id": int(IDS[top]) if score >= TAU else None,
        "score": round(score, 4),
    }


@app.get("/health")
def health():
    return {"count": len(IDS), "tau": TAU, "model": manifest["model"]}


if __name__ == "__main__":
    import uvicorn

    # 기본은 로컬 전용 — 폰에서 직접 부를 때만 LADDER_HOST=0.0.0.0 (인증 없는 서버, 2026-10-19).
    uvicorn.run(app, host=os.environ.get("LADDER_HOST", "127.0.0.1"),
                port=int(os.environ.get("PORT", "8000")))
