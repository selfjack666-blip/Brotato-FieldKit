"""Check the offline guide using an isolated, headless Chromium profile on Windows."""
from pathlib import Path
import os
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from guide import generate

QA = ROOT.parent / "Brotato-Modding/local/fieldkit/guide-340"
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
   const pick=rows[primary], first=pick.opener
   insist(rows[first].partner_weapon===pick.kit[0]&&rows[first].lane===primary,'signature item '+primary)
   insist($('opener').textContent.includes(name(first)),'first purchase '+primary)
   fit()
   tap('#opener')
   insist(page==='requests'&&$('request-item').textContent.includes(name(first))&&$('request-desc').textContent.includes(name(pick.kit[0])),'shop shortcut '+primary)
   fit()
   select('pair')
   const next=[...document.querySelectorAll('#hero .follow button')]
   insist(next.length===4,'follow-ups '+primary)
   for(const el of next){
    el.click()
    insist(page==='requests'&&document.activeElement.dataset.key===el.dataset.request&&$('request-item').textContent.includes(name(el.dataset.request)),'shortcut '+el.dataset.request)
    select('pair')
   }
   insist(hero===primary,'keep hero on return')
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
  insist(db.entries.length===101 && count('#items .tile')===59,'goods')
  for(const [group,n] of Object.entries({fresh:30,wild:18,gadget:6,buddy:6,classic:12,normal:17,all:59})){
   focus('kind',group)
   insist(count('#items .tile')===n,'filter '+group)
   fit()
  }
  $('search').value='相位'
  $('search').dispatchEvent(new Event('input'))
  insist(count('#items .tile')===1 && $('items').textContent.includes('相位棱镜'),'search')
  fit()
  $('search').value='改写'
  $('search').dispatchEvent(new Event('input'))
  insist(count('#items .tile')===42,'rule count')
  tap('[data-sample="lastgun"]')
  insist(page==='calc' && picked.size===1 && $('out-percent_damage').textContent==='1100%','single-item preview')
  $('condition-guns').value=2
  $('condition-guns').dispatchEvent(new Event('input',{bubbles:true}))
  insist($('out-percent_damage').textContent==='0%' && $('conditions-tip').textContent.includes('未生效'),'second weapon disables lone chamber')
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
  for(const pet of db.entries.filter(e=>e.kind==='pet')){
   insist($('items').textContent.includes(pet.assist[0]) && $('items').textContent.includes(name(pet.gear)),'pet assist and gear '+pet.key)
   const key='[data-attack="'+pet.key+'"]'
   tap(key)
   const pose=document.querySelector(key).closest('.tile').querySelector('.pet-frame')
   insist(pose.classList.contains('attack') && getComputedStyle(pose).animationName==='bite','16-frame animation '+pet.key)
  }
  for(const [keyword,pet] of [['三角炮阵','反甲虫'],['成熟幼苗','食腐根'],['引雷员','雷喉鸦'],['催债左轮','磁尾蛭']]){
   $('search').value=keyword
   $('search').dispatchEvent(new Event('input'))
   insist(count('#items .tile')===1 && $('items').textContent.includes(pet),'partner lookup '+keyword)
  }
  fit()
  select('calc')
  insist(count('#rules button')===54 && count('#raw input')===16,'54 toggles, 16 stats')
  for(let i=0;i<presets.length;i++){focus('presets',i);insist(!blockedReason(picked),'legal kit '+i);fit()}
  const byPreset=[
   [0,{luck:4900,max_hp:22,armor:-10,crit_chance:'145%',percent_damage:'135%'}],
   [1,{max_hp:1,percent_damage:'2050%',attack_speed:'85%'}],
   [2,{melee_damage:55,ranged_damage:55,engineering:1728,elemental_damage:55}],
   [3,{percent_damage:'72800%'}],
   [4,{percent_damage:'7000%',armor:-12}],
   [6,{harvesting:420,max_hp:1630,percent_damage:'400%'}]
  ]
  for(const [i,expected] of byPreset){
   focus('presets',i)
   for(const [key,val] of Object.entries(expected))
    insist($('out-'+key).textContent===String(val),'preset '+i+' '+key+' got '+$('out-'+key).textContent)
  }
  tap('#clear')
  focus('rules','martyr')
  insist(document.querySelector('#rules [data-key="glass"]').disabled,'one life conflicts with glass')
  toggleRule('glass')
  insist(!picked.has('glass'),'cannot bypass mutual exclusion')
  focus('rules','snakeeyes')
  insist(picked.size===2 && $('conditions-tip').textContent.includes('2/2'),'stake count')
  focus('rules','yeast')
  insist(!picked.has('yeast') && count('#rules button:disabled')===18,'only two stakes')
  focus('groups','normal')
  focus('rules','ruler')
  insist(picked.has('ruler') && $('why').textContent.includes('蜂巢铳'),'normal item and partner after cap')
  focus('presets',8)
  insist($('total').textContent.includes('冲刺次数7') && $('conditions-tip').textContent.includes('2.4'),'gadget interactions')
  focus('groups','classic')
  insist(count('#rules button:not([hidden])')===12,'classic filters')
  focus('chosen','rollers')
  insist(!picked.has('rollers') && $('total').textContent.includes('冲刺次数5'),'remove from chosen')
  fit()
  tap('#clear')
  $('in-armor').value=-3
  $('in-armor').dispatchEvent(new Event('input',{bubbles:true}))
  focus('rules','oath')
  insist($('out-percent_damage').textContent==='120%','paper crown')
  focus('rules','glass')
  insist($('out-percent_damage').textContent==='320%' && $('out-max_hp').textContent==='2','glass applied last')
  focus('rules','glass')
  insist($('out-percent_damage').textContent==='120%','undo')
  let ref={armor:-12,speed:-10,max_hp:72,harvesting:56,luck:119,crit_chance:11,engineering:19,elemental_damage:8,range:65,melee_damage:10,ranged_damage:0,percent_damage:10,attack_speed:-20,hp_regeneration:5,dodge:0}
  const classic=ruleSet.filter(r=>groupOf(r)==='classic')
  for(let row of classic)for(let [k,n] of Object.entries(row.stats))ref[k.slice(5)]-=n
  const test=calculate(ref,new Set(classic.map(e=>e.key)))
  for(let [k,n] of Object.entries({armor:-17,speed:-10,max_hp:20,hp_regeneration:10,crit_chance:130,engineering:23,elemental_damage:23,melee_damage:30,ranged_damage:30,range:0,percent_damage:545,attack_speed:-20}))insist(test[k]===n,'match Godot '+k+' / '+test[k])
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
  tap('#long-burst')
  tap('#egg')
  insist(!trainer.judge(5599).perfect && trainer.judge(5600).perfect && trainer.judge(7999).perfect && !trainer.judge(8000).left,'8 second overdrive')
  const pad={mapping:'standard',index:1,axes:[0],buttons:Array.from({length:16},()=>({pressed:false}))}
  const when=performance.now()
  trainer.readPad(pad,when)
  pad.axes[0]=0.88
  trainer.readPad(pad,when)
  trainer.readPad(pad,when)
  insist($('selected-move').textContent.includes(db.forms.arc.finisher[0]),'pad changes lane once')
  pad.axes[0]=0
  pad.buttons[7].pressed=true
  trainer.readPad(pad,when)
  trainer.readPad(pad,when+1600)
  pad.buttons[7].pressed=false
  trainer.readPad(pad,when+5400)
  pad.buttons[11].pressed=true
  trainer.readPad(pad,when+5700)
  insist($('summary').textContent.includes('完美压轴') && $('summary').textContent.includes('2 金芯'),'controller edge and double core')
  const button=(id,on,ms=0)=>{pad.buttons[id].pressed=on;trainer.readPad(pad,when+ms)}
  button(11,false)
  button(4,true)
  button(3,true)
  button(3,false)
  button(4,false)
  button(7,true)
  button(7,false)
  insist($('fire').textContent.includes('RS / LB')&&$('fire').textContent.includes('开始'),'switch layout with LB down')
  button(4,true)
  button(11,true,100)
  button(4,false,200)
  button(11,false,300)
  button(4,true,6000)
  insist($('summary').textContent.includes('完美压轴'),'alternative LB / RS shared edge')
  button(4,false)
  button(2,true)
  button(2,true)
  button(2,false)
  button(0,true)
  button(0,false)
  insist($('long-burst').getAttribute('aria-pressed')==='false'&&$('egg').getAttribute('aria-pressed')==='false','practice equipment')
  trainer.readPad(null)
  button(11,true)
  insist($('fire').textContent.includes('开始'),'ignore held input on reconnect')
  trainer.readPad(null)
  tap('#pad-layout')
  insist($('fire').textContent.startsWith('R　'),'keyboard restored')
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
  select('pad')
  insist(count('#pad-face button')===16,'standard layout')
  const testPad={connected:true,index:1,mapping:'standard',axes:[.35,.4,0,-.6],
                 buttons:Array.from({length:16},()=>({pressed:false,value:0}))}
  for(const [family,names] of [['0',['A','X','RT']],['1',['X','□','R2']],['2',['B','Y','ZR']]]){
   focus('pad-family',family)
   insist(['A','X','RT'].every((id,i)=>controller.key(id)===names[i]),'button style '+family)
   for(const layout of [0,1]){
    focus('pad-mode',layout)
    for(let mode=0;mode<5;mode++){
     focus('pad-scene',mode)
     for(const b of document.querySelectorAll('#pad-keys button')){
      b.click()
      insist(b.classList.contains('selected')&&$('pad-tip').textContent.length>5&&!$('pad-tip').textContent.includes('{'),'action description')
     }
     if(mode===0){
      tap('#pad-face [data-pad="RT"]')
      insist($('pad-key').textContent.includes(layout?'冲刺':'压轴'),'RT binding')
     }
     fit()
    }
   }
  }
  focus('pad-scene',0)
  testPad.buttons[7].value=.96
  controller.update(testPad)
  insist($('pad-analog').textContent.includes('60%')&&$('pull-right').textContent.includes('96%'),'controller meters')
  insist(count('#pad .live')===2&&$('pad-key').textContent.includes('ZR'),'trigger lights')
  testPad.buttons[7].value=.4
  controller.update(testPad)
  insist(count('#pad .live')===2,'trigger release hysteresis')
  controller.update(null)
  insist(!count('#pad .live')&&$('pull-right').textContent.endsWith('0%'),'controller release')
  select('encore')
  trainer.readPad(testPad)
  insist($('fire').textContent.includes('RS / L')&&$('practice-input').textContent.includes('Y 沙漏'),'layout and labels carry into practice')
  trainer.readPad(null)
  select('pad')
  focus('pad-family',0)
  focus('pad-mode',0)
  focus('pad-scene',1)
  tap('#pad-face [data-pad="RS"]')
  insist($('pad-key').textContent.includes('点播'),'RS in native shop')
  select('good')
  tap('[data-request="snakeeyes"]')
  insist(page==='requests'&&count('#request-grid button')===60 && count('#request-grid button:not([hidden])')===30,'60 requests, two pages')
  const forecast=stat=>[...document.querySelectorAll('#request-values [data-stat="'+stat+'"] td')].slice(1).map(t=>t.textContent).join('/')
  insist(forecast('luck')==='43/2500/4900'&&forecast('percent_damage')==='0%/0%/135%','demo figures match the engine')
  const arrow=key=>document.dispatchEvent(new KeyboardEvent('keydown',{key}))
  arrow('e')
  insist($('request-item').textContent.includes(name('ticket')),'jump to combo')
  arrow('q')
  arrow('ArrowUp')
  insist($('request-item').textContent.includes(name('scrapyard')),'return and navigate by row')
  focus('request-pages',1)
  insist($('request-item').textContent.includes(name('ruler')) && $('request-desc').textContent.includes('蜂巢铳'),'page switch keeps position and weapon tip')
  focus('request-pages',0)
  arrow('ArrowUp')
  insist($('request-item').textContent.includes(name('ratchet')),'top wraps to last row on page two')
  for(const k of db.requests.grid){
   focus('request-grid',k)
   const other=db.requests.pairs[k]
   insist(count('#request-grid button:not([hidden])')===30 && !document.querySelector('#request-grid [data-key="'+k+'"]').hidden,'active page '+k)
   insist(!$('request-apply').disabled,'legal partner '+k)
   insist($('request-item').textContent.includes(name(k)) && $('request-pair').textContent.includes(name(other)),'request detail '+k)
   insist(count('#request-grid .matched')===1&&document.querySelector('#request-grid .matched').dataset.key===other,'match '+k)
   fit()
  }
  focus('request-grid','snakeeyes')
  tap('#request-apply')
  insist(page==='calc'&&picked.size===2&&$('out-percent_damage').textContent==='135%','carry demo into calculator')
  select('requests')
  insist(count('#request-values [data-stat]')===0,'do not apply a unique twice')
  select('pet')
  tap('[data-request="volt"]')
  tap('#request-apply')
  insist(picked.size===4&&picked.has('volt')&&picked.has('thunderbill')&&$('in-luck').value==='43','preserve custom input and add pet gear')
  select('requests')
  focus('request-grid','circus')
  insist($('request-apply').disabled && $('request-apply').textContent.includes('2 格'),'pair builder obeys two stakes')
  tap('#request-apply')
  insist(page==='requests'&&!picked.has('circus'),'blocked request stays put')
  select('calc')
  focus('chosen','ticket')
  select('requests')
  insist(!$('request-apply').disabled,'free a slot to add circus')
  const petPreview=forecast('percent_damage').split('/').at(-1)
  tap('#request-apply')
  insist($('out-percent_damage').textContent===petPreview&&picked.size===4&&petPreview==='700%','pet affects circus once')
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
assert text.count("data:image/png;base64,") == 107
tested = QA / "exercise.html"
tested.write_text(text.replace("</body>", SCRIPT + "</body>"), encoding="utf-8")
frame = QA / "frame.html"
frame.write_text("""<!doctype html><style>body{margin:0;background:#080c12}iframe{border:0;display:block;margin:auto}</style>
<body><script>window.onmessage=e=>document.body.dataset.test=e.data==='PASS:390'?'PASS':'FAIL '+e.data</script>
<iframe width="390" height="1850" src="exercise.html"></iframe>""", encoding="utf-8")
chrome(tested.as_uri(), 1440, 1040, "checks", True)
chrome(frame.as_uri(), 560, 1850, "mobile", True)
chrome(doc.as_uri(), 1440, 1040, "desktop")
chrome(doc.as_uri()+"#requests", 1360, 960, "requests")
request_phone = QA/"requests_phone.html"
request_phone.write_text(frame.read_text(encoding="utf-8").replace("exercise.html",doc.as_uri()+"#requests"),encoding="utf-8")
chrome(request_phone.as_uri(), 560, 1850, "requests_phone")
chrome(doc.as_uri()+"#good", 1360, 1024, "goods")
chrome(doc.as_uri()+"#calc", 1360, 1120, "calc")
chrome(doc.as_uri()+"#arm", 1360, 1050, "arms")
chrome(doc.as_uri()+"#pet", 1360, 980, "pets")
chrome(doc.as_uri()+"#encore", 1360, 980, "encore")
chrome(doc.as_uri()+"#help", 1360, 980, "pad_help")
chrome(doc.as_uri()+"#pad", 1360, 960, "pad_map")

