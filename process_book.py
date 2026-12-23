import os, json, time, re, requests
import pymupdf
from PIL import Image
import pytesseract

print("Opening PDF...", flush=True)
doc = pymupdf.open("book.pdf")
print("Pages:", len(doc), flush=True)

os.makedirs("assets/images", exist_ok=True)

def ocr_page(idx, zoom=1.8):
    pix = doc[idx].get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), alpha=False)
    img = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
    return pytesseract.image_to_string(img, lang="fas")

def extract_images(page_idxs, prefix):
    candidates = []
    for idx in page_idxs:
        if idx >= len(doc):
            continue
        page = doc[idx]
        for img_info in page.get_images(full=True):
            xref = img_info[0]
            try:
                base = doc.extract_image(xref)
                w, h = base["width"], base["height"]
                if w < 60 or h < 60:
                    continue
                if w * h > 12_000_000:
                    continue
                candidates.append((w * h, xref, base))
            except Exception:
                pass
    seen = set()
    candidates.sort(reverse=True, key=lambda x: x[0])
    saved = []
    for _, xref, base in candidates:
        if xref in seen:
            continue
        seen.add(xref)
        ext = base.get("ext", "png").lower()
        if ext not in ("png", "jpeg", "jpg"):
            ext = "png"
        fname = f"assets/images/{prefix}_{xref}.{ext}"
        try:
            if not os.path.exists(fname):
                with open(fname, "wb") as f:
                    f.write(base["image"])
            saved.append(fname)
        except Exception:
            pass
        if len(saved) >= 3:
            break
    return saved

def extract_ai_content(r):
    text = (r.text or "").strip()
    if not text:
        print("AI empty body", flush=True)
        return None
    # اگر پاسخ استریم SSE بود
    if text.startswith("data:") or "\ndata:" in text:
        chunks = []
        final_content = None
        for line in text.splitlines():
            line = line.strip()
            if not line.startswith("data:"):
                continue
            payload_str = line[5:].strip()
            if payload_str == "[DONE]":
                continue
            try:
                obj = json.loads(payload_str)
                choices = obj.get("choices") or []
                if choices:
                    ch = choices[0]
                    if "message" in ch and ch["message"].get("content"):
                        final_content = ch["message"]["content"]
                    elif "delta" in ch and ch["delta"].get("content"):
                        chunks.append(ch["delta"]["content"])
            except Exception:
                pass
        if final_content:
            return final_content
        if chunks:
            return "".join(chunks)
        return None
    # پاسخ JSON عادی
    try:
        data = r.json()
        return data["choices"][0]["message"]["content"]
    except Exception as e:
        print("AI json parse error:", e, "body:", text[:200], flush=True)
        return None

def ask_ai(prompt):
    token = os.environ.get("GITHUB_TOKEN")
    url = "https://models.github.ai/inference/chat/completions"
    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
        "Accept": "application/json",
    }
    models = ["openai/gpt-4o-mini", "openai/gpt-4o"]
    for model in models:
        payload = {
            "model": model,
            "messages": [
                {"role": "system", "content": "تو یک دستیار پزشکی و آموزشی دقیق فارسی هستی. فقط JSON خالص و معتبر برگردان، بدون ``` و بدون متن اضافه."},
                {"role": "user", "content": prompt}
            ],
            "temperature": 0.2,
            "stream": False,
            "max_tokens": 4096,
        }
        for attempt in range(3):
            try:
                r = requests.post(url, headers=headers, json=payload, timeout=60)
                print(f"AI[{model}] HTTP: {r.status_code}", flush=True)
                if r.status_code == 200:
                    content = extract_ai_content(r)
                    if content:
                        return content
                    time.sleep(3)
                elif r.status_code == 429:
                    time.sleep(12)
                else:
                    print("AI body:", (r.text or "")[:200], flush=True)
                    time.sleep(4)
            except Exception as e:
                print("AI error:", e, flush=True)
                time.sleep(4)
    return None

def parse_json(text):
    if not text:
        return None
    text = text.strip()
    text = re.sub(r'^```(?:json)?\s*', '', text)
    text = re.sub(r'\s*```$', '', text)
    m = re.search(r'(\[.*\]|\{.*\})', text, re.S)
    if m:
        text = m.group(1)
    try:
        return json.loads(text)
    except Exception as e:
        print("JSON error:", e, flush=True)
        return None

print("Extracting TOC...", flush=True)
toc_texts = []
for idx in [7, 8]:
    if idx < len(doc):
        toc_texts.append(ocr_page
