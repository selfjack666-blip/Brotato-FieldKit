// Inputs are primary stats before buying any highlighted items. This order
// matches fieldkit_resolve in the game. No stage feeds its result back in.
const ruleSet=db.entries.filter(row=>row.kind==='good'&&db.requests.grid.includes(row.key))
const riskCount=keys=>[...new Set(keys)].filter(k=>rows[k].risk).length
function blockedReason(keys){
 const set=new Set(keys)
 for(const k of set)if(rows[k].conflict&&set.has(rows[k].conflict))return name(k)+' 与 '+name(rows[k].conflict)+' 只能选一件'
 return riskCount(set)>2?'极限道具已占满 2 格，先移除一件':''
}
const statKeys=['percent_damage','max_hp','armor','attack_speed','speed','luck','crit_chance','harvesting','hp_regeneration','lifesteal','engineering','elemental_damage','melee_damage','ranged_damage','range','dodge']
const conditions=[
 ['wave','当前波次',1,1,999],['guns','武器总数',1,0,99],['reds','其中红武',0,0,6],
 ['pets','宠物只数',0,0,99],['lanes','强化流派数',0,0,6],['whites','原有白道具',0,0,999]
]
const presets=[
 ['幸运平方',['snakeeyes','ticket'],{luck:43,max_hp:44},{wave:16}],
 ['一命通关',['yeast','martyr'],{max_hp:40,attack_speed:85},{wave:8}],
 ['四系通吃',['abacus','twin','busbar'],{engineering:21,elemental_damage:4},{wave:16,guns:6}],
 ['六把红武',['giantstar'],{},{wave:20,guns:6,reds:6}],
 ['怪物军团',['circus','disco'],{},{wave:16,guns:3,pets:6,lanes:3}],
 ['血肉磨牙',['bunker','dentures'],{max_hp:300,lifesteal:2,armor:2},{wave:12}],
 ['垃圾暴富',['scrapyard','yeast','rings'],{harvesting:5,max_hp:42},{wave:20,whites:17}],
 ['负债超频',['invoice','reverse','anchor','flywheel'],{speed:-24,melee_damage:-3,engineering:-8,range:-60},{wave:14}],
 ['完美压轴',['sundial','doublecore','rollers','axle','backtrack'],{dodge:30},{wave:9}],
 ['纸甲赌命',['oath','ticket','glass'],{armor:-3,max_hp:80,luck:82,crit_chance:8}],
 ['闪电连射',['flywheel','axle'],{speed:32,attack_speed:8,dodge:23,elemental_damage:16}],
 ['负速铁拳',['anchor','mirror'],{speed:-20,armor:6,melee_damage:18,ranged_damage:13}],
 ['双修炮台',['twin','idle'],{engineering:23,elemental_damage:18,attack_speed:-10}],
 ['极限收割',['rings','tape','fold'],{harvesting:100,range:160,max_hp:30,hp_regeneration:7}]
]
let picked=new Set(),ruleTab='wild'
function calculate(baseline,selected,context={}){
 const n=Object.fromEntries(statKeys.map(k=>[k,baseline[k]??0])),has=k=>selected.has(k)
 const pos=x=>Math.max(0,x),floor=Math.floor
 const grow=(x,f,limit)=>x>0?Math.max(x,Math.min(limit,floor(x*f))):x
 const count=Object.fromEntries(conditions.map(([k,,d,lo,hi])=>[k,Math.max(lo,Math.min(hi,Math.trunc(context[k]??d)))]))
 for(const key of selected){
  if(rows[key].tier===0)count.whites++
  if(rows[key].kind==='pet')count.pets++
  for(const [stat,value] of Object.entries(rows[key].stats))n[stat.slice(5)]+=value
 }
 const raw={...n}
 const pass=(key,cap)=>n[key]<=raw[key]?n[key]:raw[key]+Math.min(cap,floor((n[key]-raw[key])/10))
 const rawDamage=n.percent_damage
 let multi=1
 if(has('invoice'))multi+=(2**Math.min(5,statKeys.filter(k=>n[k]<0).length))-1
 if(has('circus'))multi+=(2**Math.min(6,count.pets))-1
 if(has('disco'))multi+=(2**count.lanes)-1
 if(has('giantstar'))multi+=(3**Math.min(count.reds,count.guns))-1
 if(has('scrapyard')){
  const add=Math.min(50,count.whites)**2
  n.harvesting+=add
  n.percent_damage+=add
 }
 if(has('snakeeyes'))n.luck=grow(n.luck,n.luck,9999)
 if(has('anchor'))n.armor+=floor(pos(-n.speed)/2)
 if(has('reverse')&&n.speed<0){
  n.speed=-n.speed
  n.attack_speed+=floor(n.speed*5)
 }
 if(has('flywheel')&&n.speed>0){
  n.attack_speed+=floor(3*n.speed)
  n.speed=floor(n.speed/2)
 }
 if(has('lastgun')&&count.guns===1){n.attack_speed+=300;multi+=(12)-1}
 if(has('spool'))n.attack_speed=Math.max(n.attack_speed,Math.min(3000,n.attack_speed+pos(raw.attack_speed)*(Math.min(count.wave,20)-1)))
 if(has('rings')){
  const harvest=pos(pass('harvesting',60))
  n.max_hp+=floor(harvest/2)
  n.hp_regeneration+=floor(harvest/10)
 }
 if(has('marrow')){
  n.hp_regeneration+=floor(10*pos(n.lifesteal))
  n.max_hp+=floor(2*pos(n.hp_regeneration))
 }
 if(has('yeast'))n.max_hp=Math.max(n.max_hp,Math.min(99999,n.max_hp+pos(raw.max_hp)*(2**Math.min(5,floor(count.wave/4))-1)))
 if(has('bunker'))n.armor+=Math.min(999,3*floor(pos(pass('max_hp',40))/25))
 if(has('abacus'))n.engineering=grow(n.engineering,2**Math.min(6,count.guns),9999)
 if(has('twin')){
  const eng=pass('engineering',24)
  const hi=Math.max(n.elemental_damage,eng)
  const lo=Math.min(n.elemental_damage,eng)
  n.elemental_damage=hi+floor(pos(lo)/2)
  n.engineering=Math.max(n.engineering,n.elemental_damage)
 }
 if(has('scope'))n.ranged_damage=grow(n.ranged_damage,2**Math.min(6,floor(pos(n.range)/100)),9999)
 if(has('dentures')&&n.armor>0){
  n.melee_damage+=Math.min(9999,floor(pos(pass('armor',8))**2))
  n.armor=0
 }
 if(has('fold')){
  const add=floor(pos(n.range)/5)
  n.melee_damage+=add
  n.ranged_damage+=add
  n.range=Math.min(0,n.range)
 }
 if(has('mirror')){
  const left=has('dentures')?pass('melee_damage',24):n.melee_damage
  const right=has('scope')?pass('ranged_damage',24):n.ranged_damage
  const mix=floor(.85*(pos(left)+pos(right)))
  n.melee_damage=has('dentures')?Math.max(mix,n.melee_damage):mix
  n.ranged_damage=has('scope')?Math.max(mix,n.ranged_damage):mix
 }
 if(has('busbar')){
  const hi=Math.max(pass('engineering',24),n.elemental_damage,pass('melee_damage',24),pass('ranged_damage',24))
  for(const k of ['engineering','elemental_damage','melee_damage','ranged_damage'])n[k]=Math.max(n[k],hi)
 }
 if(has('insurance')){
  n.crit_chance+=2*pos(n.dodge)
  n.percent_damage+=20*pos(n.dodge-60)
 }
 if(has('ticket')){
  const luck=pos(pass('luck',75))
  n.percent_damage+=3*pos(pass('crit_chance',30)+luck-100)
  n.crit_chance+=luck
 }
 if(has('oath'))n.percent_damage+=15*pos(-n.armor)
 if(has('idle'))n.percent_damage+=6*pos(-n.attack_speed)
 if(has('martyr')){
  n.percent_damage+=25*pos(pass('max_hp',40)-1)
  n.max_hp=1
 }
 if(has('glass')){
  n.max_hp=Math.max(1,floor(n.max_hp/5))
  multi+=(3)-1
 }
 n.percent_damage+=(100+rawDamage)*(multi-1)
 if(n.percent_damage>99999&&(multi>3||['martyr','invoice','circus','snakeeyes','scrapyard','disco','giantstar','insurance'].some(has)))
  n.percent_damage=Math.max(99999,rawDamage)
 if(has('snakeeyes'))n.max_hp=Math.max(1,floor(n.max_hp/2))
 if(has('ticket'))n.armor-=10
 const slows=[has('yeast')?30:0,has('scrapyard')?25:0,has('bunker')?25:0,has('disco')?5*Math.min(6,count.lanes):0]
 slows.sort((a,b)=>b-a)
 n.speed-=slows[0]+slows[1]
 if(has('spool'))n.range-=150
 if(has('abacus')&&n.attack_speed>0)n.attack_speed=floor(n.attack_speed/2)
 if(has('circus'))n.armor-=2*Math.min(6,count.pets)
 if(has('scope'))n.attack_speed-=40
 if(has('lastgun'))n.armor-=6
 if(has('invoice'))n.hp_regeneration=Math.min(0,n.hp_regeneration)
 if(has('busbar'))n.dodge-=30
 if(has('marrow'))n.lifesteal=Math.min(0,n.lifesteal)
 if(has('insurance'))n.armor-=8
 if(has('reverse'))n.range-=100
 return n
}
function displayTotals(){
 const read=id=>Math.trunc(Number($(id).value)||0)
 const base=Object.fromEntries(statKeys.map(k=>[k,read('in-'+k)]))
 const context=Object.fromEntries(conditions.map(([k])=>[k,read('condition-'+k)]))
 const red=$('condition-reds')
 red.max=Math.min(6,Math.max(0,context.guns))
 if(context.reds>Number(red.max))red.value=red.max
 const stats=calculate(base,picked,context)
 for(const k of statKeys){
  const diff=stats[k]-base[k],suffix=db.percents.includes('stat_'+k)?'%':''
  $('out-'+k).textContent=stats[k]+suffix
  $('diff-'+k).textContent=diff===0?'—':(diff>0?'+':'')+diff+suffix
  $('diff-'+k).className=diff===0?'delta':diff>0?'up':'down'
 }
 const capacity=(picked.has('rollers')?4:2)+(picked.has('axle')?Math.min(3,Math.floor(Math.max(0,stats.dodge)/10)):0)
 const summary=[['伤害倍率','×'+(1+stats.percent_damage/100).toFixed(2)],['最大生命',stats.max_hp],['冲刺次数',capacity]]
 $('total').innerHTML=summary.map(([label,value])=>'<div><small>'+label+'</small><b>'+value+'</b></div>').join('')
 const notes=['极限道具 '+riskCount(picked)+'/2']
 if([...picked].filter(k=>rows[k].risk).length===2)notes.push('同类伤害倍率只相加，转换收益传给下一件时只计一成并有上限')
 if([...picked].some(k=>rows[k].kind==='pet'))notes.push('点播带入的宠物已自动计数，宠物只数请填购买前的数量')
 if(picked.has('martyr'))notes.push('仅剩 1 点生命')
 if(picked.has('lastgun')&&context.guns!==1)notes.push('独狼弹膛未生效，需要恰好 1 把武器')
 if(picked.has('disco')&&context.lanes>5&&context.wave<21)notes.push('正常获得第六系强化需要无尽模式')
 if(picked.has('sundial'))notes.push('超频 8 秒，完美窗口 2.4 秒')
 if(picked.has('doublecore'))notes.push('完美压轴返还 2 金芯，回溯冷却减少 4 秒')
 if(stats.percent_damage===99999)notes.push('本组合已达到伤害加成上限')
 if(stats.dodge>60)notes.push('闪避按面板原值试算，实际闪避仍受角色上限约束')
 $('conditions-tip').textContent=notes.join(' · ')
}
function drawSelection(){
 for(const b of $('rules').querySelectorAll('button')){
  const k=b.dataset.key,row=rows[k],reason=picked.has(k)?'':blockedReason([...picked,k])
  b.setAttribute('aria-pressed',picked.has(k))
  b.disabled=Boolean(reason)
  b.title=reason||[row.detail[0],extraNote(row)].filter(Boolean).join(' · ')
  b.hidden=ruleTab!=='all'&&groupOf(rows[b.dataset.key])!==ruleTab
 }
 $('groups').innerHTML=Object.entries(groupTitles).map(([k,title])=>btn(k,title,ruleTab===k)).join('')
 $('chosen').innerHTML=Array.from(picked).map(k=>btn(k,name(k)+' ×',true)).join('')
 $('why').innerHTML=Array.from(picked).map(k=>'<p><b>'+name(k)+'</b>'+[rows[k].detail[0],extraNote(rows[k]),rows[k].labels[0].join('，')].filter(Boolean).join(' · ')+'</p>').join('')||'<p>选择一件道具，或从上方挑一套配装开始。</p>'
 displayTotals()
}
function highlight(i){
 for(const b of $('presets').querySelectorAll('button'))b.setAttribute('aria-pressed',b.dataset.key===String(i))
}
function loadPreset(i){
 const [,keys,initial,context={}]=presets[i]||['',[],{}]
 picked=new Set(keys)
 ruleTab=keys.length?groupOf(rows[keys[0]]):'wild'
 for(const k of statKeys)$('in-'+k).value=initial[k]??(k==='max_hp'?10:0)
 for(const [k,,d] of conditions)$('condition-'+k).value=context[k]??d
 highlight(i)
 drawSelection()
}
$('presets').innerHTML=presets.map(([title],i)=>btn(i,title,false)).join('')
$('rules').innerHTML=ruleSet.map(row=>'<button data-key="'+row.key+'" title="'+row.detail[0]+'" style="--accent:'+hues[row.lane]+'">'+img(row.key)+name(row.key)+(row.risk?' <small>极限</small>':'')+'</button>').join('')
$('conditions').innerHTML=conditions.map(([k,label,d,lo,hi])=>'<label>'+label+'<input id="condition-'+k+'" type="number" min="'+lo+'" max="'+hi+'" value="'+d+'" inputmode="numeric"></label>').join('')
$('raw').innerHTML=statKeys.map(k=>{
 const caption=db.statNames['stat_'+k]+(db.percents.includes('stat_'+k)?' %':'')
 return '<div class="row"><label for="in-'+k+'">'+caption+'</label><input type="number" inputmode="numeric" step="1" id="in-'+k+'"><b id="out-'+k+'"></b><span id="diff-'+k+'"></span></div>'
}).join('')
function toggleRule(k){
 if(picked.has(k))picked.delete(k)
 else if(!blockedReason([...picked,k]))picked.add(k)
 else return
 highlight(-1)
 drawSelection()
}
byKey('rules',toggleRule)
byKey('presets',i=>loadPreset(Number(i)))
byKey('chosen',toggleRule)
byKey('groups',k=>{ruleTab=k;drawSelection();document.querySelector('#groups [data-key="'+k+'"]').focus({preventScroll:true})})
for(const id of ['raw','conditions'])$(id).addEventListener('input',()=>{highlight(-1);displayTotals()})
$('conditions').addEventListener('change',e=>{
 const el=e.target
 el.value=Math.max(Number(el.min),Math.min(Number(el.max),Math.trunc(Number(el.value)||0)))
 displayTotals()
})
$('clear').addEventListener('click',()=>loadPreset(-1))
loadPreset(0)
