const get = id => document.getElementById(id)
try{if(sessionStorage.getItem('od_sponsor')==='off')document.documentElement.dataset.sponsor='off'}catch{}
const sponsorClose=document.querySelector('.sponsor-x')
if(sponsorClose)sponsorClose.onclick=()=>{document.documentElement.dataset.sponsor='off';try{sessionStorage.setItem('od_sponsor','off')}catch{}}
const modes = [
  [get('ask').textContent, get('explain').textContent],
  ['“Draft a reply to this message.”', 'Auto finds the reply field and drafts your text. It pauses before sending or when the next control is unclear.']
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

const examples = [
  ['Tell Maya Thursday works.', 'Locate Maya’s message', 'Open Reply and draft the text', 'Review before sending'],
  ['Find the Q4 brief in this folder.', 'Select the search field', 'Type Q4 brief', 'Found Q4 brief.pdf'],
  ['Pay the invoice for $42.', 'Locate the invoice', 'Read the displayed total', 'Review before paying $42'],
  ['Delete the duplicate PDF.', 'Locate both copies', 'Identify the extra copy', 'Review before deleting']
]
const reduced = matchMedia('(prefers-reduced-motion: reduce)')
let sequence
function chooseTask(index) {
  clearTimeout(sequence)
  const [request, first, second, last] = examples[index]
  get('command').textContent = '“' + request + '”'
  const progress = get('progress')
  progress.replaceChildren()
  get('stage').textContent = 'Auto'
  get('result').textContent = ''
  function advance(step) {
    if (step < 2) {
      const line = document.createElement('div')
      line.textContent = '✓   ' + [first, second][step]
      progress.append(line)
      if (reduced.matches) advance(step+1)
      else sequence = setTimeout(() => advance(step+1), 650)
    } else {
      get('stage').textContent = index === 1 ? 'Done' : 'Waiting'
      get('result').textContent = last
      get('result').classList.toggle('found',index===1)
    }
  }
  advance(0)
}
function selectGroup(id, handler) {
  const group = get(id).querySelectorAll('button')
  group.forEach((button, index) => button.onclick = () => {
    group.forEach(item => item.setAttribute('aria-pressed', item === button))
    handler(index)
  })
}
selectGroup('tasks',chooseTask)
selectGroup('states',index => {
  document.querySelector('.radar').dataset.state = index
  get('signal').textContent = ['Listening on your Mac', 'Checking the window', 'Waiting for your decision', 'Task complete'][index]
})
const observer = new IntersectionObserver(entries => {
  for (const entry of entries) {
    if (!entry.isIntersecting) continue
    observer.unobserve(entry.target)
    if (entry.target.id==='examples') chooseTask(0)
    if (!reduced.matches) entry.target.animate(
      [{opacity:0,transform:'translateY(24px)'},{opacity:1,transform:'none'}],
      {duration:640,easing:'cubic-bezier(.2,.8,.2,1)'})
  }
},{threshold:0.08})
document.querySelectorAll('section,.visual,.streams>div').forEach(el=>observer.observe(el))
