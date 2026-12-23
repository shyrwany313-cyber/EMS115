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
                if w < 60 or h < 60 or w * h > 12_000_000:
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

def extract_json(text):
    if not text:
        return None
    text = text.strip()
    text = re.sub(r'^```(?:json)?\s*', '', text)
    text = re.sub(r'\s*```$', '', text)
    start = -1
    for i, ch in enumerate(text):
        if ch in "{[":
            start = i
            break
    if start == -1:
        return None
    try:
        obj, _ = json.JSONDecoder().raw_decode(text, start)
        return obj
    except Exception:
        try:
            return json.loads(text)
        except Exception:
            return None

def call_github_models(prompt, token):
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
        for attempt in range(2):
            try:
                r = requests.post(url, headers=headers, json=payload, timeout=45)
                print(f"AI[GH:{model}] HTTP: {r.status_code}", flush=True)
                if r.status_code == 200:
                    data = r.json()
                    content = data.get("choices", [{}])[0].get("message", {}).get("content")
                    if content and content.strip():
                        return content
                    print("GH returned empty content", flush=True)
                elif r.status_code == 429:
                    print("GH rate limit, waiting...", flush=True)
                    time.sleep(10)
                else:
                    print("GH body:", r.text[:200], flush=True)
                    time.sleep(4)
            except Exception as e:
                print("GH exception:", e, flush=True)
                time.sleep(4)
    return None

