// A side-by-side numeric preview of drive/stat_rules.gd. Inputs are the
// values before purchase. The item bonus column is always applied first.
const ruleSet=db.entries.filter(row=>row.drive)
const statKeys=['percent_damage','max_hp','armor','attack_speed','speed','luck','crit_chance','harvesting','hp_regeneration','engineering','elemental_damage','melee_damage','ranged_damage','range','dodge']
const presets=[
 ['纸甲赌命',['oath','ticket','glass'],{armor:-3,max_hp:80,luck:82,crit_chance:8}],
 ['闪电连射',['flywheel','axle'],{speed:32,attack_speed:8,dodge:23,elemental_damage:16}],
 ['负速铁拳',['anchor','mirror'],{speed:-20,armor:6,melee_damage:18,ranged_damage:13}],
 ['双修炮台',['twin','idle'],{engineering:23,elemental_damage:18,attack_speed:-10}],
 ['极限收割',['rings','tape','fold'],{harvesting:100,range:160,max_hp:30,hp_regeneration:7}]
]
let picked=new Set()
function calculate(baseline,selected){
 const n={...baseline},has=k=>selected.has(k)
 const pos=n=>Math.max(0,n)
 const half=n=>Math.floor(n/2)
 for(const key of selected)
  for(const [stat,value] of Object.entries(rows[key].stats))
   n[stat.slice(5)]+=value
 if(has('flywheel')&&n.speed>0){
  n.attack_speed+=Math.floor(3*n.speed)
  n.speed=half(n.speed)
 }
 if(has('anchor'))n.armor+=half(pos(-n.speed))
 if(has('rings')){
  n.max_hp+=half(pos(n.harvesting))
  n.hp_regeneration+=Math.floor(pos(n.harvesting)/10)
 }
 if(has('twin')){
  const hi=Math.max(n.elemental_damage,n.engineering)
  const lo=Math.min(n.elemental_damage,n.engineering)
  n.engineering=n.elemental_damage=hi+half(pos(lo))
 }
 if(has('fold')){
  const add=Math.floor(pos(n.range)/5)
  n.melee_damage+=add
  n.ranged_damage+=add
  n.range=Math.min(0,n.range)
 }
 if(has('mirror'))n.melee_damage=n.ranged_damage=Math.floor(.85*(pos(n.melee_damage)+pos(n.ranged_damage)))
 if(has('ticket')){
  n.crit_chance+=pos(n.luck)
  n.percent_damage+=3*pos(n.crit_chance-100)
 }
 if(has('oath'))n.percent_damage+=15*pos(-n.armor)
 if(has('idle'))n.percent_damage+=6*pos(-n.attack_speed)
 if(has('glass')){
  n.max_hp=Math.max(1,Math.floor(n.max_hp/5))
  n.percent_damage=(100+n.percent_damage)*3-100
 }
 return n
}
function displayTotals(){
 const base=Object.fromEntries(statKeys.map(k=>[k,Math.trunc(Number($('in-'+k).value)||0)]))
 const stats=calculate(base,picked)
 for(const k of statKeys){
  const diff=stats[k]-base[k],suffix=db.percents.includes('stat_'+k)?'%':''
  $('out-'+k).textContent=stats[k]+suffix
  $('diff-'+k).textContent=diff===0?'—':(diff>0?'+':'')+diff+suffix
  $('diff-'+k).className=diff===0?'delta':diff>0?'up':'down'
 }
 const capacity=2+(picked.has('axle')?Math.min(3,Math.floor(Math.max(0,stats.dodge)/10)):0)
 const summary=[['伤害倍率','×'+(1+stats.percent_damage/100).toFixed(2)],['最大生命',stats.max_hp],['冲刺次数',capacity]]
 $('total').innerHTML=summary.map(([label,value])=>'<div><small>'+label+'</small><b>'+value+'</b></div>').join('')
}
function drawSelection(){
 for(const b of $('rules').querySelectorAll('button'))b.setAttribute('aria-pressed',picked.has(b.dataset.key))
 $('why').innerHTML=Array.from(picked).map(k=>'<p><b>'+name(k)+'</b>'+rows[k].detail[0]+'。'+rows[k].labels[0].join('，')+'</p>').join('')||'<p>选择一件道具，或从上方挑一套配装开始。</p>'
 displayTotals()
}
function highlight(i){
 for(const b of $('presets').querySelectorAll('button'))b.setAttribute('aria-pressed',b.dataset.key===String(i))
}
function loadPreset(i){
 const [,keys,initial]=presets[i]||['',[],{}]
 picked=new Set(keys)
 for(const k of statKeys)$('in-'+k).value=initial[k]??(k==='max_hp'?10:0)
 highlight(i)
 drawSelection()
}
$('presets').innerHTML=presets.map(([title],i)=>btn(i,title,false)).join('')
$('rules').innerHTML=ruleSet.map(row=>'<button data-key="'+row.key+'" title="'+row.detail[0]+'" style="--accent:'+hues[row.lane]+'">'+img(row.key)+name(row.key)+'</button>').join('')
$('raw').innerHTML=statKeys.map(k=>{
 const caption=db.statNames['stat_'+k]+(db.percents.includes('stat_'+k)?' %':'')
 return '<div class="row"><label for="in-'+k+'">'+caption+'</label><input type="number" inputmode="numeric" step="1" id="in-'+k+'"><b id="out-'+k+'"></b><span id="diff-'+k+'"></span></div>'
}).join('')
byKey('rules',k=>{
 if(picked.has(k))picked.delete(k)
 else picked.add(k)
 highlight(-1)
 drawSelection()
})
byKey('presets',i=>loadPreset(Number(i)))
$('raw').addEventListener('input',()=>{highlight(-1);displayTotals()})
$('clear').addEventListener('click',()=>loadPreset(-1))
loadPreset(0)
