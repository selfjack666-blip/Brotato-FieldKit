// This page only projects the local calculator. It has no game or Steam access.
const requests=(()=>{
 const {grid,pairs:partners}=db.requests
 const categories={0:['极限',3],18:['转化',2],30:['战术',2],42:['技能',1],48:['宠物',1],54:['装备',1]}
 const pageSize=30,pageOf=k=>Math.floor(grid.indexOf(k)/pageSize)
 const grade=['白','蓝','紫','红'], colors=['#cac7bc','#82bdff','#c796ff','#fc838b']
 let current='snakeeyes',source='demo',trail=[]
 const position=k=>{const i=grid.indexOf(k);return (i<pageSize?'属性':'实战')+' · 第 '+(1+Math.floor((i%pageSize)/6))+' 行  '+(i%6+1)+' 格'}
 const gridButton=k=>$('request-grid').querySelector('[data-key="'+k+'"]')
 $('request-grid').innerHTML=grid.map((k,i)=>{
  const label=categories[i]
  const band=' data-band="'+pageOf(k)+'"'
  const tag=label?'<span'+band+' style="grid-row:span '+label[1]+'">'+label[0]+'</span>':''
  return tag+'<button'+band+' data-key="'+k+'" title="'+name(k)+'" aria-label="'+position(k)+' '+name(k)+'" style="--grade:'+colors[rows[k].tier]+'">'+img(k)+'</button>'
 }).join('')
 function baseline(){
  if(source==='custom'){
   const read=id=>Math.trunc(Number($(id).value)||0)
   return {base:Object.fromEntries(statKeys.map(k=>[k,read('in-'+k)])),
           ctx:Object.fromEntries(conditions.map(([k])=>[k,read('condition-'+k)])),items:[...picked]}
  }
  const solo=['lastgun','spool'].includes(current)
  const debt=['reverse','anchor','invoice','oath','idle'].includes(current)
  return {base:{max_hp:36,luck:43,armor:debt?-8:12,attack_speed:current==='idle'?-10:17,
           speed:debt?-17:18,engineering:9,elemental_damage:5,range:221,harvesting:41,
           ranged_damage:6,dodge:73,lifesteal:4},
          ctx:{wave:12,guns:solo?1:4,reds:solo?0:3,pets:2,lanes:2,whites:8},items:[]}
 }
 function results(){
  const {base,ctx,items}=baseline(),other=partners[current]
  const sets=[items,[...items,current],[...items,current,other]]
  const reason=blockedReason(sets[2]),soloReason=blockedReason(sets[1])
  const columns=sets.map((keys,i)=>calculate(base,new Set(i===2&&reason?sets[1]:keys),ctx))
  $('request-apply').disabled=Boolean(reason)
  const diff=(n,k)=>columns[n][k]-columns[n-1][k]
  const stats=statKeys.filter(k=>diff(1,k)||diff(2,k))
  $('request-wave').textContent='第 '+Math.min(999,Math.max(1,ctx.wave))+' 波试算'
  $('request-values').innerHTML=(soloReason?'':stats.map(k=>{
   const suffix=db.percents.includes('stat_'+k)?'%':''
   const values=columns.map((col,i)=>{
    const change=i?diff(i,k):0
    if(reason&&i===2)return '<td>—</td>'
    return '<td class="'+(change>0?'up':change<0?'down':'')+'">'+col[k]+suffix+'</td>'
   }).join('')
   return '<tr data-stat="'+k+'"><td>'+db.statNames['stat_'+k]+'</td>'+values+'</tr>'
  }).join(''))||'<tr><td colspan="4">'+(soloReason||'当前没有面板变化，实战效果见上方说明。')+'</td></tr>'
  for(const b of $('request-source').children)b.setAttribute('aria-pressed',b.dataset.key===source)
  $('request-context').textContent=source==='demo'?
   '示例有 '+ctx.guns+' 把武器（'+ctx.reds+' 把红武）、2 只宠物、2 系强化和 8 件白装。带入后会替换试算页的配装。':
   '采用属性试算页的波次、面板和 '+items.length+' 件已选道具。已选过的道具不会重复计算。'
  $('request-apply').textContent=reason?reason:source==='demo'?'带入示例和这组搭配 ↗':'加入当前配装 ↗'
 }
 function show(){
  const row=rows[current],other=partners[current],pair=rows[other]
  const which=String(pageOf(current))
  for(const b of $('request-pages').children)b.setAttribute('aria-pressed',b.dataset.key===which)
  for(const el of $('request-grid').children)el.hidden=el.dataset.band!==which
  for(const b of $('request-grid').querySelectorAll('button')){
   b.setAttribute('aria-pressed',b.dataset.key===current)
   b.classList.toggle('matched',b.dataset.key===other)
   b.tabIndex=b.dataset.key===current?0:-1
  }
  $('request-item').innerHTML=img(current)+'<div><small>'+position(current)+'　·　'+grade[row.tier]+'色</small>'+
   '<h2 style="color:'+colors[row.tier]+'">'+name(current)+'</h2>'+tags(row)+'</div>'
  $('request-desc').textContent=[row.detail[0],extraNote(row)].filter(Boolean).join(' · ')
  $('request-pair').innerHTML=img(other)+'<div><strong>搭档　'+name(other)+'</strong><small>'+[pair.detail[0],extraNote(pair)].filter(Boolean).join(' · ')+'</small></div><kbd>E</kbd>'
  $('request-back').disabled=!trail.length
  results()
 }
 function select(k){
  if(k===current||!grid.includes(k))return
  if(trail.length===24)trail.shift()
  trail.push(current)
  current=k
  show()
 }
 function back(){
  if(trail.length){current=trail.pop();show()}
 }
 function apply(){
  const {base,ctx,items}=baseline()
  if(blockedReason([...items,current,partners[current]]))return
  if(source==='demo'){
   for(const k of statKeys)$('in-'+k).value=base[k]??0
   for(const [k,,d] of conditions)$('condition-'+k).value=ctx[k]??d
  }
  picked=new Set([...items,current,partners[current]])
  ruleTab=groupOf(rows[rows[current].kind==='pet'?partners[current]:current])
  highlight(-1)
  drawSelection()
  source='custom'
  document.querySelector('[data-page="calc"]').click()
 }
 byKey('request-pages',n=>select(grid[Number(n)*pageSize+grid.indexOf(current)%pageSize]))
 byKey('request-grid',select)
 byKey('request-source',k=>{source=k;results()})
 $('request-pair').onclick=()=>select(partners[current])
 $('request-back').onclick=back
 $('request-apply').onclick=apply
 document.addEventListener('keydown',e=>{
  if(page!=='requests'||e.altKey||e.metaKey||e.ctrlKey||e.isComposing)return
  const i=grid.indexOf(current),col=i%6
  if(e.key==='ArrowUp')select(grid[(i+grid.length-6)%grid.length])
  else if(e.key==='ArrowDown')select(grid[(i+6)%grid.length])
  else if(e.key==='ArrowLeft')select(grid[i-col+(col+5)%6])
  else if(e.key==='ArrowRight')select(grid[i-col+(col+1)%6])
  else if(e.key.toLowerCase()==='e'&&!e.repeat)select(partners[current])
  else if(e.key.toLowerCase()==='q'&&!e.repeat)back()
  else return
  e.preventDefault()
  gridButton(current).focus({preventScroll:true})
 })
 function open(k){
  select(k)
  document.querySelector('[data-page="requests"]').click()
  gridButton(current).focus({preventScroll:true})
 }
 return {show,open}
})()