def call_keylessai(prompt):
    url = "https://keylessai.thryx.workers.dev/v1/chat/completions"
    headers = {"Content-Type": "application/json"}
    payload = {
        "model": "gpt-4o-mini",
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
            print(f"AI[KeylessAI] HTTP: {r.status_code}", flush=True)
            if r.status_code == 200:
                data = r.json()
                content = data.get("choices", [{}])[0].get("message", {}).get("content")
                if content and content.strip():
                    return content
                print("KeylessAI empty content", flush=True)
            else:
                print("KeylessAI body:", r.text[:200], flush=True)
                time.sleep(5)
        except Exception as e:
            print("KeylessAI exception:", e, flush=True)
            time.sleep(5)
    return None

def ask_ai(prompt):
    token = os.environ.get("GITHUB_TOKEN")
    # ۱. امتحان GitHub Models
    content = call_github_models(prompt, token)
    if content:
        return content
    # ۲. اگر GitHub Models جواب نداد، برو سراغ KeylessAI
    print("Switching to KeylessAI...", flush=True)
    return call_keylessai(prompt)

print("Extracting TOC...", flush=True)
toc_texts = []
for idx in [7, 8]:
    if idx < len(doc):
        toc_texts.append(ocr_page(idx))

toc_prompt = (
    "این متن استخراج‌شده از صفحات فهرست مطالب کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی» است.\n"
    "تمام سرفصل‌ها و پروتکل‌ها را با شماره صفحه چاپی استخراج کن و فقط JSON معتبر به شکل زیر برگردان:\n"
    '[{"title":"عنوان دقیق","page":9}, ...]\n'
    "بدون هیچ متن اضافه.\n\n"
    + "\n---\n".join(toc_texts)
)
toc = extract_json(ask_ai(toc_prompt))

if not toc or not isinstance(toc, list) or len(toc) < 5:
    print("TOC fallback used", flush=True)
    toc = [
        {"title": "مقدمه و سیستم‌های فوریت‌های پزشکی", "page": 9},
        {"title": "پروتکل تاکیکاردی نبض دار بزرگسالان (QRS≤0.12 و HR>150)", "page": 60},
        {"title": "پروتکل تاکیکاردی نبض دار بزرگسالان (QRS>0.12 و HR>150)", "page": 62},
        {"title": "پروتکل مدیریت بیمار پس از ایست قلبی بزرگسالان", "page": 64},
        {"title": "پروتکل درد قفسه سینه", "page": 66},
        {"title": "پروتکل مدیریت بیمار ACS", "page": 68},
        {"title": "پروتکل ادم حاد ریه", "page": 70},
        {"title": "پروتکل افزایش فشار خون (BP>140/90)", "page": 71},
        {"title": "پروتکل تنگی نفس", "page": 72},
        {"title": "پروتکل انسداد راه هوایی", "page": 74},
        {"title": "پروتکل کودک سرما خورده", "page": 76},
        {"title": "پروتکل COPD/آسم", "page": 78},
        {"title": "پروتکل اختلال هوشیاری", "page": 80},
        {"title": "پروتکل تشنج", "page": 82},
        {"title": "پروتکل سردرد", "page": 84},
        {"title": "پروتکل مدیریت سکته مغزی", "page": 86},
        {"title": "پروتکل سرگیجه حقیقی", "page": 88},
        {"title": "پروتکل اختلال قند خون", "page": 89},
        {"title": "پروتکل ضعف و بی حالی", "page": 90},
        {"title": "پروتکل تهوع و استفراغ", "page": 92},
        {"title": "پروتکل درد شکم", "page": 94},
        {"title": "پروتکل اضطراب و بی قراری", "page": 95},
        {"title": "پروتکل اورژانس رفتاری", "page": 96},
        {"title": "پروتکل خونریزی واژینال", "page": 99},
        {"title": "پروتکل زایمان اورژانسی", "page": 100},
        {"title": "پروتکل پره‌اکلامپسی شدید و اکلامپسی", "page": 102},
        {"title": "پروتکل تشخیص بالینی مرگ", "page": 104},
        {"title": "جدول اقدامات پیشگیری", "page": 105},
        {"title": "جدول آنتی دوت‌ها", "page": 107},
    ]

toc = [t for t in toc if isinstance(t, dict) and t.get("title") and t.get("page")]
for t in toc:
    t["page"] = int(t["page"])
toc.sort(key=lambda x: x["page"])
print("TOC items:", len(toc), flush=True)

with open("toc.json", "w", encoding="utf-8") as f:
    json.dump(toc, f, ensure_ascii=False, indent=2)

sessions = []

def build_fallback(title, combined, imgs):
    lines = [ln.strip() for ln in combined.split("\n") if len(ln.strip()) > 25]
    blocks = []
    for ln in lines[:5]:
        blocks.append({"type": "text", "title": "", "content": ln})

    steps = [ln for ln in lines if re.match(r'^([0-9۰-۹]+[\.\)\-]|گام|مرحله)', ln)]
    if steps:
        blocks.insert(0, {"type": "steps", "title": "گام‌های اجرایی", "items": steps[:5]})

    for img in imgs[:2]:
        blocks.append({"type": "image", "path": img, "caption": "تصویر از کتاب"})

    flow_nodes = [
        {"id": "root", "label": title, "level": 0, "detail": ""},
        {"id": "n0", "label": "ارزیابی اولیه", "level": 1, "detail": "علائم حیاتی و شرح حال"},
        {"id": "n1", "label": "اقدام درمانی", "level": 1, "detail": "طبق پروتکل"},
        {"id": "n2", "label": "انتقال و پیگیری", "level": 2, "detail": "ثبت و تحویل"},
    ]
    flow_edges = [
        {"from": "root", "to": "n0"},
        {"from": "root", "to": "n1"},
        {"from": "n1", "to": "n2"},
    ]

    return {
        "title": title,
        "summary": title,
        "bg_image": imgs[0] if imgs else "",
        "blocks": blocks,
        "flowchart": {"nodes": flow_nodes, "edges": flow_edges},
        "questions": [],
        "text": combined,
    }

for i, item in enumerate(toc):
    title = str(item["title"]).strip()
    start_printed = int(item["page"])
    end_printed = int(toc[i + 1]["page"]) - 1 if i + 1 < len(toc) else 107
    start_idx = max(0, start_printed + 1)
    end_idx = max(start_idx, end_printed + 1)
    pages = list(range(start_idx, min(end_idx + 1, start_idx + 3, len(doc))))
    print(f"[{i + 1}/{len(toc)}] {title} (pages {start_printed}-{end_printed})", flush=True)

    page_texts = [ocr_page(p) for p in pages]
    combined_full = "\n\n".join(page_texts).strip()
    combined_ai = combined_full[:3500]

    imgs = extract_images(pages, prefix=f"s{i+1}")
    print("  extracted images:", len(imgs), flush=True)

    prompt = f"""متن مربوط به مبحث «{title}» از کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی»:
{combined_ai}

فقط یک JSON معتبر با این ساختار برگردان (بدون ``` و بدون متن اضافه):
{{
  "title": "{title}",
  "summary": "یک جمله خلاصه فارسی",
  "bg_image": "{imgs[0] if imgs else ''}",
  "blocks": [
    {{"type": "text", "title": "توضیح کلی", "content": "خلاصه و توضیح تمیز"}},
    {{"type": "steps", "title": "گام‌های اجرایی", "items": ["گام ۱", "گام ۲"]}},
    {{"type": "table", "title": "جدول دوز / معیارها", "headers": ["ستون ۱", "ستون ۲"], "rows": [["مقدار ۱", "مقدار ۲"]]}},
    {{"type": "alert", "level": "warning", "title": "هشدار", "content": "نکته مهم"}},
    {{"type": "image", "path": "{imgs[0] if imgs else ''}", "caption": "تصویر کتاب"}}
  ],
  "flowchart": {{
    "nodes": [
      {{"id":"root","label":"{title}","level":0,"detail":"شروع"}},
      {{"id":"n0","label":"ارزیابی اولیه","level":1,"detail":""}},
      {{"id":"n1","label":"اقدام درمانی","level":1,"detail":""}},
      {{"id":"n2","label":"پیگیری","level":2,"detail":""}}
    ],
    "edges": [
      {{"from":"root","to":"n0"}},
      {{"from":"root","to":"n1"}},
      {{"from":"n1","to":"n2"}}
    ]
  }},
  "questions": [
    {{
      "question":"سؤال چهارگزینه‌ای فارسی",
      "options":["گزینه ۱","گزینه ۲","گزینه ۳","گزینه ۴"],
      "correct":0,
      "explanation":"توضیح کوتاه"
    }}
  ]
}}
حداقل ۴ سؤال چهارگزینه‌ای بساز. اگر تصویر موجود است در blocks قرار بده: {json.dumps(imgs, ensure_ascii=False)}"""

    raw = ask_ai(prompt)
    data = extract_json(raw)

    if not data or not isinstance(data, dict) or not data.get("blocks"):
        print("  fallback used (AI invalid/empty)", flush=True)
        data = build_fallback(title, combined_full, imgs)
    else:
        data["title"] = title
        data["text"] = combined_full
        if not data.get("flowchart") or not data["flowchart"].get("nodes"):
            fb = build_fallback(title, combined_full, imgs)
            data["flowchart"] = fb["flowchart"]
        if not data.get("questions"):
            data["questions"] = []
        if not data.get("bg_image") and imgs:
            data["bg_image"] = imgs[0]

    sessions.append(data)
    with open("assets/book_data.json", "w", encoding="utf-8") as f:
        json.dump({"sessions": sessions}, f, ensure_ascii=False, indent=2)
    time.sleep(3)

print("ALL DONE. Total sessions:", len(sessions), flush=True)
