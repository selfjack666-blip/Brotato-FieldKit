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
  insist(count('#items .tile')===29,'goods')
  $('search').value='相位'
  $('search').dispatchEvent(new Event('input'))
  insist(count('#items .tile')===1 && $('items').textContent.includes('相位棱镜'),'search')
  fit()
  $('search').value='改写'
  $('search').dispatchEvent(new Event('input'))
  insist(count('#items .tile')===12,'rule count')
  select('arm')
  insist(count('#items .tile')===6,'six weapon families')
  for(let level=0;level<4;level++){
   focus('levels',level)
   insist(count('#items .level'+level)===6,'weapon tier '+level)
   for(const arm of db.entries.filter(e=>e.kind==='arm')){
    insist($('items').textContent.includes(arm.awaken[0]),'red effect '+arm.key)
   }
   fit()
  }
  select('pet')
  insist(count('#items .tile')===6 && $('items').textContent.includes('雷喉鸦'),'six companions')
  for(const pet of db.entries.filter(e=>e.kind==='pet'))
   insist($('items').textContent.includes(pet.assist[0]),'pet assist '+pet.key)
  for(const [keyword,pet] of [['三角炮阵','反甲虫'],['成熟幼苗','食腐根'],['引雷员','雷喉鸦'],['催债左轮','磁尾蛭']]){
   $('search').value=keyword
   $('search').dispatchEvent(new Event('input'))
   insist(count('#items .tile')===1 && $('items').textContent.includes(pet),'partner lookup '+keyword)
  }
  fit()
  select('calc')
  insist(count('#rules button')===12,'twelve toggles')
  for(let i=0;i<5;i++)focus('presets',i)
  fit()
  tap('#clear')
  $('in-armor').value=-3
  $('in-armor').dispatchEvent(new Event('input'))
  focus('rules','oath')
  insist($('out-percent_damage').textContent==='120%','paper crown')
  focus('rules','glass')
  insist($('out-percent_damage').textContent==='560%' && $('out-max_hp').textContent==='2','glass applied last')
  focus('rules','glass')
  insist($('out-percent_damage').textContent==='120%','undo')
  let ref={armor:-12,speed:-10,max_hp:72,harvesting:56,luck:119,crit_chance:11,engineering:19,elemental_damage:8,range:65,melee_damage:10,ranged_damage:0,percent_damage:10,attack_speed:-20,hp_regeneration:5,dodge:0}
  for(let row of ruleSet)for(let [k,n] of Object.entries(row.stats))ref[k.slice(5)]-=n
  const test=calculate(ref,new Set(ruleSet.map(e=>e.key)))
  for(let [k,n] of Object.entries({armor:-7,speed:-10,max_hp:20,hp_regeneration:10,crit_chance:130,engineering:23,elemental_damage:23,melee_damage:30,ranged_damage:30,range:0,percent_damage:1175,attack_speed:-20}))insist(test[k]===n,'match Godot '+k+' / '+test[k])
  fit()
  select('encore')
  insist(count('#finisher-crew button')===6,'six finishers')
  insist($('selected-move').textContent.includes(db.forms[hero].finisher[0]),'keep selected hero')
  for(let k of db.lanes){
   focus('finisher-crew',k)
   insist($('selected-move').textContent.includes(db.forms[k].finisher[0]),'finisher '+k)
   insist($('playbook').textContent.includes(name(rows[k].kit[0])),'weapon '+k)
   insist($('playbook').textContent.includes(rows[rows[k].kit[1]].assist[0]),'practice pet '+k)
   insist($('action-tip').textContent.length>20,'tactics '+k)
   fit()
  }
  insist(trainer.judge(0).scale===2 && !trainer.judge(3799).perfect,'early window')
  insist(trainer.judge(3800).perfect && trainer.judge(4999).perfect,'gold window')
  insist(!trainer.judge(5000).perfect && !trainer.judge(5000).left,'end of burst')
  for(const [ms,text] of [[900,'×1.82'],[3800,'完美压轴'],[5000,'自然结束']]){
   const first=performance.now()
   trainer.press(first)
   trainer.press(first+ms)
   insist($('summary').textContent.includes(text),'finish at '+ms)
   fit()
  }
  function r(opts={}){document.dispatchEvent(new KeyboardEvent('keydown',{key:'r',...opts}))}
  r({ctrlKey:true})
  insist($('fire').textContent.includes('再试'),'shortcut guard')
  r()
  r({repeat:true})
  insist($('fire').textContent.includes('释放'),'key repeat guard')
  focus('finisher-crew','arc')
  insist($('fire').textContent.includes('开始'),'switch cancels')
  tap('#fire')
  tap('#fire')
  insist($('summary').textContent.includes('提前收招'),'pointer')
  tap('#fire')
  select('help')
  r()
  select('encore')
  insist($('fire').textContent.includes('开始'),'offscreen controls')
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
assert text.count("data:image/png;base64,") == 71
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
chrome(doc.as_uri()+"#calc", 1360, 1120, "calc")
chrome(doc.as_uri()+"#arm", 1360, 1050, "arms")
chrome(doc.as_uri()+"#pet", 1360, 980, "pets")
chrome(doc.as_uri()+"#encore", 1360, 980, "encore")

# The optional recordings are intentionally local only.
viewer = ROOT/"local/playtest-310/index.html"
if viewer.exists():
    player = viewer.read_text(encoding="utf-8")
    assert not re.search(r"https?://",player)
    inject = """<script>
    function runPreview(){
     try{
      const assert=(val,title)=>{if(!val)throw new Error(title)}
      assert(roster.length===6 && list.children.length===6,'all chapters')
      assert(document.documentElement.scrollWidth<=innerWidth,'horizontal overflow')
      assert(!v.error && !!v.canPlayType('video/mp4'),'local video')
      for(let i=0;i<6;i++){
       list.children[i].click()
       v.pause()
       assert(Math.abs(v.currentTime-i*4.5)<0.12,'jump '+i)
       assert($('skill').textContent.includes(roster[i].move),'caption '+i)
       assert($('tip').textContent.includes(roster[i].assist),'tip '+i)
      }
      $('first').click()
      assert(first && v.src.endsWith('opening.mp4'),'switch to first wave')
      list.children[4].click()
      assert(!first && v.src.endsWith('reel.mp4') && active===4,'return to chapter')
      v.pause()
      document.body.dataset.test='PASS'
     }catch(err){document.body.dataset.test='FAIL '+err.message}
    }
    window.addEventListener('load',runPreview)
    </script>"""
    player_test = QA/"preview.html"
    player = player.replace('<meta charset="utf-8">','<meta charset="utf-8"><base href="'+viewer.parent.as_uri()+'/">',1)
    player_test.write_text(player.replace("</body>",inject+"</body>"), encoding="utf-8")
    chrome(player_test.as_uri(), 1360, 960, "preview_checks", True)
    chrome(viewer.as_uri(), 1360, 958, "preview")
