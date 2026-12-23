import os, json, time, re, requests
import pymupdf
from PIL import Image
import pytesseract

print("Opening PDF...", flush=True)
doc = pymupdf.open("book.pdf")
print("Pages:", len(doc), flush=True)

os.makedirs("assets/images", exist_ok=True)

def ocr_page(idx, zoom=1.6):
    pix = doc[idx].get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), alpha=False)
    img = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
    return pytesseract.image_to_string(img, lang="fas")

def save_page_jpeg(idx, path, zoom=1.8):
    if idx >= len(doc):
        return False
    pix = doc[idx].get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), alpha=False)
    pix.save(path)
    return True

def extract_images(page_idxs, prefix, limit=3):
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
            if fname not in saved:
                saved.append(fname)
        except Exception:
            pass
        if len(saved) >= limit:
            break
    return saved

# استخراج تصاویر جلد و صفحات اول برای تم امبولانسی
cover_images = []
if save_page_jpeg(0, "assets/images/cover.jpg"):
    cover_images.append("assets/images/cover.jpg")
if save_page_jpeg(3, "assets/images/cover_logo.jpg"):
    cover_images.append("assets/images/cover_logo.jpg")
cover_images += extract_images([0, 1, 2, 3, 4], prefix="cover", limit=6)
print("cover images:", len(cover_images), flush=True)

def extract_ai_content(r):
    text = (r.text or "").strip()
    if not text:
        return None
    if "data:" in text:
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
    try:
        data = r.json()
        return data["choices"][0]["message"]["content"]
    except Exception:
        return None

def post_chat(url, headers, payload):
    r = requests.post(url, headers=headers, json=payload, timeout=55)
    host = url.split("//")[1].split("/")[0]
    print(f"AI[{host}] HTTP: {r.status_code}", flush=True)
    if r.status_code != 200:
        print("  body:", (r.text or "")[:200], flush=True)
        return None, r.status_code
    return extract_ai_content(r), 200

def ask_ai(prompt):
    token = os.environ.get("GITHUB_TOKEN", "")
    messages = [
        {"role": "system", "content": "تو یک دستیار پزشکی و آموزشی دقیق فارسی هستی. فقط JSON خالص و معتبر برگردان، بدون ``` و بدون متن اضافه."},
        {"role": "user", "content": prompt}
    ]
    providers = [
        ("hackclub", "https://ai.hackclub.com/chat/completions", {"Content-Type": "application/json"}, "qwen/qwen3-32b"),
        ("pollinations", "https://text.pollinations.ai/openai", {"Content-Type": "application/json"}, "openai"),
        ("github", "https://models.github.ai/inference/chat/completions",
         {"Content-Type": "application/json", "Authorization": f"Bearer {token}"}, "openai/gpt-4o-mini"),
    ]
    for name, url, headers, model in providers:
        payload = {
            "model": model,
            "messages": messages,
            "temperature": 0.2,
            "stream": False,
            "max_tokens": 3200,
        }
        for attempt in range(2):
            try:
                content, status = post_chat(url, headers, payload)
                if content and content.strip():
                    print(f"  provider used: {name}", flush=True)
                    return content
                if status == 429:
                    time.sleep(10)
                else:
                    time.sleep(2)
            except Exception as e:
                print(f"AI[{name}] exception:", e, flush=True)
                time.sleep(2)
    return None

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

FALLBACK_TOC = [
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

if not toc or not isinstance(toc, list) or len(toc) < 5:
    print("TOC fallback used", flush=True)
    toc = FALLBACK_TOC

toc = [t for t in toc if isinstance(t, dict) and t.get("title") and t.get("page")]
for t in toc:
    try:
        t["page"] = int(t["page"])
    except Exception:
        t["page"] = 9
toc.sort(key=lambda x: x["page"])
print("TOC items:", len(toc), flush=True)

with open("toc.json", "w", encoding="utf-8") as f:
    json.dump(toc, f, ensure_ascii=False, indent=2)

def split_sentences(text):
    parts = re.split(r'(?<=[.!؟?])\s+|\n+', text)
    return [p.strip() for p in parts if len(p.strip()) > 45]

def build_fallback_questions(title, combined):
    sents = split_sentences(combined)
    if len(sents) < 4:
        return []
    qs = []
    used = set()
    for i in range(min(len(sents), 12)):
        if len(qs) >= 4:
            break
        correct_s = sents[i][:110]
        if correct_s in used:
            continue
        distractors = []
        for j in range(len(sents)):
            if j == i:
                continue
            d = sents[j][:110]
            if d != correct_s and d not in distractors:
                distractors.append(d)
            if len(distractors) == 3:
                break
        if len(distractors) < 3:
            continue
        opts = [correct_s] + distractors
        shift = i % 4
        opts = opts[shift:] + opts[:shift]
        correct_idx = opts.index(correct_s)
        qs.append({
            "question": f"کدام گزینه با متن مبحث «{title}» مطابقت دارد؟",
            "options": opts,
            "correct": correct_idx,
            "explanation": "این گزینه مستقیماً از متن کتاب استخراج شده است."
        })
        used.add(correct_s)
    return qs

def build_fallback_practice(title):
    return [
        {
            "prompt": f"در مواجهه با بیمار در مبحث «{title}»، اولین اقدام کدام است؟",
            "options": [
                {"text": "ارزیابی اولیه (ABC، علائم حیاتی و شرح حال)", "correct": True,
                 "feedback": "درست است؛ همیشه ابتدا ارزیابی اولیه انجام می‌شود."},
                {"text": "تجویز فوری دارو بدون ارزیابی", "correct": False,
                 "feedback": "نادرست است؛ تجویز بدون ارزیابی اولیه خطرناک است."}
            ]
        },
        {
            "prompt": f"پس از پایدارسازی اولیه در «{title}»، گام بعدی چیست؟",
            "options": [
                {"text": "اقدام درمانی طبق پروتکل و پایش بیمار", "correct": True,
                 "feedback": "درست است؛ ادامه درمان بر اساس پروتکل و پایش بیمار."},
                {"text": "ترخیص فوری بیمار بدون پیگیری", "correct": False,
                 "feedback": "نادرست است؛ بیمار باید طبق پروتکل پیگیری یا منتقل شود."}
            ]
        }
    ]

def build_fallback(title, combined, imgs):
    lines = [ln.strip() for ln in combined.split("\n") if len(ln.strip()) > 30]
    blocks = []
    for ln in lines[:4]:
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
        {"id": "n2", "label": "انتقال و پیگیری", "level": 1, "detail": "ثبت و تحویل"},
    ]
    flow_edges = [
        {"from": "root", "to": "n0"},
        {"from": "root", "to": "n1"},
        {"from": "root", "to": "n2"},
    ]

    return {
        "title": title,
        "summary": title,
        "bg_image": imgs[0] if imgs else (cover_images[0] if cover_images else ""),
        "blocks": blocks,
        "flowchart": {"nodes": flow_nodes, "edges": flow_edges},
        "decision_practice": build_fallback_practice(title),
        "questions": build_fallback_questions(title, combined),
        "text": combined,
    }

