const get = id => document.getElementById(id)
const modes = [
  [get('ask').textContent, get('explain').textContent],
  ['“Scroll down one page.”', 'Preview the planned scroll without moving the page. A good first test before you grant control.'],
  ['“Draft a reply to this message.”', 'Work inside a supported target app while your own pointer stays put. Check the draft before sending.'],
  ['“Open Calendar and switch to week view.”', 'After you grant control, OpenDive can use your pointer and keyboard. Move your mouse to interrupt.']
]
const buttons = document.querySelectorAll('#choices button')
buttons.forEach((button, index) => button.onclick = () => {
  for (const item of buttons) item.setAttribute('aria-pressed', item === button)
  get('mode').textContent = button.textContent
  get('ask').textContent = modes[index][0]
  get('explain').textContent = modes[index][1]
})
const steps = document.querySelectorAll('.agent li')
const draft = get('draft').textContent
let timer
function show(step) {
  steps.forEach((item, i) => item.classList.toggle('pending', i >= step))
  get('status').textContent = ['Searching', 'Opening', 'Writing', 'Waiting'][step]
  get('draft').textContent = step < 2 ? ' ' : step === 2 ? 'Thursday at 2 works…' : draft
  get('pointer').style.transform = ['translate(-35px,-196px)','translate(-58px,-87px)','translate(90px,-40px)','none'][step]
  get('approval').style.visibility = step < 3 ? 'hidden' : 'visible'
  if (step < 3) timer = setTimeout(() => show(step + 1), 1300)
  else get('play').textContent = '↻  Replay demo'
}
get('play').onclick = () => {
  clearTimeout(timer)
  get('demo').scrollIntoView({block:'center'})
  get('play').textContent = '↻  Restart demo'
  show(0)
}
