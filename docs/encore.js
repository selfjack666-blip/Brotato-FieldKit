// The practice clock mirrors the single-player timer in drive/encore.gd.
// It neither advances combat nor persists anything outside this page.
const trainer=(()=>{
 let duration=5000,windowMs=1200,egg=false
 const tactics={
  arc:'绕着怪群跑一大圈，回到闪电标记或穿过自己留下的电线。闭环后，圈内和电线附近的敌人都会受到三次电击，每次伤害再乘 1.5。来不及绕圈就沿直线放电。',
  rig:'把精英引到开阔地再收招。三座炮台围着你展开，每座最多连射三发。架好就可以走，别让追兵跑出火力范围。',
  bloom:'在准备坚守的位置放花园。每隔 0.9 秒震一次，共四次，每次在圈内能恢复 2 点生命。躲开冲锋，赶在下一次开花前回来。',
  guard:'铁壁超频开始时免伤 1.5 秒。等这段保护快用完再收招，就能再获得 1.2 秒免伤，同时震地并反击附近至多六发敌弹。两段重叠时保留较晚的结束时间。',
  mark:'靠近精英再出手。每枪重新寻找范围内当前生命最高的目标。三枪中任意一枪完成击杀，就额外赚 5 材料，每次压轴只结算一次。',
  fuse:'靠近血量最高的敌人，等它停下来再收招。六枚炸弹向中心依次引爆。找不到目标时，爆心就落在自己脚下。'
 }
 let current, start=null, frame=0, action=''
 let padId=null,heldMask=0,axis=0,padFrame=0,alternate=false
 function label(text=action){
  action=text
  const key=controller.key
  $('fire').textContent=(padId===null?'R':key('RS')+' / '+key(alternate?'LB':'RT'))+'　'+action
  $('practice-input').textContent=padId===null?'键盘 R，或连上手柄后按下右摇杆':'左右换流派　·　'+key('X')+' 沙漏　·　'+key('A')+' 双黄蛋　·　'+key('Y')+' 布局'
 }
 function judge(ms){
  const left=Math.max(0,duration-Math.max(0,ms))
  return {left,perfect:left>0&&left<=windowMs,scale:left?1+left/duration:0}
 }
 function draw(state){
  const pct=100*state.left/duration
  $('live-arc').setAttribute('stroke-dasharray',pct+' 100')
  $('gold-arc').setAttribute('stroke-dasharray',Math.min(pct,100*windowMs/duration)+' 100')
  $('readout').textContent=(Math.ceil(state.left/10)/100).toFixed(2)+' s'
  for(const key of ['dial','fire'])$(key).classList.toggle('ready',state.perfect)
 }
 function cancel(){
  if(frame)cancelAnimationFrame(frame)
  frame=0
  start=null
 }
 function reset(){
  cancel()
  draw(judge(0))
  label('开始超频')
  $('summary').textContent='按一次开始计时，再按一次出招。也可以点上面的按钮。'
  $('early').style.flex=String(duration-windowMs)
  $('late').style.flex=String(windowMs)
  $('early').textContent='前 '+((duration-windowMs)/1000)+' 秒　提前收招'
  $('payout').textContent='超频持续 '+duration/1000+' 秒，刚开启时伤害最高 ×2。最后 '+windowMs/1000+' 秒按下可'+refund()+'。'
  $('long-burst').setAttribute('aria-pressed',String(duration===8000))
  $('egg').setAttribute('aria-pressed',String(egg))
 }
 function refund(){return egg?'补 2 金芯和 1 格冲刺，回溯冷却减少 4 秒':'补 1 金芯和 1 格冲刺'}
 function open(k){
  current=k
  const form=db.forms[k], [weapon,pet]=rows[k].kit
  $('encore').style.setProperty('--lane',hues[k])
  $('finisher-crew').innerHTML=db.lanes.map(id=>btn(id,img(id)+'<div><strong>'+name(id)+'</strong><small>'+db.forms[id].finisher[0]+'</small></div>',k===id)).join('')
  $('selected-move').textContent=form.name[0]+'　·　'+form.finisher[0]
  $('runner').src=rows[k].img
  $('action-name').textContent='怎么用「'+form.finisher[0]+'」'
  $('action-tip').textContent=tactics[k]
  $('playbook').innerHTML='<div class="match"><div class="pics">'+img(weapon)+img(pet)+'</div><div><h3>'+name(weapon)+' ＋ '+name(pet)+'</h3><p><span class="gold">完美压轴</span>　'+rows[pet].assist[0]+'。</p></div></div>'
  reset()
 }
 function finish(state){
  cancel()
  draw(state)
  const move=db.forms[current].finisher[0]
  label('再试一次')
  $('summary').textContent=!state.left?'超频自然结束。打满 '+duration/1000+' 秒，全程没有释放压轴技。':
    (state.perfect?'完美压轴！':'提前收招。')+move+'伤害 ×'+state.scale.toFixed(2)+'。'+
    (state.perfect?refund()+'。':'再等 '+(Math.ceil((state.left-windowMs)/10)/100).toFixed(2)+' 秒就到金圈。')
 }
 function tick(){
  if(start===null)return
  const state=judge(performance.now()-start)
  if(!state.left)return finish(state)
  draw(state)
  if(state.perfect&&!$('fire').classList.contains('announced')){
   $('fire').classList.add('announced')
   label('完美压轴')
   $('summary').textContent='金圈亮了！现在收招可以补充金芯和冲刺。'
  }
  frame=requestAnimationFrame(tick)
 }
 function press(now=performance.now()){
  if(start!==null)return finish(judge(now-start))
  start=now
  $('fire').classList.remove('announced')
  label('释放压轴技')
  $('summary').textContent='超频中。现在按伤害更高，等金圈亮起再按能补充金芯和冲刺。'
  tick()
 }
 byKey('finisher-crew',k=>{
  open(k)
  document.querySelector('#finisher-crew [data-key="'+k+'"]').focus({preventScroll:true})
 })
 $('fire').addEventListener('click',()=>press())
 $('long-burst').onclick=()=>{
  duration=duration===5000?8000:5000
  windowMs=duration===5000?1200:2400
  reset()
 }
 $('egg').onclick=()=>{egg=!egg;reset()}
 function setLayout(value){
  alternate=value
  $('pad-layout').setAttribute('aria-pressed',String(alternate))
  $('pad-layout').textContent=alternate?'扳机冲刺':'肩键冲刺'
  reset()
 }
 $('pad-layout').onclick=()=>setLayout(!alternate)
 function readPad(pad,now=performance.now()){
  if(!pad||pad.mapping!=='standard'||page!=='encore'){
   if(padId!==null){padId=null;label()}
   heldMask=0;axis=0
   return
  }
  const held=i=>Boolean(pad.buttons[i]?.pressed)
  const mask=pad.buttons.slice(0,16).reduce((bits,b,i)=>b.pressed?bits|(1<<i):bits,0)
  const pressed=i=>Boolean(mask&~heldMask&(1<<i))
  const finishMask=(1<<11)|(1<<(alternate?4:7))
  const stick=pad.axes[0]||0
  const direction=held(14)||stick<-.62?-1:held(15)||stick>.62?1:Math.abs(stick)<.30?0:axis
  if(padId===pad.index){
   if(pressed(3))$('pad-layout').click()
   else if(pressed(2))$('long-burst').click()
   else if(pressed(0))$('egg').click()
   else if(direction&&direction!==axis)open(db.lanes[(db.lanes.indexOf(current)+direction+6)%6])
   else if((mask&finishMask)&&!(heldMask&finishMask))press(now)
  }else{
   padId=pad.index
   label()
  }
  heldMask=mask;axis=direction
 }
 function pollPad(){
  if(page!=='encore')return
  padFrame=requestAnimationFrame(pollPad)
  if(document.hidden||!document.hasFocus()){readPad(null);return}
  try{readPad(Array.from(navigator.getGamepads()).find(p=>p?.connected&&p.mapping==='standard'))}
  catch{readPad(null);cancelAnimationFrame(padFrame)}
 }
 function enter(k){
  open(k)
  if(navigator.getGamepads)padFrame=requestAnimationFrame(pollPad)
 }
 function leave(){
  cancel()
  cancelAnimationFrame(padFrame)
  readPad(null)
 }
 document.addEventListener('keydown',e=>{
  if(page!=='encore'||e.repeat||e.isComposing||e.altKey||e.ctrlKey||e.metaKey||e.key.toLowerCase()!=='r')return
  e.preventDefault()
  press()
 })
 document.addEventListener('visibilitychange',()=>{
  if(document.hidden&&page==='encore'){readPad(null);if(start!==null)reset()}
 })
 return {enter,leave,judge,press,readPad,setLayout,layout:()=>alternate}
})()
