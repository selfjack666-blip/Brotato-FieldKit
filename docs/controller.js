// Read only standard browser positions. The page never asks for an identifier,
// changes a mapping, vibrates a connected device or stores a sample.
const controller=(()=>{
 const ids=['A','B','X','Y','LB','RB','LT','RT','View','Start','LS','RS','↑','↓','←','→']
 const shapes=['Xbox','PlayStation','Switch'], scenes=['战斗','商店','电台','独立试玩','点播']
 const modes=['肩键冲刺','扳机冲刺']
 let family=0, scene=0, focus='RB', frame=0, previous=0, device=-1, status=''
 const key=id=>[{},db.pad.PS,db.pad.NINTENDO][family][id]||id
 const text=message=>message.replace(/\{(\w+)\}/g,(_,id)=>key(id))
 const entries={
  dash:['冲刺','累计移动 800 解锁。沿左摇杆方向冲刺。撞到敌人或拦住子弹可以反击，基础容量 2 格。'],
  rewind:['回溯','累计存活 90 秒解锁。回到约 2.4 秒前的位置，按损失生命治疗。不会退回已花掉的材料。'],
  cast:['主动技','击杀 28 个敌人解锁。使用角色主动技。开场约 2 秒就绪，基础冷却 14 秒。'],
  auto:['切换自动','自动施放只控制主动技，冲刺、回溯和压轴仍由你决定。'],
  finish:['压轴','累计超频 3 次解锁。超频期间提前出手伤害更高。金圈中收招可以补充金芯和冲刺，有对应宠物时还会合击。'],
  radio:['打开电台','在原版商店打开电台，再按 {Y} 可调整布局、摇杆灵敏度和振动。'],
  request:['道具点播','按下右摇杆打开点播。选中一件后按 {A} 确认，按 {RB} 看推荐搭档。点播不会扣材料或刷新当前商店。'],
  settings:['手柄设置','上下选项目，左右调整。按 {A} 保存，{B} 放弃更改，{X} 恢复默认值后仍需确认。'],
  pause:['暂停','使用游戏原有的暂停菜单。暂停期间不会触发模组技能。'],
  nav:['移动焦点','用十字键或左摇杆选择商品，电台关闭后再进行购买和锁定。'],
  choose:['选择','左右切换，长按可以连选。摇杆漂移时，可在手柄设置里调高菜单触发阈值。']
 }
 function mapping(){
  if(scene===0){
   const active=trainer.layout()?db.pad.ALTERNATE:db.pad.PRIMARY
   const result=Object.fromEntries(Object.entries(active).map(([action,b])=>[b,entries[action]]))
   result[trainer.layout()?'X':'LT']=entries.cast
   return {...result,RS:entries.finish,View:['按键提示','显示当前布局五秒，再按一次提前收起。'],Start:entries.pause}
  }
  if(scene===1)return {
   RS:entries.request,
   '↑':['选中电台','在商店前三件商品上按 ↑ 再按 {A}。按 {B} 回到原来的商品。'],View:entries.radio,LS:entries.radio,A:['确认','购买当前商品，或确认出发。价格和购买限制沿用原版。'],
   X:['锁定商品','锁住当前商品可将它留到下次刷新。再按一次解除。'],
   Y:['刷新商店','按原版设置点按或长按刷新，通常会消耗材料。打开电台会取消尚未完成的长按。'],
   '←':entries.nav,Start:entries.pause
  }
  if(scene===2)return {
   RS:entries.request,
   '↑':['更多','在选卡页打开更多选项，查看任务进度、战报、手册和设置。'],A:['选卡或固定','选卡时确认当前强化，在手册中可固定已有的流派。'],
   B:['返回','退出设置时放弃未保存的更改。退出选卡时保留本次机会。'],
   X:['免费重抽','每次选卡机会可换一整组。候选不足时无法重抽。不会刷新原版商店。'],
   Y:entries.settings,LB:['战报','查看刚打完一波的伤害、治疗、额外材料和触发次数。'],
   RB:['合频图谱','查看不同流派的组合效果，再按一次回到手册。'],
   View:['切换手册','在强化候选和流派手册之间切换。有选卡机会时才能返回候选页。'],
   LS:['关闭电台','回到原版商店，尽量恢复之前的商品焦点。'],'←':entries.choose
  }
  if(scene===4)return {
   A:['确认点播','点播当前道具或替换已点播的目标。对同一件再按一次可取消。'],
   B:['返回上页','从哪里打开就回到哪里，已确认的点播仍然有效。'],
   Y:['翻页','在属性和实战两页之间切换。每页 30 件。'],X:['清空点播','清除点播偏好，不会刷新商店或使用选卡机会。'],
   LB:['回看','返回跳转前的道具。没有记录时回到点播目标或第一格。'],
   RB:['推荐搭档','查看搭档的说明和试算，按 {A} 才会切换点播目标。'],
   RS:['收起点播','直接从商店打开时返回商店，从电台打开时回到电台。'],
   View:['回到商店','关闭所有电台页面，返回之前的商品。'],
   '←':['浏览道具','左摇杆或十字键移动。长按连选，边缘可以循环。下两行是宠物和对应的装备。']
  }
  return {
   A:['正常开局','从第一波开始，不额外赠送装备。'],X:['只带宠物','携带当前角色对应的宠物进入第一波。'],
   Y:['整套配装','携带宠物、专属装备和三件道具开局。此入口只在独立试玩菜单出现。'],
   LB:['上把武器','切换开局武器。进入合频试验后可切换上一组双卡。'],
   RB:['下把武器','切换开局武器。进入合频试验后可切换下一组双卡。'],
   LT:['合频试验','选择副系和双卡，在商店试用合频。'],RT:['试玩商店','进入独立试玩商店，额外获得 300 材料。'],
   Start:['继续存档','有未完成的独立试玩存档时可以继续。'],View:entries.settings,'←':entries.choose
  }
 }
 const known=['←','↑','↓','→']
 function action(id){
  const map=mapping()
  if(known.includes(id))return map['←']||['十字键','十字键可在电台中选卡、翻页和调整设置。']
  if(id==='LS'&&scene===3)return entries.settings
  return map[id]||['原版按键','当前页面没有为这个位置额外分配模组操作。']
 }
 function select(id,entry=action(id)){
  focus=id
  for(const el of document.querySelectorAll('#pad [data-pad]')){
   const current=el.dataset.pad===id||(el.parentElement===$('pad-keys')&&el.dataset.pad==='←'&&known.includes(id))
   el.classList.toggle('selected',current)
   el.setAttribute('aria-pressed',String(current))
  }
  $('pad-key').textContent=key(id)+'　·　'+entry[0]
  $('pad-tip').textContent=text(entry[1])
 }
 function place(id,x,y,shape='',color=''){
  const el=document.createElement('button')
  el.type='button'
  el.dataset.pad=id
  el.className=shape
  el.textContent=key(id)
  el.setAttribute('aria-label',key(id)+' '+action(id)[0])
  el.style.setProperty('--x',x/6+'%')
  el.style.setProperty('--y',y/3.45+'%')
  if(color)el.style.setProperty('--color',color)
  $('pad-face').append(el)
 }
 function face(){
  for(const old of document.querySelectorAll('#pad-face [data-pad]'))old.remove()
  const ps=family===1
  const [lx,ly,dx,dy]=ps?[227,218,152,154]:[152,154,227,208]
  $('well-left').setAttribute('cx',lx)
  $('well-left').setAttribute('cy',ly)
  for(const [id,x,y] of [['LT',157,22],['RT',443,22],['LB',157,65],['RB',443,65]])place(id,x,y,'cap')
  place('LS',lx,ly,'stick');place('RS',373,218,'stick')
  place('↑',dx,dy-36,'dir');place('↓',dx,dy+36,'dir');place('←',dx-36,dy,'dir');place('→',dx+36,dy,'dir')
  place('View',241,121,'slim');place('Start',359,121,'slim')
  const colors=[['#b0dc7b','#ff847a','#7ad6ff','#ffd071'],['#89bafa','#ff8c88','#f89de8','#8bdfbd'],[]][family]
  place('A',450,197,'',colors[0]);place('B',492,155,'',colors[1])
  place('X',408,155,'',colors[2]);place('Y',450,113,'',colors[3])
 }
 function switches(id,options,current){
  const holder=$(id)
  if(!holder.children.length)holder.innerHTML=options.map((v,i)=>btn(i,v,false)).join('')
  Array.from(holder.children).forEach((el,i)=>el.setAttribute('aria-pressed',String(i===current)))
 }
 function draw(){
  switches('pad-family',shapes,family)
  switches('pad-mode',modes,Number(trainer.layout()))
  switches('pad-scene',scenes,scene)
  $('pad-title').textContent=shapes[family]+'　·　'+scenes[scene]
  $('pad-help').textContent=text('在原版商店按 {View} 或按下左摇杆，再按 {Y} 进入手柄设置。按 {A} 保存。Steam Input 把手柄映射成 Xbox 时，可以在游戏里手动指定提示样式。')
  const map=mapping()
  $('pad-keys').innerHTML=Object.entries(map).map(([id,entry])=>'<button data-pad="'+id+'"><b>'+(id==='←'?'← →':key(id))+'</b>'+entry[0]+'</button>').join('')
  face()
  select(map[focus]?focus:Object.keys(map)[0])
  previous=0
  update(null)
 }
 function update(pad){
  const connected=pad?.connected&&pad.mapping==='standard'
  const index=connected?pad.index:-1
  const message=connected?'已连接　·　按键实时显示':pad?'未识别标准映射，可点击预览':'点击按键预览，或连接手柄后按任意键'
  if(status!==message){
   status=message
   $('pad-connected').textContent=message
   $('pad-connected').classList.toggle('link',!!connected)
  }
  if(device!==index){previous=-1;device=index}
  let mask=0
  const buttons=connected?pad.buttons:[]
  for(let i=0;i<ids.length;i++){
   const value=buttons[i]?.value||0
   if(i===6||i===7){
    const side=i===6?'left':'right',pct=Math.round(value*100)+'%'
    if(buttons[i]&&((value>=.6)||(value>.3&&previous>0&&(previous&(1<<i)))))mask|=1<<i
    const caption=key(ids[i])+'　'+pct
    if($('pull-'+side).textContent!==caption){
     $('pull-'+side).textContent=caption
     $('fill-'+side).style.width=pct
    }
   }else if(buttons[i]?.pressed)mask|=1<<i
  }
  if(mask!==previous){
   for(const el of document.querySelectorAll('#pad [data-pad]')){
    const idx=ids.indexOf(el.dataset.pad)
    el.classList.toggle('live',!!(mask&(idx===14&&el.parentElement===$('pad-keys')?0xf000:1<<idx)))
   }
   const changed=previous<0?mask:mask&~previous
   if(changed)select(ids[31-Math.clz32(changed)])
   previous=mask
  }
  const strengths=[]
  for(let i=0;i<2;i++){
   const x=connected?pad.axes[2*i]||0:0,y=connected?pad.axes[2*i+1]||0:0
   const r=Math.hypot(x,y),delta=26/Math.max(1,r)
   strengths.push(Math.min(100,Math.round(100*r))+'%')
   const stick=document.querySelector('#pad-face [data-pad="'+(i?'RS':'LS')+'"]')
   stick.style.transform='translate('+(-50+delta*x)+'%,'+(-50+delta*y)+'%)'
  }
  const state=connected?'左摇杆 '+strengths[0]+'　·　右摇杆 '+strengths[1]:scene===0?'左摇杆移动　·　右摇杆瞄准':'左摇杆或十字键选择'
  if($('pad-analog').textContent!==state)$('pad-analog').textContent=state
 }
 function live(){
  if(page!=='pad'||document.hidden||!document.hasFocus())return
  let pads=[]
  try{pads=Array.from(navigator.getGamepads()).filter(p=>p?.connected)}catch{return}
  const pad=pads.find(p=>p.mapping==='standard')||pads[0]
  if(pad||device>=0||status.startsWith('未识别'))update(pad)
  frame=requestAnimationFrame(live)
 }
 function pause(){cancelAnimationFrame(frame);frame=0;if(page==='pad')update(null)}
 function enter(){draw();if(navigator.getGamepads)frame=requestAnimationFrame(live)}
 function resume(){if(page==='pad'&&navigator.getGamepads){cancelAnimationFrame(frame);frame=requestAnimationFrame(live)}}
 byKey('pad-family',k=>{family=+k;draw()})
 byKey('pad-mode',k=>{trainer.setLayout(k==='1');draw()})
 byKey('pad-scene',k=>{scene=+k;draw()})
 $('pad').addEventListener('click',e=>{const el=e.target.closest('[data-pad]');if(el)select(el.dataset.pad)})
 window.addEventListener('blur',pause)
 window.addEventListener('focus',resume)
 document.addEventListener('visibilitychange',()=>document.hidden?pause():resume())
 return {key,enter,leave:pause,update}
})()
