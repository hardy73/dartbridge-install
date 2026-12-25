// Kapitel, Suche, Sprachwechsel an gleicher Stelle, Weg-Auswahl und Kopieren. Ohne JavaScript steht alles untereinander.
{
  const $ = s => document.querySelector(s), all = (s, r = document) => [...r.querySelectorAll(s)];
  const chapters = all(".ch"), main = $("main"), menu = $("#menu"), small = matchMedia("(max-width:900px)");
  document.documentElement.classList.add("js");

  function show(first) {
    const id = decodeURIComponent(location.hash.slice(1)), el = id && document.getElementById(id);
    const ch = (el && el.closest(".ch")) || chapters[0];
    chapters.forEach(c => c.classList.toggle("on", c === ch));
    all(".toc a").forEach(a => a.getAttribute("href") === "#" + ch.id ? a.setAttribute("aria-current", "page") : a.removeAttribute("aria-current"));
    const o = $("#other"); o.href = o.href.split("#")[0] + (id ? "#" + id : "");
    if (small.matches) menu.open = false; else menu.open = true;
    if (el && el.tagName === "DETAILS") el.open = true;
    if (el && el !== ch) el.scrollIntoView(); else if (!first || id) scrollTo(0, 0);
  }
  addEventListener("hashchange", () => show(false)); small.addEventListener("change", () => show(false)); show(true);

  // Tabellen auf dem Handy: Spaltenname vor jede Zelle
  all("table.stack").forEach(t => { const h = all("thead th", t).map(x => x.textContent);
    all("tbody tr", t).forEach(r => [...r.cells].forEach((c, i) => { if (i) c.dataset.l = h[i]; })); });

  // Dein Weg
  const pick = $("#pick"), KEY = "dartbridgeWeg";
  try { const o = JSON.parse(localStorage.getItem(KEY) || "{}"); for (const k in o) { const r = all("#pick input").find(x => x.name === k && x.value === o[k]); if (r) r.checked = true; } } catch (e) {}
  function way() { const o = {}; all("input:checked", pick).forEach(i => o[i.name] = i.value);
    all("#way [data-src],#way [data-dev],#way [data-app]").forEach(e => { e.hidden = ["src", "dev", "app"].some(k => e.dataset[k] && e.dataset[k] !== o[k]); });
    try { localStorage.setItem(KEY, JSON.stringify(o)); } catch (e) {} }
  pick.addEventListener("change", way); way();

  all(".cp").forEach(b => { const t = b.textContent; b.onclick = async () => { try { await navigator.clipboard.writeText(b.parentNode.querySelector("code").textContent); b.textContent = main.dataset.ok; setTimeout(() => b.textContent = t, 1800); } catch (e) { getSelection().selectAllChildren(b.parentNode.querySelector("code")); } }; });

  // Suche: jeder Abschnitt (Überschrift bis zur nächsten) ist ein Treffer
  const idx = [], norm = s => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ß/g, "ss");
  for (const c of chapters) { let cur = {id: c.id, t: c.querySelector("h1").textContent, c: "", x: ""}; const name = cur.t; idx.push(cur);
    for (const e of c.children) { if (e.matches("nav,h1")) continue;
      if (e.matches("h2,h3")) { cur = {id: e.id, t: e.textContent, c: name, x: ""}; idx.push(cur); }
      else if (e.matches("details[id]")) idx.push({id: e.id, t: e.querySelector("summary").textContent, c: name, x: [...e.children].slice(1).map(x => x.textContent).join(" ")});
      else cur.x += " " + (e.matches(".code") ? e.querySelector("pre").textContent : e.innerText || e.textContent); } }
  idx.forEach(e => { e.x = e.x.replace(/\s+/g, " ").trim(); e.nt = norm(e.t); e.nx = norm(e.x); });
  const q = $("#q"), hits = $("#hits");
  function find() {
    const w = norm(q.value).split(/\s+/).filter(Boolean); hits.textContent = ""; hits.hidden = !w.length; if (!w.length) return;
    const r = idx.map(e => ({e, s: w.every(k => e.nt.includes(k) || e.nx.includes(k)) ? w.reduce((a, k) => a + (e.nt.includes(k) ? 10 : 1), 0) : 0})).filter(x => x.s).sort((a, b) => b.s - a.s).slice(0, 9);
    if (!r.length) { const p = document.createElement("p"); p.textContent = hits.dataset.none; hits.append(p); return; }
    for (const {e} of r) { const a = document.createElement("a"), b = document.createElement("b"), s = document.createElement("span"); a.href = "#" + e.id; b.textContent = e.t;
      const p = Math.max(0, e.x.toLowerCase().indexOf(q.value.trim().toLowerCase())), from = p < 40 ? 0 : e.x.indexOf(" ", p - 40) + 1;
      s.textContent = (e.c ? e.c + " · " : "") + (from ? "… " : "") + e.x.slice(from, from + 90) + (e.x.length > from + 90 ? " …" : "");
      a.append(b, s); a.onclick = () => { hits.hidden = true; q.value = ""; if (location.hash === "#" + e.id) show(false); }; hits.append(a); }
  }
  q.addEventListener("input", find); q.addEventListener("focus", find);
  q.addEventListener("keydown", e => { if (e.key === "Enter") hits.querySelector("a")?.click(); if (e.key === "ArrowDown") { e.preventDefault(); hits.querySelector("a")?.focus(); } if (e.key === "Escape") { q.value = ""; hits.hidden = true; } });
  hits.addEventListener("keydown", e => { const a = document.activeElement; if (e.key === "ArrowDown") { e.preventDefault(); a.nextElementSibling?.focus(); } if (e.key === "ArrowUp") { e.preventDefault(); (a.previousElementSibling || q).focus(); } if (e.key === "Escape") { hits.hidden = true; q.focus(); } });
  document.addEventListener("click", e => { if (!e.target.closest(".find")) hits.hidden = true; });
}
