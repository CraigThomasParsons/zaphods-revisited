'use strict';
const el = id => document.getElementById(id);
const touch = navigator.maxTouchPoints > 0 && matchMedia('(pointer: coarse)').matches;
const views = [
  ['dance_floor', 'Stage', 'Red-banded pillars framing the stage'],
  ['bar_end', 'Bar', 'Stools along the illuminated bar'],
  ['holodeck', 'Holodeck', 'Raised seating overlooking the club'],
  ['bar_to_floor', 'Dance floor', 'Looking back at the booths and bar'],
  ['barefax', 'York Street', 'The neon sign above the entrance at 27 York Street']
];
let index = 0;
function showView(n) {
  index = (n + views.length) % views.length;
  const [file, name, alt] = views[index];
  el('photo').src = file + '.webp';
  el('photo').alt = alt;
  el('caption').textContent = (index + 1) + ' / ' + views.length + '   ' + name;
}
el('tour').onclick = () => { showView(0); el('photos').showModal(); };
el('prev').onclick = () => showView(index - 1);
el('next').onclick = () => showView(index + 1);
el('photos').onkeydown = e => {
  if (e.key === 'ArrowRight') showView(index + 1);
  if (e.key === 'ArrowLeft') showView(index - 1);
};
el('about').onclick = () => el('credits').showModal();
document.querySelectorAll('.close').forEach(b => b.onclick = () => b.closest('dialog').close());

const play = el('play'), meter = el('meter'), message = el('status');
if (touch) el('tip').textContent = 'Turn your phone sideways for a wider view. Drag the circle to walk and swipe elsewhere to look.';
let input;
function enter() {
  el('welcome').hidden = true;
  el('controls').hidden = false;
  el('touch').hidden = !touch;
  if (touch) input('touch');
  el('canvas').focus();
}
window.zaphodsReady = callback => {
  input = callback;
  meter.hidden = true;
  play.disabled = false;
  play.textContent = 'Resume walkthrough';
  message.textContent = 'Ready to explore';
  if (!document.querySelector('dialog[open]')) enter();
};
el('home').onclick = () => {
  document.exitPointerLock?.();
  el('controls').hidden = true;
  el('welcome').hidden = false;
  play.focus();
};
el('room').onchange = e => {
  if (e.target.value) input('jump', e.target.value);
  e.target.value = '';
  el('canvas').focus();
};
play.onclick = async () => {
  if (input) return enter();
  play.disabled = true;
  try {
    const missing = Engine.getMissingFeatures({threads:false});
    if (missing.length) throw new Error(missing.join(', '));
    const engine = new Engine(window.clubConfig);
    meter.hidden = false;
    message.textContent = 'Loading the club…';
    await engine.startGame({canvas:el('canvas'), onProgress(current, total) {
      if (total > 0) { meter.max = total; meter.value = current; }
    }});
    if (!input) {
      meter.hidden = true;
      message.textContent = 'Setting up York Street. Slower devices may take a minute.';
    }
  } catch (error) {
    console.error(error);
    meter.hidden = true;
    message.textContent = 'Could not start 3D. Try a WebGL 2 browser, view the screenshots or download the desktop version.';
    play.textContent = 'Reload page';
    play.disabled = false;
    play.onclick = () => location.reload();
  }
};

const pad = el('stick'), surface = el('touch');
let walking = null, looking = null, x = 0, y = 0;
function move(e) {
  if (walking === e.pointerId) {
    const rect = pad.getBoundingClientRect();
    const dx = e.clientX - rect.left - rect.width / 2;
    const dy = e.clientY - rect.top - rect.height / 2;
    const radius = Math.max(32, Math.hypot(dx, dy));
    pad.firstElementChild.style.transform = 'translate(' + dx * 32 / radius + 'px,' + dy * 32 / radius + 'px)';
    input('move', dx / radius, dy / radius);
  } else if (looking === e.pointerId) {
    input('look', (e.clientX - x) * .006, (e.clientY - y) * .006);
    x = e.clientX; y = e.clientY;
  }
}
surface.onpointerdown = e => {
  if (pad.contains(e.target) && walking === null) walking = e.pointerId;
  else if (looking === null) { looking = e.pointerId; x = e.clientX; y = e.clientY; }
  else return;
  surface.setPointerCapture(e.pointerId);
  move(e);
};
surface.onpointermove = move;
function stop(id) {
  if (walking === id && walking !== null) {
    walking = null;
    pad.firstElementChild.style.transform = '';
    input('move', 0, 0);
  }
  if (looking === id) looking = null;
}
surface.onlostpointercapture = e => stop(e.pointerId);
window.addEventListener('blur', () => { stop(walking); stop(looking); });
