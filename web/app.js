(() => {
  const CHOICE_META = {
    1: { name: 'Rock', emoji: '🪨' },
    2: { name: 'Paper', emoji: '📄' },
    3: { name: 'Scissors', emoji: '✂️' },
  };

  const SESSION_KEY = 'rps_session_id';
  let sessionId = localStorage.getItem(SESSION_KEY);
  if (!sessionId || !/^[a-zA-Z0-9_-]{1,64}$/.test(sessionId)) {
    sessionId = 'p_' + Math.random().toString(36).slice(2, 12) + Date.now().toString(36);
    localStorage.setItem(SESSION_KEY, sessionId);
  }

  const els = {
    statusDot: document.getElementById('statusDot'),
    statusText: document.getElementById('statusText'),
    playerScore: document.getElementById('playerScore'),
    draws: document.getElementById('draws'),
    computerScore: document.getElementById('computerScore'),
    playerMoveBubble: document.getElementById('playerMoveBubble'),
    playerMoveName: document.getElementById('playerMoveName'),
    computerMoveBubble: document.getElementById('computerMoveBubble'),
    computerMoveName: document.getElementById('computerMoveName'),
    resultBanner: document.getElementById('resultBanner'),
    totalRounds: document.getElementById('totalRounds'),
    historyList: document.getElementById('historyList'),
    moveButtons: Array.from(document.querySelectorAll('.move-btn')),
    btnReset: document.getElementById('btnReset'),
    btnQuit: document.getElementById('btnQuit'),
    finalModal: document.getElementById('finalModal'),
    finalWinnerMessage: document.getElementById('finalWinnerMessage'),
    finalPlayerWins: document.getElementById('finalPlayerWins'),
    finalDraws: document.getElementById('finalDraws'),
    finalComputerWins: document.getElementById('finalComputerWins'),
    finalFarewell: document.getElementById('finalFarewell'),
    btnPlayAgain: document.getElementById('btnPlayAgain'),
  };

  let busy = false;

  function setBusy(state) {
    busy = state;
    for (const btn of els.moveButtons) btn.disabled = state;
    els.btnReset.disabled = state;
    els.btnQuit.disabled = state;
  }

  function updateScoreboard(scoreboard) {
    els.playerScore.textContent = scoreboard.playerScore;
    els.draws.textContent = scoreboard.draws;
    els.computerScore.textContent = scoreboard.computerScore;
    const total = scoreboard.totalRounds;
    els.totalRounds.textContent = `${total} ${total === 1 ? 'round' : 'rounds'}`;
  }

  function renderHistory(history) {
    if (!history || history.length === 0) {
      els.historyList.innerHTML = '<li class="history-empty">No rounds played yet.</li>';
      return;
    }

    els.historyList.innerHTML = '';
    for (const round of history) {
      const pEmoji = CHOICE_META[round.playerChoice]?.emoji || '';
      const cEmoji = CHOICE_META[round.computerChoice]?.emoji || '';
      const li = document.createElement('li');
      li.className = 'history-item';

      const left = document.createElement('span');
      left.textContent = `#${round.roundNumber} · ${pEmoji} ${round.playerChoiceName} vs ${cEmoji} ${round.computerChoiceName}`;

      const badge = document.createElement('span');
      badge.className = `history-outcome ${round.outcome === 'win' ? 'player' : round.outcome === 'loss' ? 'computer' : 'draw'}`;
      badge.textContent = round.outcome;

      li.appendChild(left);
      li.appendChild(badge);
      els.historyList.appendChild(li);
    }
  }

  function popBubble(el) {
    el.classList.remove('pop');
    void el.offsetWidth;
    el.classList.add('pop');
    setTimeout(() => el.classList.remove('pop'), 220);
  }

  async function checkHealth() {
    try {
      const res = await fetch('/api/health');
      if (!res.ok) throw new Error('Health check failed');
      els.statusDot.className = 'status-dot online';
      els.statusText.textContent = 'Server Online';
    } catch {
      els.statusDot.className = 'status-dot offline';
      els.statusText.textContent = 'Server Offline';
    }
  }

  async function loadScore() {
    try {
      const res = await fetch(`/api/score?sessionId=${encodeURIComponent(sessionId)}`);
      if (!res.ok) return;
      const data = await res.json();
      updateScoreboard(data.scoreboard);
      renderHistory(data.history);
    } catch {
      // Keep UI defaults if initial fetch fails.
    }
  }

  async function playChoice(choice) {
    if (busy || !els.finalModal.classList.contains('hidden')) return;
    setBusy(true);
    try {
      const res = await fetch('/api/play', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ choice, sessionId }),
      });
      const data = await res.json();
      if (!res.ok) {
        els.resultBanner.className = 'result-banner loss';
        els.resultBanner.textContent = data.error || 'Invalid choice! Try again.';
        return;
      }

      const pMeta = CHOICE_META[data.playerChoice];
      const cMeta = CHOICE_META[data.computerChoice];
      els.playerMoveBubble.textContent = pMeta.emoji;
      els.playerMoveName.textContent = pMeta.name;
      els.computerMoveBubble.textContent = cMeta.emoji;
      els.computerMoveName.textContent = cMeta.name;
      popBubble(els.playerMoveBubble);
      popBubble(els.computerMoveBubble);

      els.resultBanner.className = `result-banner ${data.outcome}`;
      els.resultBanner.textContent = data.message;

      updateScoreboard(data.scoreboard);
      renderHistory(data.history);
    } catch {
      els.resultBanner.className = 'result-banner loss';
      els.resultBanner.textContent = 'Could not reach the server. Please try again.';
    } finally {
      setBusy(false);
    }
  }

  async function resetGame() {
    if (busy) return;
    setBusy(true);
    try {
      const res = await fetch('/api/reset', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ sessionId }),
      });
      const data = await res.json();
      if (res.ok) {
        updateScoreboard(data.scoreboard);
        renderHistory(data.history);
        els.playerMoveBubble.textContent = '❔';
        els.playerMoveName.textContent = '—';
        els.computerMoveBubble.textContent = '❔';
        els.computerMoveName.textContent = '—';
        els.resultBanner.className = 'result-banner';
        els.resultBanner.textContent = 'Pick Rock, Paper, or Scissors to start playing!';
      }
    } finally {
      setBusy(false);
    }
  }

  async function quitGame() {
    if (busy) return;
    setBusy(true);
    try {
      const res = await fetch('/api/quit', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ sessionId }),
      });
      const data = await res.json();
      if (res.ok) {
        const fr = data.finalResults;
        els.finalWinnerMessage.textContent = fr.message;
        els.finalPlayerWins.textContent = fr.playerWins;
        els.finalDraws.textContent = fr.draws;
        els.finalComputerWins.textContent = fr.computerWins;
        els.finalFarewell.textContent = fr.farewell;
        els.finalModal.classList.remove('hidden');

        updateScoreboard(data.scoreboard);
        renderHistory(data.history);
      }
    } finally {
      setBusy(false);
    }
  }

  function closeModalAndPlayAgain() {
    els.finalModal.classList.add('hidden');
    els.playerMoveBubble.textContent = '❔';
    els.playerMoveName.textContent = '—';
    els.computerMoveBubble.textContent = '❔';
    els.computerMoveName.textContent = '—';
    els.resultBanner.className = 'result-banner';
    els.resultBanner.textContent = 'New game started! Choose your move.';
  }

  for (const btn of els.moveButtons) {
    btn.addEventListener('click', () => playChoice(Number(btn.dataset.choice)));
  }

  els.btnReset.addEventListener('click', resetGame);
  els.btnQuit.addEventListener('click', quitGame);
  els.btnPlayAgain.addEventListener('click', closeModalAndPlayAgain);

  window.addEventListener('keydown', (e) => {
    if (!els.finalModal.classList.contains('hidden')) {
      if (e.key === 'Enter' || e.key === 'Escape') closeModalAndPlayAgain();
      return;
    }
    if (e.key === '1') playChoice(1);
    else if (e.key === '2') playChoice(2);
    else if (e.key === '3') playChoice(3);
    else if (e.key === '0') quitGame();
  });

  checkHealth();
  loadScore();
})();
