// The conveyor belt of the landing page and the community page.

const belt = document.getElementById('belt')!;
const toggle = document.getElementById('belt-toggle')!;
toggle.addEventListener('click', () => {
  toggle.textContent = belt.classList.toggle('stopped') ? 'Start the belt' : 'Stop the belt';
});
// The browser scrolls the belt to a plate that gets the focus. Undo this when
// the focus leaves, because the loop needs the start position.
belt.addEventListener('focusout', (e) => {
  if (!belt.contains(e.relatedTarget as Node | null) && getComputedStyle(belt).overflowX === 'hidden') belt.scrollLeft = 0;
});
