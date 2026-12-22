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
    # روش اول: GitHub Models جدید (با توکن خود گیت‌هاب)
    try:
        from openai import OpenAI
        client = OpenAI(
            base_url="https://models.github.ai/inference",
            api_key=os.environ.get("GITHUB_TOKEN"),
            timeout=25.0,
            max_retries=1,
        )
        r = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[
                {"role": "system", "content": "تو یک دستیار دقیق فارسی هستی. فقط JSON خالص برگردان."},
                {"role": "user", "content": prompt}
            ],
            temperature=0.2,
        )
        return r.choices[0].message.content
    except Exception as e:
        print("GitHub Models error:", e, flush=True)

    # روش دوم: Pollinations (بدون کلید)
    try:
        url = "https://text.pollinations.ai/openai"
        payload = {
            "model": "openai",
            "messages": [
                {"role": "system", "content": "تو یک دستیار دقیق فارسی هستی. فقط JSON خالص برگردان."},
                {"role": "user", "content": prompt}
            ],
            "temperature": 0.2
        }
        r = requests.post(url, json=payload, timeout=40)
        if r.status_code == 200:
            return r.json()["choices"][0]["message"]["content"]
        print("Pollinations HTTP:", r.status_code, flush=True)
    except Exception as e:
        print("Pollinations error:", e, flush=True)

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
        toc_texts.append(ocr_page(idx))

toc_prompt = (
    "این متن استخراج‌شده از صفحات فهرست مطالب کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی» است.\n"
    "تمام سرفصل‌ها و پروتکل‌ها را با شماره صفحه چاپی استخراج کن و فقط JSON خالص به شکل زیر برگردان:\n"
    '[{"title":"عنوان","page":9},...]\n'
    "بدون هیچ متن اضافه.\n\n"
    + "\n---\n".join(toc_texts)
)
toc = parse_json(ask_ai(toc_prompt))
if not toc or not isinstance(toc, list):
    print("TOC failed, using fallback", flush=True)
    toc = [{"title": f"بخش {i+1}", "page": 9 + i*2} for i in range(25)]

toc = [t for t in toc if isinstance(t, dict) and t.get("title") and t.get("page")]
toc.sort(key=lambda x: int(x["page"]))
print("TOC items:", len(toc), flush=True)

with open("toc.json", "w", encoding="utf-8") as f:
    json.dump(toc, f, ensure_ascii=False, indent=2)

os.makedirs("assets", exist_ok=True)
sessions = []
done = set()
if os.path.exists("assets/book_data.json"):
    try:
        old = json.load(open("assets/book_data.json", encoding="utf-8"))
        for s in old.get("sessions", []):
            if s.get("title") != "جلسه نمونه ۱: معرفی":
                sessions.append(s)
                done.add(s.get("title"))
    except Exception:
        pass

for i, item in enumerate(toc):
    title = str(item["title"]).strip()
    if title in done:
        print("Skip:", title, flush=True)
        continue

    start_printed = int(item["page"])
    end_printed = int(toc[i+1]["page"]) - 1 if i+1 < len(toc) else 107
    start_idx = max(0, start_printed + 1)
    end_idx = max(start_idx, end_printed + 1)
    pages = list(range(start_idx, min(end_idx + 1, start_idx + 2, len(doc))))
    print(f"[{i+1}/{len(toc)}] {title}", flush=True)

    page_texts = [ocr_page(p) for p in pages]
    combined = "\n\n".join(page_texts)[:4500]

    prompt = f"""این متن مربوط به مبحث «{title}» از کتاب «درمان‌های گام‌به‌گام در اورژانس پیش‌بیمارستانی» است.
فقط JSON خالص با این ساختار برگردان (بدون ``` و متن اضافه):
{{
  "title": "{title}",
  "text": "متن کامل و تمیز فارسی مبحث",
  "flowchart": {{
    "nodes": [{{"id":"root","label":"عنوان اصلی","level":0}},{{"id":"n0","label":"گام اول","level":1}}],
    "edges": [{{"from":"root","to":"n0"}}]
  }},
  "questions": [
    {{"question":"سؤال فارسی","options":["گزینه۱","گزینه۲","گزینه۳","گزینه۴"],"correct":0,"explanation":"توضیح کوتاه"}}
  ]
}}
حداقل ۴ سؤال چهارگزینه‌ای بساز.
متن کتاب:
{combined}"""

    raw = ask_ai(prompt)
    data = parse_json(raw)
    if not data or not isinstance(data, dict):
        data = {
            "title": title,
            "text": combined,
            "flowchart": {"nodes": [{"id":"root","label":title,"level":0}], "edges": []},
            "questions": []
        }
    data["title"] = title
    sessions.append(data)
    done.add(title)
    with open("assets/book_data.json", "w", encoding="utf-8") as f:
        json.dump({"sessions": sessions}, f, ensure_ascii=False, indent=2)
    time.sleep(2)

print("ALL DONE. Total sessions:", len(sessions), flush=True)
