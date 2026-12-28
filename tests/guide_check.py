"""Check the offline guide using an isolated, headless Chromium profile on Windows."""
from pathlib import Path
import os
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from guide import generate

QA = ROOT.parent / "Brotato-Modding/local/fieldkit/guide"
QA.mkdir(exist_ok=True, parents=True)
browser = next(f for f in (
    Path(os.getenv("ProgramFiles", "")) / "Google/Chrome/Application/chrome.exe",
    Path(os.getenv("ProgramFiles(x86)", "")) / "Microsoft/Edge/Application/msedge.exe"
) if f.exists())

SCRIPT = """<script>
function exercise(){
 const insist=(v,h)=>{if(!v)throw new Error(h)}
 const count=q=>document.querySelectorAll(q).length
 const tap=q=>document.querySelector(q).click()
 const focus=(id,k)=>tap('#'+id+' [data-key="'+k+'"]')
 const select=id=>tap('[data-page="'+id+'"]')
 const fit=()=>insist(document.documentElement.scrollWidth<=innerWidth, 'horizontal overflow in '+page)
 try{
  insist(count('#crew button')===6 && count('#all .match')===15,'roster and link catalog')
  insist(count('#effects .match')===3 && $('plan').textContent.includes('12'),'three-way build')
  fit()
  let seen=new Set()
  for(let primary of db.lanes){
   focus('crew',primary)
   focus('partners',primary)
   insist(!extra.length && $('effects').textContent.includes('专精'),'mastery')
   for(let k of db.lanes.filter(v=>v!==primary)){
    focus('partners',k)
    const pair=pairs.find(s=>s.split('_').includes(primary)&&s.split('_').includes(k))
    insist($('effects').textContent.includes(db.links[pair][0]),'pair '+pair)
    seen.add(pair)
    focus('partners',k)
   }
  }
  insist(seen.size===15,'15 unique links')
  focus('crew','rig')
  focus('partners','bloom')
  focus('partners','fuse')
  fit()
  select('chip')
  insist(count('#items .tile')===24,'chip catalog')
  for(let k of db.lanes){focus('lanes',k);insist(count('#items .tile')===4,'lane '+k)}
  fit()
  select('good')
  insist(count('#items .tile')===17,'goods')
  $('search').value='相位'
  $('search').dispatchEvent(new Event('input'))
  insist(count('#items .tile')===1 && $('items').textContent.includes('相位棱镜'),'search')
  fit()
  select('help')
  fit()
  select('pair')
  document.body.dataset.test='PASS'
 }catch(e){document.body.dataset.test='FAIL '+e.message}
 if(parent!==window)parent.postMessage(document.body.dataset.test+':'+innerWidth,'*')
}
window.addEventListener('load',exercise)
</script>"""


def chrome(page, width, height, out, dump=False):
    flags = [str(browser), "--headless", "--disable-background-networking", "--disable-sync",
             "--disable-extensions", "--no-first-run", "--no-default-browser-check",
             "--user-data-dir=" + str(QA / "chromium"), "--force-device-scale-factor=1",
             f"--window-size={width},{height}", "--hide-scrollbars",
             "--virtual-time-budget=2400", "--screenshot=" + str(QA / (out + ".png"))]
    if dump:
        flags.append("--dump-dom")
    flags.append(page)
    result = subprocess.run(flags, timeout=65, capture_output=True, creationflags=subprocess.CREATE_NO_WINDOW)
    if result.returncode:
        raise RuntimeError(result.stderr[-400:])
    if dump:
        attr = re.search(rb'data-test="([^"]+)"',result.stdout)
        assert attr and attr[1] == b"PASS", (attr[1] if attr else result.stderr[-250:])
    assert (QA / (out + ".png")).is_file()
    print(out, "PASS", flush=True)


doc = generate()
text = doc.read_text(encoding="utf-8")
assert not re.search(r"https?://",text)
assert text.count("data:image/png;base64,") == 47
tested = QA / "exercise.html"
tested.write_text(text.replace("</body>", SCRIPT + "</body>"), encoding="utf-8")
frame = QA / "frame.html"
frame.write_text("""<!doctype html><style>body{margin:0;background:#080c12}iframe{border:0;display:block;margin:auto}</style>
<body><script>window.onmessage=e=>document.body.dataset.test=e.data==='PASS:390'?'PASS':'FAIL '+e.data</script>
<iframe width="390" height="1850" src="exercise.html"></iframe>""", encoding="utf-8")
chrome(tested.as_uri(), 1440, 1040, "checks", True)
chrome(frame.as_uri(), 560, 1850, "mobile", True)
chrome(doc.as_uri(), 1440, 1040, "desktop")
chrome(doc.as_uri()+"#good", 1360, 1024, "goods")
