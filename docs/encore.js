// The practice clock mirrors the single-player timer in drive/encore.gd.
// It neither advances combat nor persists anything outside this page.
const trainer=(()=>{
 const duration=5000, windowMs=1200
 const tactics={
  arc:'绕着怪群跑一大圈，回到闪电标记或穿过自己留下的电线。闭环后，圈内和电线附近的敌人都会受到三次电击，每次伤害再乘 1.5。来不及绕圈就沿直线放电。',
  rig:'把精英引到开阔地再收招。三座炮台围着你展开，每座最多连射三发。架好就可以走，别让追兵跑出火力范围。',
  bloom:'在准备坚守的位置放花园。每隔 0.9 秒震一次，共四次，每次在圈内能恢复 2 点生命。躲开冲锋，赶在下一次开花前回来。',
  guard:'迎着一片弹幕收招。震地时拦下附近至多六发敌弹并反击，随后有 1.2 秒免伤。被包围时可以提前按，不必硬等金圈。',
  mark:'靠近精英再出手。每枪重新寻找范围内当前生命最高的目标。三枪中任意一枪完成击杀，就额外赚 5 材料，每次压轴只结算一次。',
  fuse:'靠近血量最高的敌人，等它停下来再收招。六枚炸弹向中心依次引爆。找不到目标时，爆心就落在自己脚下。'
 }
 let current, start=null, frame=0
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
  $('fire').textContent='R　开始超频'
  $('summary').textContent='按一次 R 开始计时，再按一次出招。也可以点上面的按钮。'
 }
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
  $('fire').textContent='R　再试一次'
  $('summary').textContent=!state.left?'超频自然结束。打满 5 秒，全程没有释放压轴技。':
    (state.perfect?'完美压轴！':'提前收招。')+move+'伤害 ×'+state.scale.toFixed(2)+'。'+
    (state.perfect?'补 1 金芯和 1 格冲刺。':'再等 '+(Math.ceil((state.left-windowMs)/10)/100).toFixed(2)+' 秒就到金圈。')
 }
 function tick(){
  if(start===null)return
  const state=judge(performance.now()-start)
  if(!state.left)return finish(state)
  draw(state)
  if(state.perfect&&!$('fire').classList.contains('announced')){
   $('fire').classList.add('announced')
   $('fire').textContent='R　完美压轴'
   $('summary').textContent='金圈亮了！现在收招可以补充金芯和冲刺。'
  }
  frame=requestAnimationFrame(tick)
 }
 function press(now=performance.now()){
  if(start!==null)return finish(judge(now-start))
  start=now
  $('fire').classList.remove('announced')
  $('fire').textContent='R　释放压轴技'
  $('summary').textContent='超频中。现在按伤害更高，等金圈亮起再按能补充金芯和冲刺。'
  tick()
 }
 byKey('finisher-crew',k=>{
  open(k)
  document.querySelector('#finisher-crew [data-key="'+k+'"]').focus({preventScroll:true})
 })
 $('fire').addEventListener('click',()=>press())
 document.addEventListener('keydown',e=>{
  if(page!=='encore'||e.repeat||e.isComposing||e.altKey||e.ctrlKey||e.metaKey||e.key.toLowerCase()!=='r')return
  e.preventDefault()
  press()
 })
 document.addEventListener('visibilitychange',()=>{
  if(document.hidden&&page==='encore'&&start!==null)reset()
 })
 return {open,cancel,judge,press}
})()
