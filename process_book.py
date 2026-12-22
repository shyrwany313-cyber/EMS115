import os, json, time, re, requests
import pymupdf
from PIL import Image
import pytesseract

print("Opening PDF...", flush=True)
doc = pymupdf.open("book.pdf")
print("Pages:", len(doc), flush=True)

def ocr_page(idx, zoom=1.8):
    pix = doc[idx].get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), alpha=False)
    img = Image.frombytes("RGB", [pix.width, pix.height], pix.samples)
    return pytesseract.image_to_string(img, lang="fas")

def ask_ai(prompt):
    token = os.environ.get("GITHUB_TOKEN")
    url = "https://models.github.ai/inference/chat/completions"
    headers = {
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
    }
    models = ["openai/gpt-4o-mini", "openai/gpt-4o"]
    for model in models:
        payload = {
            "model": model,
            "messages": [
                {"role": "system", "content": "تو یک دستیار دقیق فارسی هستی. فقط JSON خالص و معتبر برگردان، بدون ``` و بدون متن اضافه."},
                {"role": "user", "content": prompt}
            ],
            "temperature": 0.2
        }
        for attempt in range(3):
            try:
                r = requests.post(url, headers=headers, json=payload, timeout=45)
                print(f"AI[{model}] HTTP: {r.status_code}", flush=True)
                if r.status_code == 200:
                    data = r.json()
                    return data["choices"][0]["message"]["content"]
                elif r.status_code == 429:
                    time.sleep(12)
                else:
                    print("AI body:", r.text[:200], flush=True)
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
for idx in [7, 8]:  # صفحات 8 و 9 فایل PDF
    if idx < len(doc):
        toc_texts.append(ocr_page(idx))

toc_prompt = (
    "این متن استخراج‌شده از صفحات فهرست مطالب کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی» است.\n"
    "تمام سرفصل‌ها و پروتکل‌ها را با شماره صفحه چاپی استخراج کن و فقط JSON خالص به شکل زیر برگردان:\n"
    '[{"title":"عنوان دقیق","page":9}, ...]\n'
    "حداقل ۲۵ تا ۵۰ سرفصل واقعی را از متن استخراج کن. بدون هیچ متن اضافه.\n\n"
    + "\n---\n".join(toc_texts)
)
toc = parse_json(ask_ai(toc_prompt))

# لیست پشتیبان واقعی اگر AI در استخراج فهرست خطا داد
if not toc or not isinstance(toc, list) or len(toc) < 5:
    print("TOC AI fallback used", flush=True)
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

os.makedirs("assets", exist_ok=True)
sessions = []
done = set()

for i, item in enumerate(toc):
    title = str(item["title"]).strip()
    start_printed = int(item["page"])
    end_printed = int(toc[i+1]["page"]) - 1 if i + 1 < len(toc) else 107
    start_idx = max(0, start_printed + 1)
    end_idx = max(start_idx, end_printed + 1)
    pages = list(range(start_idx, min(end_idx + 1, start_idx + 3, len(doc))))
    print(f"[{i+1}/{len(toc)}] {title} (pages {start_printed}-{end_printed})", flush=True)

    page_texts = [ocr_page(p) for p in pages]
    combined = "\n\n".join(page_texts)[:4500]

    prompt = f"""این متن مربوط به مبحث «{title}» از کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی» است.
فقط JSON خالص با این ساختار برگردان:
{{
  "title": "{title}",
  "text": "متن کامل، تمیز و پاراگراف‌بندی‌شده فارسی مبحث",
  "flowchart": {{
    "nodes": [
      {{"id":"root","label":"{title}","level":0}},
      {{"id":"n0","label":"گام یا مفهوم کلیدی ۱","level":1}},
      {{"id":"n1","label":"گام یا مفهوم کلیدی ۲","level":1}},
      {{"id":"n2","label":"گام یا مفهوم کلیدی ۳","level":1}}
    ],
    "edges": [
      {{"from":"root","to":"n0"}},
      {{"from":"root","to":"n1"}},
      {{"from":"root","to":"n2"}}
    ]
  }},
  "questions": [
    {{
      "question":"سؤال چهارگزینه‌ای فارسی از همین مبحث",
      "options":["گزینه ۱","گزینه ۲","گزینه ۳","گزینه ۴"],
      "correct":0,
      "explanation":"توضیح کوتاه فارسی چرا این گزینه درست است"
    }}
  ]
}}
حتماً حداقل ۴ سؤال چهارگزینه‌ای بساز که کل مبحث را پوشش دهد. correct عددی بین ۰ تا ۳ باشد.
متن کتاب:
{combined}"""

    raw = ask_ai(prompt)
    data = parse_json(raw)
    if not data or not isinstance(data, dict):
        data = {
            "title": title,
            "text": combined,
            "flowchart": {
                "nodes": [
                    {"id": "root", "label": title, "level": 0},
                    {"id": "n0", "label": "ارزیابی اولیه", "level": 1},
                    {"id": "n1", "label": "اقدامات درمانی", "level": 1},
                    {"id": "n2", "label": "انتقال و پیگیری", "level": 1}
                ],
                "edges": [
                    {"from": "root", "to": "n0"},
                    {"from": "root", "to": "n1"},
                    {"from": "root", "to": "n2"}
                ]
            },
            "questions": []
        }
    data["title"] = title
    if not data.get("flowchart") or not data["flowchart"].get("nodes"):
        data["flowchart"] = {
            "nodes": [{"id": "root", "label": title, "level": 0}],
            "edges": []
        }
    if "questions" not in data or not isinstance(data["questions"], list):
        data["questions"] = []
    sessions.append(data)
    done.add(title)
    with open("assets/book_data.json", "w", encoding="utf-8") as f:
        json.dump({"sessions": sessions}, f, ensure_ascii=False, indent=2)
    time.sleep(3)

print("ALL DONE. Total sessions:", len(sessions), flush=True)