# The optional recordings are intentionally local only.
viewer = ROOT/"local/playtest-330/index.html"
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
      assert(mode==='orders' && active===0 && !v.error,'shop first')
      $('attack').click()
      for(let i=0;i<6;i++){
       list.children[i].click()
       v.pause()
       assert(mode==='attacks' && Math.abs(v.currentTime-i*4.5)<0.12,'pet jump '+i)
       assert($('skill').textContent.includes(roster[i].gear) && $('tip').textContent.includes(roster[i].effect),'gear '+i)
      }
      $('demo').click()
      for(let i=0;i<6;i++){
       list.children[i].click()
       v.pause()
       assert(Math.abs(v.currentTime-i*4.5)<0.12,'jump '+i)
       assert($('skill').textContent.includes(roster[i].move),'caption '+i)
       assert($('tip').textContent.includes(roster[i].assist),'tip '+i)
      }
      $('first').click()
      assert(mode==='opening' && v.src.endsWith('opening.mp4'),'switch to first wave')
      list.children[4].click()
      assert(mode==='reel' && v.src.endsWith('reel.mp4') && active===4,'return to chapter')
      $('attack').click()
      assert(mode==='attacks' && v.src.endsWith('attacks.mp4') && active===0,'switch back to pets')
      $('shop').click()
      assert(mode==='orders' && v.src.endsWith('orders.mp4') && list.children.length===6,'shop introduction')
      for(let i=0;i<orders.length;i++){
       list.children[i].click()
       v.pause()
       assert(Math.abs(v.currentTime-orders[i].time)<.12&&$('tip').textContent===orders[i].tip,'order step '+i)
       assert(document.documentElement.scrollWidth<=innerWidth,'order width '+i)
      }
      $('first').click()
      list.children[2].click()
      assert(mode==='orders'&&active===2,'return to purchase step')
      v.pause()
      document.body.dataset.test='PASS'
     }catch(err){document.body.dataset.test='FAIL '+err.message}
     if(parent!==window)parent.postMessage(document.body.dataset.test+':'+innerWidth,'*')
    }
    window.addEventListener('load',runPreview)
    </script>"""
    player_test = QA/"preview.html"
    player = player.replace('<meta charset="utf-8">','<meta charset="utf-8"><base href="'+viewer.parent.as_uri()+'/">',1)
    player_test.write_text(player.replace("</body>",inject+"</body>"), encoding="utf-8")
    chrome(player_test.as_uri(), 1360, 960, "preview_checks", True)
    phone = QA/"preview_phone.html"
    phone.write_text(frame.read_text(encoding="utf-8").replace("exercise.html","preview.html"),encoding="utf-8")
    chrome(phone.as_uri(), 560, 1850, "preview_mobile", True)
    chrome(viewer.as_uri(), 1360, 958, "preview")
    chrome(viewer.as_uri()+"#attacks", 1360, 958, "pet_preview")