sessions = []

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
    combined_ai = combined_full[:3000]

    imgs = extract_images(pages, prefix=f"s{i+1}", limit=3)
    print("  extracted images:", len(imgs), flush=True)

    prompt = f"""متن مبحث «{title}» از کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی»:
{combined_ai}

فقط یک JSON معتبر با این ساختار برگردان (بدون ``` و بدون متن اضافه):
{{
  "title": "{title}",
  "summary": "یک جمله خلاصه فارسی",
  "bg_image": "{imgs[0] if imgs else (cover_images[0] if cover_images else '')}",
  "blocks": [
    {{"type": "text", "title": "توضیح کلی", "content": "خلاصه و توضیح تمیز"}},
    {{"type": "steps", "title": "گام‌های اجرایی", "items": ["گام ۱", "گام ۲", "گام ۳"]}},
    {{"type": "table", "title": "جدول دوز / معیارها", "headers": ["ستون ۱", "ستون ۲"], "rows": [["مقدار ۱", "مقدار ۲"]]}},
    {{"type": "alert", "level": "warning", "title": "هشدار", "content": "نکته مهم"}}
  ],
  "flowchart": {{
    "nodes": [
      {{"id":"root","label":"{title}","level":0,"detail":"شروع"}},
      {{"id":"n0","label":"ارزیابی اولیه","level":1,"detail":""}},
      {{"id":"n1","label":"اقدام درمانی","level":1,"detail":""}},
      {{"id":"n2","label":"پیگیری","level":1,"detail":""}}
    ],
    "edges": [
      {{"from":"root","to":"n0"}},
      {{"from":"root","to":"n1"}},
      {{"from":"root","to":"n2"}}
    ]
  }},
  "decision_practice": [
    {{
      "prompt": "سناریوی تصمیم‌گیری مرحله ۱",
      "options": [
        {{"text": "گزینه درست", "correct": true, "feedback": "چرا درست است"}},
        {{"text": "گزینه نادرست", "correct": false, "feedback": "چرا نادرست است"}}
      ]
    }}
  ],
  "questions": [
    {{
      "question": "سؤال چهارگزینه‌ای فارسی",
      "options": ["گزینه ۱", "گزینه ۲", "گزینه ۳", "گزینه ۴"],
      "correct": 0,
      "explanation": "توضیح کوتاه"
    }}
  ]
}}
دستورالعمل مهم:
- decision_practice حداقل ۳ مرحله با دقیقاً ۲ گزینه باشد.
- questions حداقل ۴ سؤال چهارگزینه‌ای باشد.
- اگر تصویری موجود است: {json.dumps(imgs, ensure_ascii=False)}"""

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
        if not data.get("decision_practice") or not isinstance(data["decision_practice"], list):
            data["decision_practice"] = build_fallback_practice(title)
        if not data.get("questions") or not isinstance(data["questions"], list):
            data["questions"] = build_fallback_questions(title, combined_full)
        if not data.get("bg_image"):
            data["bg_image"] = imgs[0] if imgs else (cover_images[0] if cover_images else "")

    sessions.append(data)
    with open("assets/book_data.json", "w", encoding="utf-8") as f:
        json.dump({"sessions": sessions, "cover_images": cover_images}, f, ensure_ascii=False, indent=2)
    time.sleep(2)

print("ALL DONE. Total sessions:", len(sessions), flush=True)
