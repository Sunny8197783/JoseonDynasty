"""로컬 ComfyUI로 그림 고쳐 그리기(FLUX.2 klein)와 그림 움직이기(Wan 2.2 5B). 인터넷과 크레딧을 쓰지 않는다."""
import io
import json
import subprocess
import sys
import time
import urllib.request
import uuid
from pathlib import Path

from PIL import Image

REPO = Path(__file__).resolve().parents[2]
COMFY = REPO / "ComfyUI"
sys.path += [str(COMFY), str(REPO / "tools" / "vfx")]
import gen  # noqa: E402
import wan_vfx  # noqa: E402

URL = "http://127.0.0.1:8188"
_engine = None


def _get(path):
    with urllib.request.urlopen(URL + path, timeout=60) as r:
        return r.read()


def start():
    global _engine
    try:
        _get("/system_stats")
        return
    except OSError:
        pass
    log = open(Path(__file__).with_name("engine.log"), "wb")
    _engine = subprocess.Popen([str(COMFY / "venv/Scripts/python.exe"), "main.py", "--listen", "127.0.0.1", "--port", "8188", "--offline", "--disable-auto-launch"],
                               cwd=COMFY, stdout=log, stderr=log, stdin=subprocess.DEVNULL, creationflags=0x08000000)
    for _ in range(180):
        time.sleep(1)
        try:
            _get("/system_stats")
            return
        except OSError:
            if _engine.poll() is not None:
                break
    raise SystemExit("그림 엔진이 켜지지 않았다")


def stop():
    if _engine:
        _engine.terminate()


def upload(path):
    name, mark = "inkshaman_" + Path(path).name, uuid.uuid4().hex
    body = (f'--{mark}\r\nContent-Disposition: form-data; name="overwrite"\r\n\r\ntrue\r\n--{mark}\r\nContent-Disposition: form-data; name="image"; '
            f'filename="{name}"\r\nContent-Type: image/png\r\n\r\n').encode() + Path(path).read_bytes() + f"\r\n--{mark}--\r\n".encode()
    urllib.request.urlopen(urllib.request.Request(URL + "/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={mark}"}), timeout=60).read()
    return name


def run(graph):
    for node in graph.values():
        if node["class_type"] == "SaveImage":
            node["class_type"], node["inputs"] = "PreviewImage", {"images": node["inputs"]["images"]}
    request = urllib.request.Request(URL + "/prompt", json.dumps({"prompt": graph}).encode(), {"Content-Type": "application/json"})
    job = json.loads(urllib.request.urlopen(request, timeout=60).read())["prompt_id"]
    while True:
        time.sleep(2)
        entry = json.loads(_get("/history/" + job)).get(job)
        if entry and entry["status"].get("status_str") == "error":
            raise RuntimeError(json.dumps(entry["status"]["messages"])[-1500:])
        if entry and entry.get("outputs"):
            files = [f for out in entry["outputs"].values() for f in out.get("images", [])]
            return [Image.open(io.BytesIO(_get(f"/view?filename={f['filename']}&subfolder={f['subfolder']}&type={f['type']}"))).convert("RGB") for f in files]


def paint(prompt, seed, size=1024):
    """본뜨는 그림 없이 prompt대로 그린다."""
    return run(gen.klein(prompt, seed, size, size, "ink"))[0]


def repaint(image, prompt, seed, size=1024):
    """image를 본떠 prompt대로 고쳐 그린다."""
    g = gen.klein(prompt, seed, size, size, "ink")
    g["20"] = {"class_type": "LoadImage", "inputs": {"image": upload(image)}}
    g["21"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["20", 0], "vae": ["3", 0]}}
    g["22"] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["4", 0], "latent": ["21", 0]}}
    g["23"] = {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["5", 0], "latent": ["21", 0]}}
    g["6"]["inputs"].update(positive=["22", 0], negative=["23", 0])
    return run(g)[0]


def animate(image, prompt, negative, seed, frames, size=640, steps=20):
    """image를 첫 장면으로 삼아 움직인다."""
    g = wan_vfx.build_workflow(prompt, seed, size, frames, steps, 5.0, 8.0, "ink")
    g["5"]["inputs"]["text"] = negative
    g["20"] = {"class_type": "LoadImage", "inputs": {"image": upload(image)}}
    g["7"]["inputs"]["start_image"] = ["20", 0]
    return run(g)
