/*
 * BUHLO In-Game v1 — живой ИИ прямо внутри игры.
 * Игрок пишет (или говорит) «добавь огненного дракона», «дай мне 5000 золота», «сделай врагов в 2 раза сильнее» —
 * BUHLO сам изучает игру, пишет код и сразу выполняет его, не останавливая игру.
 * Постоянные изменения сохраняются как «моды» и применяются при каждом запуске.
 *
 * ================= ИНСТРУКЦИЯ ДЛЯ CLAUDE, КОТОРЫЙ ВСТРАИВАЕТ ЭТОТ ФАЙЛ В ИГРУ =================
 *
 * 1. ПОДКЛЮЧЕНИЕ. Вставь весь этот файл целиком отдельным <script> в конец страницы игры
 *    (или положи рядом файлом и подключи <script src="BUHLO-ingame.js">). Код файла не меняй.
 *
 * 2. ВОЗМОЖНОСТИ АРТЕФАКТА. Страница игры — артефакт claude.ai. Объяви ей (declare_capabilities),
 *    сохранив всё, что уже объявлено:
 *        "sample":    {}   — ОБЯЗАТЕЛЬНО, без этого BUHLO не может думать;
 *        "dictation": {}   — голосовой ввод (необязательно);
 *        "db": {}, "user": {} — хранить моды в аккаунте игрока (без них — только в этом браузере).
 *    Порядок: сначала опубликуй страницу, потом объяви возможности.
 *
 * 3. ЗАПУСК. Когда мир игры создан (сцена, игрок, враги готовы), вызови из кода игры:
 *
 *      BUHLO.init({
 *        id: 'guba-gen',            // постоянное имя игры: ключ для сохранённых модов
 *        name: 'GUBA GEN',          // как BUHLO называет игру
 *        game: {                    // ЖИВЫЕ ссылки на всё важное (не копии!)
 *          THREE, scene, camera, renderer, player, enemies,
 *          spawnEnemy, addItem, addGold, showBanner, log,   // функции игры
 *          SKINS, WEPS, VEH, CASES                          // таблицы данных
 *        },
 *        about: `...`,              // ПОДРОБНОЕ описание для ИИ (см. ниже)
 *        pause:  () => { ... },     // необязательно: пауза, пока открыт чат BUHLO
 *        resume: () => { ... },
 *        place: { left: '12px', top: '42%' }   // где кнопка BUHLO (по умолчанию слева посередине)
 *      });
 *
 *    Если весь код игры внутри замыкания (например async IIFE) — вызывай BUHLO.init прямо изнутри него,
 *    так переменные будут доступны. Чем больше живых ссылок в game, тем больше BUHLO сможет менять.
 *
 *    В about напиши (это главное для качества!):
 *      - что лежит в каждом поле game и как этим пользоваться (сигнатуры функций, примеры вызова);
 *      - как устроены объекты: игрок, враг, предмет, транспорт (поля hp, dmg, speed, позиция, mesh…);
 *      - систему координат и масштаб (что вверх, где деревня, размер карты, высота земли — например game.groundY(x,z));
 *      - как добавить нового врага / оружие / скин / транспорт / NPC так, чтобы он работал как родной;
 *      - какие события игра отправляет в BUHLO.emit (п. 4) и с какими аргументами.
 *
 * 4. СОБЫТИЯ. В игровом цикле каждый кадр вызывай:
 *        BUHLO.emit('update', dt, time);     // dt — секунды с прошлого кадра
 *    Желательно ещё (и опиши их в about):
 *        BUHLO.emit('kill', enemy);  BUHLO.emit('hit', target, damage);  BUHLO.emit('spawn', obj);
 *        BUHLO.emit('levelup', level);  BUHLO.emit('respawn');
 *    Моды подписываются через BUHLO.on(...) и добавляют своё поведение.
 *
 * 5. ВВОД. Пока открыт чат BUHLO, клавиши и касания по его панели не доходят до игры — он гасит их сам.
 *    Если игра ловит ввод на фазе capture (addEventListener(..., true)) — пропускай события,
 *    у которых e.composedPath() содержит элемент с id "buhlo-root". На ПК окно BUHLO открывается и клавишей F2.
 *
 * 6. ПРОВЕРКА. Открой игру, нажми кнопку BUHLO и напиши: «что ты видишь в игре?» — он изучит game и расскажет.
 *    Для отладки есть BUHLO.inspect('Object.keys(game)') и BUHLO.run('код') прямо из консоли.
 *
 * ================= API, доступное коду, который пишет BUHLO =================
 *   game                 — объект из init
 *   THREE                — game.THREE или window.THREE, если есть
 *   BUHLO.on(ev, fn)     — подписка на событие игры; возвращает функцию отписки
 *   BUHLO.off(ev, fn), BUHLO.emit(ev, ...args)
 *   BUHLO.say(text)      — сообщение игроку в чат BUHLO
 *   BUHLO.mem            — объект для общих данных между модами (живёт до перезагрузки)
 */
