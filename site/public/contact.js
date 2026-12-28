const form = document.getElementById('f');
const status = document.getElementById('s');
form.addEventListener('submit', async (event) => {
  event.preventDefault();
  const button = form.querySelector('button');
  button.disabled = true;
  status.textContent = 'Sending…';
  try {
    const res = await fetch('/api/contact', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(Object.fromEntries(new FormData(form))),
    });
    const data = await res.json();
    status.textContent = res.ok ? 'Message received.' : data.error;
    if (res.ok) form.reset();
  } catch {
    status.textContent = 'Could not send. Check your connection.';
  }
  button.disabled = false;
});
