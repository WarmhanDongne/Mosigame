const freeIds = new Set(['liars_poker', 'final_call', 'holdem']);
export const flags = game => ({enabled: game.enabled ?? true, storeVisible: game.storeVisible === true});
const same = (a, b) => a.enabled === b.enabled && a.storeVisible === b.storeVisible;

export class GameDraft {
  rows = [];
  edits = new Map();
  receive(rows) { this.rows = rows; }
  set(id, field, value) {
    const row = this.rows.find(game => game.id === id);
    if (!row) return;
    const draft = this.edits.get(id) ?? {id, ...flags(row), expected: flags(row)};
    draft[field] = value;
    if (same(draft, draft.expected)) this.edits.delete(id);
    else this.edits.set(id, draft);
  }
  get changes() { return [...this.edits.values()].map(value => structuredClone(value)); }
  get conflicted() {
    return this.changes.some(change => {
      const row = this.rows.find(game => game.id === change.id);
      return !row || !same(flags(row), change.expected);
    });
  }
}

export function createGamesPanel(root, {save, confirm = message => window.confirm(message)}) {
  let draft = new GameDraft(), generation = 0, phase = 'locked', saving = false, environment = 'test';
  const el = (tag, text, className) => {
    const node = document.createElement(tag);
    if (text != null) node.textContent = text;
    if (className) node.className = className;
    return node;
  };
  const title = el('h2', '게임');
  const panel = el('div', null, 'content-panel');
  const message = el('p', '로그인 후 확인할 수 있습니다.', 'help');
  message.setAttribute('role', 'status');
  const tableWrap = el('div', null, 'table-scroll');
  const table = el('table'), head = el('thead'), heading = el('tr'), body = el('tbody');
  ['게임', '문서 ID', '플레이', '상점 진열', '구분', '최소 버전'].forEach(label => {
    const cell = el('th', label); cell.scope = 'col'; heading.append(cell);
  });
  head.append(heading); table.append(head, body); tableWrap.append(table);
  const actions = el('div', null, 'actions');
  const discard = el('button', '변경 취소', 'secondary'), submit = el('button', '게임 설정 저장', 'primary');
  discard.type = submit.type = 'button'; actions.append(discard, submit);
  panel.append(message, tableWrap, actions); root.replaceChildren(title, panel);
  function render() {
    const editable = phase === 'ready' && !saving;
    discard.disabled = !editable || !draft.edits.size;
    submit.disabled = !editable || !draft.edits.size || draft.conflicted;
    submit.textContent = saving ? '저장 중…' : '게임 설정 저장';
    body.replaceChildren(...draft.rows.map(game => {
      const row = el('tr'), name = game.localizedNames?.ko || game.name || game.id;
      const titleCell = el('th', name); titleCell.scope = 'row'; row.append(titleCell, el('td', game.id, 'document-id'));
      for (const [field, label] of [['enabled', '플레이'], ['storeVisible', '상점 진열']]) {
        const cell = el('td'), input = el('input'); input.type = 'checkbox'; input.className = 'switch';
        input.setAttribute('aria-label', `${name} ${label}`);
        input.checked = (draft.edits.get(game.id) ?? flags(game))[field]; input.disabled = !editable;
        input.onchange = () => { draft.set(game.id, field, input.checked); message.textContent = draft.conflicted ? '다른 운영자의 변경이 있습니다. 변경 취소 후 다시 설정하세요.' : `${draft.edits.size}개 게임 변경 · 저장하면 앱에 반영됩니다.`; render(); };
        cell.append(input); row.append(cell);
      }
      const free = freeIds.has(game.id) || game.accessType !== 'paid';
      const type = el('td'); type.append(el('span', free ? '무료' : '유료', `badge ${free ? '' : 'accent'}`));
      row.append(type, el('td', game.minAppVersion || '—')); return row;
    }));
  }
  discard.onclick = () => { draft.edits.clear(); message.textContent = '최신 게임 설정으로 되돌렸습니다.'; render(); };
  submit.onclick = async () => {
    if (submit.disabled || !draft.edits.size) return;
    const changes = draft.changes, request = generation;
    if (!confirm(`${environment === 'production' ? '모시겜 본 서버' : 'TEST 서버'}의 ${changes.length}개 게임 표시 설정을 저장할까요? 플레이와 상점 진열에 반영됩니다.`)) return;
    saving = true; message.textContent = '게임 설정을 저장하는 중입니다…'; render();
    try {
      await save({changes});
      if (request !== generation) return;
      draft.edits.clear(); message.textContent = `${changes.length}개 게임 설정을 저장했습니다.`;
    } catch (error) {
      if (request !== generation) return;
      message.textContent = String(error.code).includes('not-found') ? '게임 또는 저장 함수를 찾지 못했습니다. 함수 배포 상태와 게임 목록을 확인하세요.' : `저장하지 못했습니다: ${error.message ?? error}`;
    } finally { if (request === generation) { saving = false; render(); } }
  };
  render();
  return {
    reset(env, allowed) { generation++; environment = env; saving = false; phase = allowed ? 'loading' : 'locked'; draft = new GameDraft(); message.textContent = allowed ? '게임 목록을 불러오는 중입니다…' : '로그인 후 확인할 수 있습니다.'; render(); },
    receive(rows) { phase = 'ready'; draft.receive([...rows].sort((a,b) => (a.order ?? 0) - (b.order ?? 0) || a.id.localeCompare(b.id))); message.textContent = draft.conflicted ? '다른 운영자의 변경이 있습니다. 변경 취소 후 다시 설정하세요.' : rows.length ? '' : '등록된 게임이 없습니다.'; render(); },
    fail(error) { phase = 'error'; message.textContent = `게임 목록을 읽지 못했습니다: ${error.message ?? error}`; render(); },
    get dirty() { return draft.edits.size > 0; },
  };
}