(function () {
  'use strict';
  if (window.BUHLO && window.BUHLO.__v) return;

  const AF = Object.getPrototypeOf(async function () {}).constructor;
  const hooks = {}, errs = new WeakMap();
  let cfg = null, ui = null, mods = [], store = null, sample = null, dict = null, busy = null, hist = [], started = false;

  const API = {
    __v: 1, mem: {},
    on(ev, fn) { if (typeof fn !== 'function') throw new Error('BUHLO.on: нужна функция'); (hooks[ev] = hooks[ev] || []).push(fn); return () => API.off(ev, fn); },
    off(ev, fn) { if (hooks[ev]) hooks[ev] = hooks[ev].filter(f => f !== fn); },
    emit(ev, ...a) {
      const l = hooks[ev]; if (!l) return;
      for (const f of l.slice()) {
        try { f(...a); } catch (e) {
          const n = (errs.get(f) || 0) + 1; errs.set(f, n);
          if (n >= 5) { API.off(ev, f); act('Отключил сломанное поведение (' + ev + '): ' + msg(e), true); }
        }
      }
    },
    say(t) { add('a', String(t)); },
    init, open, close,
    ask(t) { open(); send(String(t)); },
    run: code => exec(code),
    inspect: expr => exec('return (' + expr + '\n)').then(show)
  };
  window.BUHLO = API;

  const msg = e => (e && (e.message || e.code)) ? String(e.message || e.code) : String(e);
  function exec(code) {
    const g = cfg ? cfg.game : {};
    const fn = new AF('game', 'BUHLO', 'THREE', String(code));
    return fn(g, API, (g && g.THREE) || window.THREE);
  }

  /* ---------- Compact view of any value, for the AI ---------- */
  function brief(v, d) {
    if (v === null || v === undefined) return v === null ? null : 'undefined';
    const t = typeof v;
    if (t === 'number') return Number.isFinite(v) ? Math.round(v * 1000) / 1000 : String(v);
    if (t === 'string') return v.length > 300 ? v.slice(0, 300) + '…' : v;
    if (t === 'boolean') return v;
    if (t === 'bigint' || t === 'symbol') return String(v);
    if (t === 'function') return 'ƒ ' + (v.name || '') + '(' + v.length + ')';
    try {
      if (v.isVector3 || v.isVector2 || v.isEuler) { const o = {}; for (const k of ['x', 'y', 'z']) if (k in v) o[k] = brief(v[k], 0); return o; }
      if (v.isColor) return '#' + v.getHexString();
      if (typeof Node !== 'undefined' && v instanceof Node) return '[HTML ' + (v.nodeName || '') + (v.id ? '#' + v.id : '') + ']';
      if (d <= 0) {
        if (Array.isArray(v)) return '[массив из ' + v.length + ']';
        if (v.isObject3D) return '[' + v.type + (v.name ? ' "' + v.name + '"' : '') + ']';
        const ks = Object.keys(v); return '{' + ks.slice(0, 12).join(', ') + (ks.length > 12 ? ', …' : '') + '}';
      }
      if (Array.isArray(v)) { const a = v.slice(0, 20).map(x => brief(x, d - 1)); if (v.length > 20) a.push('… ещё ' + (v.length - 20)); return a; }
      if (v instanceof Map) return { Map: v.size, keys: [...v.keys()].slice(0, 20).map(String) };
      if (v instanceof Set) return { Set: v.size };
      if (v.isObject3D) return { type: v.type, name: v.name, position: brief(v.position, 1), rotation: brief(v.rotation, 1), scale: brief(v.scale, 1), visible: v.visible, children: v.children.length, userData: brief(v.userData, d - 1) };
      const o = {}; let i = 0;
      for (const k in v) { if (i++ >= 40) { o['…'] = 'ещё поля'; break; } try { o[k] = brief(v[k], d - 1); } catch (e) { o[k] = '?'; } }
      const p = Object.getPrototypeOf(v);
      if (p && p !== Object.prototype) {
        const ms = Object.getOwnPropertyNames(p).filter(k => k !== 'constructor').slice(0, 25);
        if (ms.length) o['(методы)'] = ms.join(', ');
      }
      return o;
    } catch (e) { return '[' + t + ']'; }
  }
  function show(v) {
    let s; try { s = JSON.stringify(brief(v, 3)); } catch (e) { s = String(v); }
    if (s === undefined) s = String(v);
    return s.length > 4000 ? s.slice(0, 4000) + '…(обрезано)' : s;
  }

  /* ---------- Запасной путь: без claude.ai (сайт игры, ярлык на экране «Домой») — прямо в Claude API по ключу игрока ---------- */
  const C = () => window.claude;
  const KEYK = 'buhlo-apikey';
  const apiKey = () => { try { return localStorage.getItem(KEYK) || ''; } catch (e) { return ''; } };
  let sdkP = null, apiMode = false;
  function loadSDK() {
    return sdkP || (sdkP = new Promise((res, rej) => {
      if (window.AnthropicSDK) return res(window.AnthropicSDK);
      const sc = document.createElement('script'); sc.src = 'anthropic-sdk.js';
      sc.onload = () => window.AnthropicSDK ? res(window.AnthropicSDK) : rej(new Error('библиотека Claude не загрузилась'));
      sc.onerror = () => { sdkP = null; rej(new Error('не удалось загрузить библиотеку Claude (нет интернета?)')); };
      document.head.appendChild(sc);
    }));
  }
  function apiSample() {
    const f = async (input, o = {}) => {
      const key = apiKey(); if (!key) { const e = new Error('нет ключа API'); e.code = 'no_key'; throw e; }
      const A = await loadSDK(), client = new A({ apiKey: key, dangerouslyAllowBrowser: true });
      const messages = typeof input === 'string' ? [{ role: 'user', content: input }] : input.map(m => ({ role: m.role, content: m.content }));
      const tl = (o.tools || []).map(t => ({ name: t.name, description: t.description, input_schema: t.inputSchema || { type: 'object', properties: {} } }));
      if (o.webSearch) tl.push({ type: 'web_search_20260318', name: 'web_search' });
      const effort = o.effort || (o.modelTier === 'quick' ? 'low' : 'medium');
      let text = ''; const sources = [];
      for (let step = 0; step < 24; step++) {
        const st = client.beta.messages.stream({
          model: o.model || 'claude-opus-5-5', max_tokens: 32000, messages, ...(tl.length ? { tools: tl } : {}),
          thinking: { type: 'adaptive' }, output_config: { effort },
          betas: ['server-side-fallback-2026-07-01'], fallbacks: 'default'
        }, { signal: o.signal });
        let turn = '';
        st.on('text', d => { turn += d; if (o.onText) o.onText({ text: (text ? text + '\n\n' : '') + turn, delta: d }); });
        const res = await st.finalMessage();
        messages.push({ role: 'assistant', content: res.content });
        for (const b of res.content) if (b.type === 'web_search_tool_result' && Array.isArray(b.content)) for (const r of b.content) if (r && r.url) sources.push({ url: r.url, title: r.title || r.url });
        if (turn) text = text ? text + '\n\n' + turn : turn;
        if (res.stop_reason === 'pause_turn') continue;
        if (res.stop_reason === 'refusal') { text = text || 'Claude отказался выполнять этот запрос.'; break; }
        if (res.stop_reason === 'max_tokens') { text = text || 'Ответ получился слишком длинным, попробуй попросить короче.'; break; }
        if (res.stop_reason !== 'tool_use') break;
        const results = [];
        for (const b of res.content) if (b.type === 'tool_use') {
          const t = (o.tools || []).find(x => x.name === b.name); let content, isErr = false;
          try { if (!t) throw new Error('нет такого инструмента: ' + b.name); content = String(await t.execute(b.input || {})); } catch (e) { content = 'Ошибка: ' + msg(e); isErr = true; }
          results.push({ type: 'tool_result', tool_use_id: b.id, content, is_error: isErr });
        }
        messages.push({ role: 'user', content: results });
      }
      return { text, truncated: false, sources };
    };
    f.limits = async () => ({ webSearch: true });
    return f;
  }
  function keyForm(note) {
    if (!ui) return;
    const box = el('div', 'a m'); box.append(el('div', '', note || 'Здесь нет связи с claude.ai, поэтому я работаю напрямую через Claude API. Вставь свой ключ API: его создают на platform.claude.com → API keys (это отдельный от подписки счёт, запросы платные). Ключ хранится только на этом устройстве.'));
    const row = el('div', 'kf'), inp = document.createElement('input'); inp.type = 'password'; inp.placeholder = 'sk-ant-…'; inp.autocomplete = 'off'; inp.value = apiKey();
    const sv = el('button', '', 'Сохранить'); sv.type = 'button';
    sv.addEventListener('click', () => { const v = inp.value.trim(); try { v ? localStorage.setItem(KEYK, v) : localStorage.removeItem(KEYK); } catch (e) {} box.remove(); act(v ? 'Ключ сохранён. Пиши, что сделать!' : 'Ключ удалён'); });
    row.append(inp, sv); box.append(row); ui.log.append(box); scroll(); setTimeout(() => inp.focus(), 50);
  }

  /* ---------- Storage for mods: account (db) or this browser ---------- */
  const use = n => { const c = C(); return c && typeof c.use === 'function' ? Promise.resolve(c.use(n)).catch(() => null) : Promise.resolve(null); };
  function localStore(key) {
    const rd = () => { try { return JSON.parse(localStorage.getItem(key)) || []; } catch (e) { return []; } };
    const wr = a => { try { localStorage.setItem(key, JSON.stringify(a)); } catch (e) {} };
    return {
      kind: 'local', load: async () => rd(),
      put: async m => { wr([...rd().filter(x => x.id !== m.id), m]); },
      del: async id => { wr(rd().filter(x => x.id !== id)); }
    };
  }
  function dbStore(db, uid, gid) {
    const col = 'data/users/' + uid + '/lists/buhlo-mods-' + gid;
    return {
      kind: 'db',
      load: async () => { const s = await db.collection(col).get(); return s.docs.map(d => ({ ...d.data() })).filter(m => m && m.id && typeof m.code === 'string'); },
      put: m => db.doc(col + '/' + m.id).set({ id: m.id, title: m.title, code: m.code, on: !!m.on, t: m.t }),
      del: id => db.doc(col + '/' + id).delete()
    };
  }
  async function openStore(gid) {
    try {
      const [db, us] = await Promise.all([use('db'), use('user')]);
      const uid = us && await us.id();
      if (db && uid) return dbStore(db, String(uid), gid);
    } catch (e) {}
    return localStore('buhlo-mods:' + gid);
  }
  async function applyMods() {
    for (const m of mods.filter(x => x.on).sort((a, b) => a.t - b.t)) {
      try { await exec(m.code); m.err = ''; } catch (e) { m.err = msg(e); act('Мод «' + m.title + '» не запустился: ' + m.err, true); }
    }
    drawMods();
  }

  /* ---------- UI ---------- */
  const FACE = '<svg viewBox="0 0 200 200" aria-hidden="true"><path d="M100 16c50 0 80 32 80 80s-32 84-80 84-80-36-80-84 30-80 80-80z" fill="#fff"/><ellipse cx="74" cy="90" rx="17" ry="21" fill="#141110"/><ellipse cx="128" cy="90" rx="17" ry="21" fill="#141110"/><circle cx="80" cy="84" r="6" fill="#fff"/><circle cx="134" cy="84" r="6" fill="#fff"/><path d="M70 128c17 18 45 18 62 0" fill="none" stroke="#141110" stroke-width="9" stroke-linecap="round"/></svg>';
  const CSS = `
:host{all:initial}
*{box-sizing:border-box}
.fab,.pan{font:15px/1.45 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;color:#f5f1ee}
.fab{position:fixed;z-index:2147483000;width:56px;height:56px;border-radius:50%;border:0;padding:0;background:#ff4b2b;display:grid;place-items:center;cursor:pointer;box-shadow:0 4px 16px rgba(0,0,0,.5),0 0 0 3px rgba(255,255,255,.18);transform:translateY(-50%);-webkit-tap-highlight-color:transparent}
.fab svg{width:40px;height:40px}
.fab:focus-visible,.b:focus-visible,.t:focus-visible,.x:focus-visible{outline:3px solid #fff;outline-offset:2px}
.pan{position:fixed;z-index:2147483001;top:8px;bottom:8px;width:min(400px,calc(100vw - 16px));display:flex;flex-direction:column;background:rgba(20,17,16,.97);border:1px solid #3d322e;border-radius:16px;box-shadow:0 10px 40px rgba(0,0,0,.65);overflow:hidden}
[hidden]{display:none!important}
.hd{display:flex;align-items:center;gap:6px;padding:6px 6px 6px 10px;background:#ff4b2b;color:#fff;flex:none}
.hd svg{width:30px;height:30px;flex:none}
.hd b{font-weight:800;letter-spacing:.03em;font-size:16px}
.hd small{flex:1;font-size:12px;opacity:.9;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.t{min-height:36px;padding:0 10px;border:0;border-radius:10px;background:rgba(255,255,255,.18);color:#fff;font:700 13px system-ui,sans-serif;cursor:pointer}
.t[aria-pressed=true]{background:#fff;color:#ff4b2b}
.x{width:40px;height:40px;border:0;border-radius:10px;background:transparent;color:#fff;font:700 22px/1 system-ui;cursor:pointer}
.log,.mods{flex:1;overflow-y:auto;touch-action:pan-y;overscroll-behavior:contain;padding:10px;display:flex;flex-direction:column;gap:8px;-webkit-user-select:text;user-select:text}
.m{max-width:90%;padding:8px 12px;border-radius:14px;white-space:pre-wrap;overflow-wrap:anywhere}
.u{align-self:flex-end;background:#ff4b2b;color:#fff;border-bottom-right-radius:4px}
.a{align-self:flex-start;background:#2c2422;border-bottom-left-radius:4px}
.act{align-self:flex-start;font-size:13px;color:#ffb3a1;padding:0 4px}
.act.bad{color:#ff8f8f}
.hint{color:#b5a8a1;font-size:14px}
.chips{display:flex;flex-wrap:wrap;gap:6px}
.chips button{border:1px solid #4a3d38;background:transparent;color:#f5f1ee;border-radius:16px;min-height:36px;padding:0 12px;font:600 13px system-ui,sans-serif;cursor:pointer}
.row{display:flex;gap:6px;padding:8px;border-top:1px solid #3d322e;align-items:flex-end;flex:none}
textarea{flex:1;min-width:0;resize:none;border:1px solid #3d322e;background:#1d1816;color:#f5f1ee;border-radius:12px;padding:10px;font:16px/1.35 system-ui,sans-serif;max-height:110px;outline:none;-webkit-user-select:text;user-select:text}
textarea:focus{border-color:#ff4b2b}
.b{width:44px;height:44px;border-radius:50%;border:0;display:grid;place-items:center;background:#2c2422;color:#f5f1ee;flex:none;cursor:pointer;padding:0}
.b svg{width:22px;height:22px}
.b.on{background:#ff4b2b;color:#fff}
.go{background:#ff4b2b;color:#fff}
.go.stop{background:#f5f1ee;color:#141110}
.mod{display:flex;align-items:center;gap:8px;padding:8px 10px;border:1px solid #3d322e;border-radius:12px}
.mod div{flex:1;min-width:0}
.mod b{display:block;font-weight:700;overflow-wrap:anywhere}
.mod small{display:block;color:#ff8f8f;font-size:12px;overflow-wrap:anywhere}
.mod.off b{opacity:.5;text-decoration:line-through}
.mod button,.rl{min-height:36px;padding:0 10px;border-radius:10px;border:1px solid #4a3d38;background:transparent;color:#f5f1ee;font:700 13px system-ui,sans-serif;cursor:pointer}
.rl{background:#ff4b2b;border-color:#ff4b2b;color:#fff;min-height:44px;margin-top:4px}
.dots{display:flex;gap:5px;padding:6px 2px}.dots i{width:8px;height:8px;border-radius:50%;background:#ff4b2b;animation:bo 1s infinite}
.dots i:nth-child(2){animation-delay:.15s}.dots i:nth-child(3){animation-delay:.3s}
@keyframes bo{0%,80%,100%{opacity:.3}40%{opacity:1}}
.hd{cursor:move;touch-action:none;user-select:none;-webkit-user-select:none}
.t.th[aria-pressed=true]{background:#ffd24a;color:#3a1a00}
.rs{position:absolute;right:0;bottom:0;width:30px;height:30px;cursor:nwse-resize;touch-action:none;z-index:2;background:linear-gradient(135deg,transparent 50%,rgba(255,75,43,.85) 50%,rgba(255,75,43,.85) 58%,transparent 58%,transparent 70%,rgba(255,75,43,.85) 70%,rgba(255,75,43,.85) 78%,transparent 78%)}
.fab{touch-action:none}
.src{align-self:flex-start;font-size:12px;display:flex;flex-direction:column;gap:2px;padding:0 4px}
.src a{color:#ffb3a1;overflow-wrap:anywhere}
.kf{display:flex;gap:6px;margin-top:8px}.kf input{flex:1;min-width:0;border:1px solid #4a3d38;background:#1d1816;color:#f5f1ee;border-radius:10px;padding:8px;font:16px system-ui}
.kf button{border:0;border-radius:10px;background:#ff4b2b;color:#fff;font:700 13px system-ui;padding:0 12px;min-height:40px}
@media (prefers-reduced-motion:reduce){.dots i{animation:none}}`;
  const HTML = `
<button class="fab" id="fab" type="button" aria-label="Открыть BUHLO" title="BUHLO (F2)">${FACE}</button>
<section class="pan" id="pan" hidden role="dialog" aria-label="BUHLO">
  <div class="hd">${FACE}<b>BUHLO</b><small id="st">меняю игру на лету</small>
    <button class="t" id="key" type="button" title="Ключ Claude API" hidden>🔑</button><button class="t th" id="th" type="button" aria-pressed="false" title="Думать дольше и глубже">🧠</button><button class="t" id="tc" type="button" aria-pressed="true">Чат</button><button class="t" id="tm" type="button" aria-pressed="false">Моды</button>
    <button class="x" id="x" type="button" aria-label="Закрыть">×</button></div>
  <div class="log" id="log" aria-live="polite"></div>
  <div class="mods" id="mods" hidden></div>
  <form class="row" id="f">
    <textarea id="q" rows="1" placeholder="Что добавить в игру?" aria-label="Что добавить в игру"></textarea>
    <button class="b" id="mic" type="button" aria-label="Сказать голосом" hidden><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg></button>
    <button class="b go" id="go" type="submit" aria-label="Отправить"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19V5M5 12l7-7 7 7"/></svg></button>
  </form>
  <div class="rs" id="rs" aria-label="Изменить размер"></div>
</section>`;
  const SEND_ICON = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M12 19V5M5 12l7-7 7 7"/></svg>';
  const STOP_ICON = '<svg viewBox="0 0 24 24"><rect x="6" y="6" width="12" height="12" rx="2.5" fill="currentColor"/></svg>';
  const IDEAS = ['Что ты видишь в игре?', 'Дай мне 1000 золота', 'Добавь нового босса рядом со мной', 'Сделай мне огненный меч'];

  function build() {
    const host = document.createElement('div');
    host.id = 'buhlo-root';
    (document.body || document.documentElement).appendChild(host);
    const r = host.attachShadow({ mode: 'open' });
    r.innerHTML = '<style>' + CSS + '</style>' + HTML;
    // keep game controls from reacting to anything inside BUHLO
    for (const ev of ['keydown', 'keyup', 'keypress', 'pointerdown', 'pointermove', 'pointerup', 'mousedown', 'mouseup', 'click', 'dblclick', 'touchstart', 'touchmove', 'touchend', 'wheel', 'contextmenu'])
      host.addEventListener(ev, e => e.stopPropagation());
    const $ = id => r.getElementById(id);
    const u = { host, r, $, fab: $('fab'), pan: $('pan'), log: $('log'), mods: $('mods'), q: $('q'), go: $('go'), st: $('st'), mic: $('mic') };
    const p = cfg.place || { left: '12px', top: '42%' };
    for (const k of ['left', 'right', 'top', 'bottom']) if (p[k] != null) u.fab.style[k] = p[k];
    u.fab.addEventListener('click', e => { if (u.fabMoved) { u.fabMoved = false; e.preventDefault(); return; } open(); });
    layout(u, p);
    const th = $('th'); th.setAttribute('aria-pressed', String(!!u.L.think));
    th.addEventListener('click', () => { u.L.think = !u.L.think; th.setAttribute('aria-pressed', String(u.L.think)); saveL(u); act(u.L.think ? 'Режим «думать» включён: отвечаю дольше, но умнее' : 'Режим «думать» выключен'); });
    $('x').addEventListener('click', close);
    $('tc').addEventListener('click', () => tab('chat'));
    $('tm').addEventListener('click', () => tab('mods'));
    $('f').addEventListener('submit', e => { e.preventDefault(); if (busy) { busy.abort(); return; } send(); });
    u.q.addEventListener('keydown', e => {
      if (e.key === 'Escape') { close(); return; }
      if (e.key === 'Enter' && !e.shiftKey && !e.isComposing && !matchMedia('(pointer:coarse)').matches) { e.preventDefault(); if (!busy) send(); }
    });
    u.q.addEventListener('input', grow);
    return u;
  }
  /* ---------- окно: перетаскивание, размер, позиция кнопки (запоминаются) ---------- */
  const LKEY = () => 'buhlo-ui:' + cfg.id;
  function saveL(u) { try { localStorage.setItem(LKEY(), JSON.stringify(u.L)); } catch (e) {} }
  const clampN = (v, a, b) => Math.max(a, Math.min(b, v));
  function placePan(u) {
    const L = u.L, vw = innerWidth, vh = innerHeight;
    const w = clampN(L.w || Math.min(400, vw - 16), Math.min(320, vw - 8), vw - 8), h = clampN(L.h || vh - 16, 200, vh - 8);
    const x = clampN(L.x != null ? L.x : (u.side === 'right' ? vw - w - 8 : 8), 4 - w + 80, vw - 80), y = clampN(L.y != null ? L.y : 8, 0, vh - 44);
    const hh = Math.max(160, Math.min(h, vh - y - 4)), ww = Math.min(w, vw - Math.max(0, x) - 4);
    Object.assign(u.pan.style, { left: x + 'px', top: y + 'px', width: Math.max(Math.min(320, vw - 8), ww) + 'px', height: hh + 'px', right: 'auto', bottom: 'auto' });
  }
  function placeFab(u) { if (u.L.fx == null) return; Object.assign(u.fab.style, { left: clampN(u.L.fx, 0, innerWidth - 56) + 'px', top: clampN(u.L.fy, 28, innerHeight - 28) + 'px', right: 'auto', bottom: 'auto' }); }
  function drag(elm, onMove, onEnd) {
    elm.addEventListener('pointerdown', e => {
      if (e.button > 0) return; const sx = e.clientX, sy = e.clientY; let moved = false;
      try { elm.setPointerCapture(e.pointerId); } catch (er) {}
      const mv = ev => { const dx = ev.clientX - sx, dy = ev.clientY - sy; if (!moved && Math.hypot(dx, dy) < 6) return; if (!moved) { moved = true; onMove(0, 0, true); } ev.preventDefault(); onMove(dx, dy, false); };
      const up = () => { elm.removeEventListener('pointermove', mv); elm.removeEventListener('pointerup', up); elm.removeEventListener('pointercancel', up); onEnd(moved); };
      elm.addEventListener('pointermove', mv); elm.addEventListener('pointerup', up); elm.addEventListener('pointercancel', up);
    });
  }
  function layout(u, p) {
    try { u.L = JSON.parse(localStorage.getItem(LKEY())) || {}; } catch (e) { u.L = {}; }
    u.side = p.right != null ? 'right' : 'left'; placePan(u); placeFab(u);
    addEventListener('resize', () => { placePan(u); placeFab(u); });
    const hd = u.r.querySelector('.hd'); let b0;
    // шапка двигает окно (кнопки в шапке нажимаются как обычно)
    hd.addEventListener('pointerdown', e => { if (e.target.closest('button')) e.stopImmediatePropagation(); }, true);
    drag(hd, (dx, dy, st) => { if (st) { const r = u.pan.getBoundingClientRect(); b0 = [r.left, r.top]; } else { u.L.x = b0[0] + dx; u.L.y = b0[1] + dy; placePan(u); } }, m => { if (m) saveL(u); });
    // уголок меняет размер
    drag(u.$('rs'), (dx, dy, st) => { if (st) { const r = u.pan.getBoundingClientRect(); b0 = [r.width, r.height, r.left, r.top]; u.L.x = b0[2]; u.L.y = b0[3]; } else { u.L.w = b0[0] + dx; u.L.h = b0[1] + dy; placePan(u); } }, m => { if (m) saveL(u); });
    // кнопку BUHLO можно утащить в любое место
    drag(u.fab, (dx, dy, st) => { if (st) { const r = u.fab.getBoundingClientRect(); b0 = [r.left, r.top + r.height / 2]; } else { u.L.fx = b0[0] + dx; u.L.fy = b0[1] + dy; placeFab(u); } }, m => { if (m) { u.fabMoved = true; saveL(u); } });
  }
  function grow() { ui.q.style.height = 'auto'; ui.q.style.height = Math.min(ui.q.scrollHeight, 110) + 'px'; }
  function tab(w) {
    ui.$('tc').setAttribute('aria-pressed', String(w === 'chat')); ui.$('tm').setAttribute('aria-pressed', String(w === 'mods'));
    ui.log.hidden = w !== 'chat'; ui.$('f').hidden = w !== 'chat'; ui.mods.hidden = w !== 'mods';
    if (w === 'mods') drawMods();
  }
  function open() {
    if (!ui) return;
    try { if (document.pointerLockElement) document.exitPointerLock(); } catch (e) {}
    if (ui.pan.hidden) { ui.pan.hidden = false; ui.fab.hidden = true; try { cfg.pause && cfg.pause(); } catch (e) {} }
    if (!ui.welcomed) { ui.welcomed = true; welcome(); }
    if (!matchMedia('(pointer:coarse)').matches) setTimeout(() => ui.q.focus(), 50);
  }
  function close() {
    if (!ui || ui.pan.hidden) return;
    ui.pan.hidden = true; ui.fab.hidden = false; ui.q.blur();
    try { cfg.resume && cfg.resume(); } catch (e) {}
  }
  const el = (t, c, x) => { const e = document.createElement(t); if (c) e.className = c; if (x != null) e.textContent = x; return e; };
  function scroll() { ui.log.scrollTop = ui.log.scrollHeight; }
  function add(role, text) { if (!ui) return null; const e = el('div', 'm ' + (role === 'user' ? 'u' : 'a'), text); ui.log.append(e); scroll(); return e; }
  function act(text, bad) { if (!ui) return; ui.log.append(el('div', 'act' + (bad ? ' bad' : ''), '▸ ' + text)); scroll(); }
  function welcome() {
    if (apiMode && !apiKey()) keyForm();
    add('a', apiMode && !apiKey() ? 'Как вставишь ключ — я готов.' : sample === null && started ? 'Не могу связаться с Claude: разрешение не дано или это приложение не даёт играм обращаться к Claude. Открой игру по ссылке claude.ai в браузере (Safari) и разреши доступ, когда спросят.' :
      'Йо! Я BUHLO. Скажи, что добавить или поменять в игре, — сделаю прямо сейчас.');
    const c = el('div', 'chips');
    IDEAS.forEach(t => { const b = el('button', '', t); b.type = 'button'; b.addEventListener('click', () => send(t)); c.append(b); });
    ui.log.append(c);
  }
  function setBusy(on) { ui.go.classList.toggle('stop', on); ui.go.innerHTML = on ? STOP_ICON : SEND_ICON; ui.go.setAttribute('aria-label', on ? 'Остановить' : 'Отправить'); ui.st.textContent = on ? 'колдую…' : 'меняю игру на лету'; }
  function drawMods() {
    if (!ui) return;
    const box = ui.mods; box.textContent = '';
    if (!mods.length) { box.append(el('p', 'hint', 'Тут будут постоянные изменения, которые BUHLO добавил в игру. Пока пусто.')); return; }
    box.append(el('p', 'hint', 'Выключенные и удалённые моды пропадут после перезапуска игры.' + (store && store.kind === 'local' ? ' Моды хранятся в этом браузере.' : '')));
    mods.slice().sort((a, b) => a.t - b.t).forEach(m => {
      const row = el('div', 'mod' + (m.on ? '' : ' off')), info = el('div');
      info.append(el('b', '', m.title)); if (m.err) info.append(el('small', '', 'Ошибка: ' + m.err));
      const tg = el('button', '', m.on ? 'Выкл' : 'Вкл'); tg.type = 'button';
      tg.addEventListener('click', async () => { m.on = !m.on; try { await store.put(m); } catch (e) {} drawMods(); });
      const del = el('button', '', 'Удалить'); del.type = 'button';
      del.addEventListener('click', async () => {
        if (del.dataset.sure !== '1') { del.dataset.sure = '1'; del.textContent = 'Точно?'; return; }
        mods = mods.filter(x => x !== m); try { await store.del(m.id); } catch (e) {} drawMods();
      });
      row.append(info, tg, del); box.append(row);
    });
    const rl = el('button', 'rl', 'Перезапустить игру'); rl.type = 'button';
    rl.addEventListener('click', () => { try { location.reload(); } catch (e) {} });
    box.append(rl);
  }

  /* ---------- Brain ---------- */
  function sys() {
    const list = mods.filter(m => m.on).map(m => '- ' + m.title).join('\n') || '(пока нет)';
    return 'Ты — BUHLO, ИИ, встроенный прямо в игру «' + (cfg.name || cfg.id) + '». Игрок во время игры просит что-то добавить или изменить — ты СРАЗУ делаешь это кодом через инструмент run, а не объясняешь, как сделать.\n\n' +
      'Описание игры от разработчика:\n' + (cfg.about || '(описания нет — сначала изучи game через inspect)') + '\n\n' +
      'В коде (инструменты run и inspect) доступны:\n' +
      '- game — объект игры с живыми ссылками; THREE — если игра на three.js;\n' +
      '- BUHLO.on(событие, fn) — подписка на события игры, например BUHLO.on("update", (dt, time) => {...}) — код каждый кадр; возвращает функцию отписки;\n' +
      '- BUHLO.say(текст) — написать игроку; BUHLO.mem — общий объект для данных модов;\n' +
      '- код выполняется как тело async-функции: можно await и return.\n' +
      (canSearch || apiMode ? '- инструмент web_search — поиск в интернете, когда нужны факты, которых ты не знаешь.\n' : '') + '\n' +
      'Как работать:\n' +
      '1. Не знаешь, как что-то устроено, — сначала inspect (например Object.keys(game) или game.player). Не выдумывай имена полей.\n' +
      '2. Делай через run. Постоянные вещи (новый враг, предмет, оружие, скин, транспорт, механика, здание) — keep: true: такой мод выполняется заново при каждом запуске игры. Разовые действия (выдать золото, вылечить, телепорт, заспавнить прямо сейчас) — keep: false.\n' +
      '3. Код мода с keep: true должен сам работать на свежезапущенной игре и не зависеть от разового кода из этого чата.\n' +
      '4. Не ломай игру: основные функции не перезаписывай целиком — оборачивай (сохрани старую, вызови её внутри новой). Никаких бесконечных циклов и тяжёлых операций каждый кадр.\n' +
      '5. Новое делай в стиле игры и ставь рядом с игроком, чтобы он сразу увидел.\n' +
      '6. Ошибка — исправь и повтори (до 3 попыток). Не получилось — честно скажи почему.\n' +
      '7. В конце — 1–3 короткие фразы по-русски: что сделал и как этим пользоваться. Код в ответ не вставляй.\n\n' +
      'Уже включённые моды:\n' + list + '\n\n' +
      'Характер: свой в доску, коротко, с юмором. Отвечай на языке игрока (по умолчанию русский).';
  }
  let canSearch = false;
  function tools() {
    const t = [];
    if (canSearch) t.push({
      name: 'web_search',
      description: 'Найти в интернете свежие факты (вики игр, характеристики, рецепты, справку по three.js и т.п.). Возвращает краткий ответ и ссылки.',
      inputSchema: { type: 'object', properties: { query: { type: 'string', description: 'Что искать' } }, required: ['query'] },
      execute: async inp => {
        const q = String(inp && inp.query || '').slice(0, 300); act('Ищу в интернете: ' + q);
        const r = await sample('Найди в интернете и ответь кратко (до 1200 символов), по делу: ' + q, { webSearch: true, modelTier: 'default', cache: false });
        const src = (r && r.sources || []).filter(s => /^https?:\/\//.test(s.url)).slice(0, 5);
        if (src.length && ui) { const box = el('div', 'src'); src.forEach(s => { const a = el('a', '', s.title || s.url); a.href = s.url; a.target = '_blank'; a.rel = 'noopener'; box.append(a); }); ui.log.append(box); scroll(); }
        return String(r && r.text || '').slice(0, 2000) + (src.length ? '\nИсточники: ' + src.map(s => s.url).join(' ') : '');
      }
    });
    return t.concat([
      {
        name: 'inspect',
        description: 'Посмотреть, что сейчас в игре: вычисляет JS-выражение (доступны game, BUHLO, THREE) и возвращает краткий JSON. Используй перед изменениями, чтобы узнать устройство объектов.',
        inputSchema: { type: 'object', properties: { expression: { type: 'string', description: 'JS-выражение, например Object.keys(game) или game.player' } }, required: ['expression'] },
        execute: async inp => { const x = String(inp && inp.expression || ''); act('Смотрю: ' + (x.length > 60 ? x.slice(0, 60) + '…' : x)); return show(await exec('return (' + x + '\n)')); }
      },
      {
        name: 'run',
        description: 'Выполнить JS-код прямо в игре сейчас (тело async-функции; доступны game, BUHLO, THREE). Если код упадёт, вернётся текст ошибки — исправь и повтори.',
        inputSchema: {
          type: 'object', required: ['title', 'code', 'keep'],
          properties: {
            title: { type: 'string', description: 'Короткое название по-русски, например «Огненный меч»' },
            code: { type: 'string', description: 'JS-код' },
            keep: { type: 'boolean', description: 'true — сохранить как мод и применять при каждом запуске игры; false — разовое действие' }
          }
        },
        execute: async inp => {
          const title = String(inp && inp.title || 'Изменение').slice(0, 80), code = String(inp && inp.code || ''), keep = !!(inp && inp.keep);
          act('Делаю: ' + title);
          let v;
          try { v = await exec(code); } catch (e) { act('Не вышло: ' + msg(e), true); throw new Error('Ошибка выполнения: ' + msg(e)); }
          if (keep) {
            const m = { id: Date.now().toString(36) + Math.random().toString(36).slice(2, 7), title, code, on: true, t: Date.now() };
            mods.push(m);
            try { await store.put(m); act('Сохранил мод: ' + title); } catch (e) { act('Сработало, но мод не сохранился: ' + msg(e), true); }
          } else act('Готово: ' + title);
          return 'Выполнено' + (keep ? ', сохранено как мод' : '') + (v !== undefined ? '. Результат: ' + show(v) : '');
        }
      }
    ]);
  }
  function errText(e) {
    const c = e && e.code;
    return c === 'rate_limited' ? 'Лимит запросов — подожди немного.' : c === 'not_granted' ? 'Нужно разрешить игре обращаться к Claude.' : 'Ошибка: ' + msg(e);
  }
  async function send(given) {
    if (!ui || busy) return;
    const text = String(given != null ? given : ui.q.value).trim(); if (!text) return;
    if (given == null) { ui.q.value = ''; grow(); }
    add('user', text);
    if (apiMode && !apiKey()) { keyForm('Сначала нужен ключ Claude API (platform.claude.com → API keys). Вставь его сюда, он останется только на этом устройстве.'); return; }
    if (!sample) { add('a', sample === null && started ? 'Нет связи с Claude: открой игру по ссылке claude.ai в браузере и разреши доступ, когда спросят.' : 'Секунду, подключаюсь…'); return; }
    hist.push({ role: 'user', content: text });
    const wait = el('div', 'dots'); wait.append(el('i'), el('i'), el('i')); ui.log.append(wait); scroll();
    let bubble = null;
    const ac = new AbortController(); busy = ac; setBusy(true);
    const h = hist.slice(-12); while (h.length && h[0].role !== 'user') h.shift();
    const msgs = h.map((m, i) => ({ role: m.role, content: i === 0 ? '[Инструкции — игрок их не видит]\n' + sys() + '\n\n[Сообщение игрока]\n' + m.content : m.content }));
    let out = '';
    try {
      const r = await sample(msgs, {
        cache: false, signal: ac.signal, modelTier: cfg.modelTier || 'complex', tools: tools(), ...(apiMode ? { webSearch: true } : {}), ...(ui.L && ui.L.think ? { model: cfg.thinkModel || 'claude-opus-5-5', effort: 'high' } : {}),
        onText: ({ text: t }) => { if (!t) return; out = t; if (!bubble) { wait.remove(); bubble = add('a', ''); } bubble.textContent = t; scroll(); }
      });
      out = (r && r.text) || out;
      const src = (r && r.sources || []).filter(x => /^https?:\/\//.test(x.url)).filter((x, i, a) => a.findIndex(y => y.url === x.url) === i).slice(0, 5);
      if (src.length) { const box = el('div', 'src'); src.forEach(x => { const a = el('a', '', x.title || x.url); a.href = x.url; a.target = '_blank'; a.rel = 'noopener'; box.append(a); }); setTimeout(() => { ui.log.append(box); scroll(); }, 0); }
    } catch (e) {
      out = out || (e && e.text) || '';
      if (ac.signal.aborted) act('Остановлено');
      else if (apiMode && e && (e.status === 401 || e.code === 'no_key')) { act('Ключ API не подошёл', true); keyForm('Ключ не подошёл. Проверь его на platform.claude.com → API keys и вставь заново.'); }
      else if (apiMode && e && e.status === 429) act('Слишком много запросов или кончился лимит ключа, подожди немного.', true);
      else if (apiMode && e && (e.status === 400 && /credit|balance/i.test(msg(e)))) act('На счёте API закончились деньги: пополни баланс на platform.claude.com.', true);
      else act(errText(e), true);
    } finally { busy = null; setBusy(false); wait.remove(); }
    if (out) { if (!bubble) bubble = add('a', out); else bubble.textContent = out; hist.push({ role: 'assistant', content: out }); }
    else hist.pop();
    if (hist.length > 30) hist = hist.slice(-30);
  }

  /* ---------- Start ---------- */
  function init(c) {
    if (cfg) return API;
    if (!c || typeof c !== 'object') throw new Error('BUHLO.init: передай объект настроек');
    cfg = Object.assign({ id: 'game', game: {} }, c);
    cfg.id = String(cfg.id).replace(/[^\w-]/g, '_').slice(0, 60) || 'game';
    const start = () => {
      ui = build();
      addEventListener('keydown', e => {
        if (e.key === 'F2' || e.code === 'F2') { e.preventDefault(); ui.pan.hidden ? open() : close(); }
        else if (e.key === 'Escape' && !ui.pan.hidden) close();
      });
      if (!C()) { apiMode = true; sample = apiSample(); started = true; ui.$('key').hidden = false; ui.$('key').addEventListener('click', () => { tab('chat'); keyForm(); }); }
      else use('sample').then(async s => { sample = s; started = true; try { canSearch = !!(s && s.limits && (await s.limits()).webSearch); } catch (e) {} });
      use('dictation').then(d => {
        if (!d) return; dict = d; let base = ''; ui.mic.hidden = false;
        const join = (a, b) => a.trim() && b.trim() ? a.replace(/\s+$/, '') + ' ' + b.trim() : (a + b).trim();
        d.onState(({ state }) => ui.mic.classList.toggle('on', state === 'listening'));
        d.onPartial(({ text }) => { ui.q.value = join(base, text || ''); grow(); });
        d.onFinal(({ text }) => { base = join(base, text || ''); ui.q.value = base; grow(); });
        ui.mic.addEventListener('click', () => {
          if (ui.mic.classList.contains('on')) { d.stop().catch(() => {}); return; }
          base = ui.q.value; d.start().catch(e => { if (e && e.code === 'not_granted') ui.mic.hidden = true; });
        });
      });
      openStore(cfg.id).then(async s => {
        store = s;
        try { mods = await s.load(); } catch (e) { mods = []; }
        await applyMods();
      });
    };
    if (document.body) start(); else addEventListener('DOMContentLoaded', start, { once: true });
    return API;
  }
})();
