# 챗리쉬 AI 친구 초상화(FLUX.2 klein base 4B, 20단계, 한 장씩, 3090). 쓰기: python faces_job.py <jobs.csv> <out 폴더> [salt]
# 있는 파일은 건너뛴다. 멈추기: 같은 폴더에 STOP 파일. 시드 = crc32(id + salt).
import csv, os, sys, time, zlib, torch
from diffusers import Flux2KleinPipeline
HERE = os.path.dirname(os.path.abspath(__file__)); JOBS, OUTN = sys.argv[1], sys.argv[2]; SALT = sys.argv[3] if len(sys.argv) > 3 else ''
OUT = os.path.join(HERE, OUTN); os.makedirs(OUT, exist_ok=True)
rows = [r for r in csv.DictReader(open(os.path.join(HERE, JOBS), encoding='utf-8')) if not os.path.exists(os.path.join(OUT, r['id'] + '.jpg'))]
log = open(os.path.join(HERE, OUTN + '.log'), 'a', encoding='utf-8')
def say(*a):
    log.write(' '.join(str(x) for x in a) + '\n'); log.flush()
say('START todo', len(rows), time.strftime('%m-%d %H:%M'))
pipe = Flux2KleinPipeline.from_pretrained(r'E:\models\flux2-klein-base-4b', torch_dtype=torch.bfloat16).to('cuda')
n = 0
for r in rows:
    if os.path.exists(os.path.join(HERE, 'STOP')): say('STOPPED'); break
    t = time.time()
    try:
        im = pipe(prompt=r['prompt'], height=1024, width=1024, num_inference_steps=20, guidance_scale=4.0,
                  generator=torch.Generator('cuda').manual_seed(zlib.crc32((r['id'] + SALT).encode()))).images[0]
    except Exception as e:
        say('ERR', r['id'], type(e).__name__, str(e)[:160]); continue
    tmp = os.path.join(OUT, r['id'] + '.tmp'); im.resize((768, 768)).save(tmp, 'JPEG', quality=90); os.replace(tmp, os.path.join(OUT, r['id'] + '.jpg'))
    n += 1; say(n, r['id'], round(time.time() - t, 1))
else:
    say('ALL_DONE', n, time.strftime('%m-%d %H:%M'))
