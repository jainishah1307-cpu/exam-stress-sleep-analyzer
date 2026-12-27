const $ = id => document.getElementById(id);

// Habit cards with search. Each card asks the R models "what if?"
const habits = [
  ["😴", "Sleep", "sleep_hours", "hour of sleep", "Aim for a regular bedtime and at least 7 hours."],
  ["📚", "Study", "study_hours", "hour of study", "Study in short blocks with breaks, and start revising early."],
  ["📱", "Screen time", "screen_time", "hour of screen time", "Put your phone away for a while before bed."],
  ["🏃", "Exercise", "exercise_days", "exercise day a week", "A walk or a game a few days a week can help you unwind."],
  ["☕", "Caffeine", "caffeine_cups", "cup of tea or coffee a day", "Avoid tea and coffee late in the day."]
];
let selected = null;

function showEffect() {
  if (!selected) return;
  const [, name, id, unit, tip] = selected;
  const slider = $(id);
  const now = Number(slider.value);
  const values = Object.fromEntries(inputs.map(([key]) => [key, Number($(key).value)]));
  const chance = v => 1 / (1 + Math.exp(-inputs.reduce(
    (z, [key]) => z + RESULTS.coef[key] * (key === id ? v : values[key]), RESULTS.coef["(Intercept)"])));
  const rank = [...RESULTS.importance].sort((a, b) => b.value - a.value).findIndex(d => d.feature === id) + 1;

  const lines = [-1, 1].map(step => {
    const next = now + step;
    if (next < Number(slider.min) || next > Number(slider.max)) return "";
    const score = RESULTS.linear[id] * step;
    return `<li>One ${step > 0 ? "more" : "less"} ${unit}: chance of high stress goes from
      <b>${Math.round(100 * chance(now))}%</b> to <b>${Math.round(100 * chance(next))}%</b>
      (stress score ${score > 0 ? "+" : ""}${score.toFixed(1)})</li>`;
  }).join("");

  $("habitInfo").innerHTML = `<h3>${name}</h3><ul>${lines}</ul>
    <p>Random forest importance: <b>${rank} of ${RESULTS.importance.length}</b></p>
    <p>Tip: ${tip}</p>
    <small>Based on your slider values below. These are model estimates from simulated data, not proof of cause.</small>`;
}

function showCards(text) {
  $("cards").innerHTML = "";
  habits.filter(h => h[1].toLowerCase().includes(text.toLowerCase())).forEach(habit => {
    const card = document.createElement("button");
    card.className = "card";
    card.innerHTML = `<span>${habit[0]}</span>${habit[1]}`;
    card.onclick = () => { selected = habit; showEffect(); };
    $("cards").appendChild(card);
  });
}
$("search").oninput = e => showCards(e.target.value);
showCards("");

// Prediction using the logistic regression coefficients learned in R
const inputs = [
  ["sleep_hours", "Sleep (hours)", 3, 10, 7, 0.5],
  ["study_hours", "Study (hours)", 0, 12, 5, 0.5],
  ["screen_time", "Screen time, not study (hours)", 0, 10, 4, 0.5],
  ["exercise_days", "Exercise (days per week)", 0, 7, 3, 1],
  ["caffeine_cups", "Tea or coffee (cups per day)", 0, 7, 1, 1]
];
$("sliders").innerHTML = inputs.map(([id, label, min, max, value, step]) =>
  `<label>${label}: <b id="${id}_v">${value}</b>
   <input type="range" id="${id}" min="${min}" max="${max}" value="${value}" step="${step}"></label>`).join("");

function predict() {
  let z = RESULTS.coef["(Intercept)"];
  inputs.forEach(([id]) => {
    $(id + "_v").textContent = $(id).value;
    z += RESULTS.coef[id] * Number($(id).value);
  });
  const p = 1 / (1 + Math.exp(-z));
  const [level, color] = p < 0.3 ? ["Low", "#30a46c"] : p < 0.6 ? ["Moderate", "#f5a524"] : ["High", "#e5484d"];
  $("percent").textContent = p > 0.99 ? ">99%" : p < 0.01 ? "<1%" : Math.round(p * 100) + "%";
  $("percent").style.color = color;
  $("level").textContent = level + " chance of high stress";
  $("ring").style.background = `conic-gradient(${color} ${p * 360}deg, var(--soft) 0)`;
  showEffect();

  let score = RESULTS.linear["(Intercept)"];
  inputs.forEach(([id]) => score += RESULTS.linear[id] * Number($(id).value));
  $("score").textContent = Math.min(10, Math.max(0, score)).toFixed(1);

  // Nearest k-means cluster centre
  const c = RESULTS.clusters;
  const dist = c.centers.map(centre => inputs.reduce((sum, [id]) =>
    sum + ((Number($(id).value) - c.center[id]) / c.scale[id] - centre[id]) ** 2, 0));
  $("group").textContent = "Group " + (dist.indexOf(Math.min(...dist)) + 1);
}
$("sliders").oninput = predict;
predict();

// Charts
function barChart(id, items, digits = 1) {
  const max = Math.max(...items.map(i => i[1]));
  $(id).innerHTML = items.map(([name, value]) =>
    `<div class="row"><span>${name}</span><div class="bar" style="width:${100 * value / max}%"></div><span>${value.toFixed(digits)}</span></div>`).join("");
}
barChart("sleepChart", RESULTS.sleep.map(d => [d.group + " h", d.stress]));
const names = Object.fromEntries(inputs.map(i => [i[0], i[1].split(/[ ,]/)[0]]));
names.caffeine_cups = "Caffeine";
names.screen_time = "Screen time";
barChart("impChart", [...RESULTS.importance].sort((a, b) => b.value - a.value).map(d => [names[d.feature], d.value]));
const pct = v => (100 * v).toFixed(1) + "%";
const table = (id, rows) => $(id).innerHTML = rows.map(r => `<tr>${r.map(c => `<td>${c}</td>`).join("")}</tr>`).join("");
table("cvRows", RESULTS.cv.map(m => [m.name, pct(m.accuracy), pct(m.caught), m.auc.toFixed(3)]));
table("regs", RESULTS.regression.map(m => [m.name, m.rmse.toFixed(2), m.r2.toFixed(3)]));
table("groups", RESULTS.clusters.summary.map((g, i) => ["Group " + (i + 1), g.size,
  ...["sleep_hours", "study_hours", "screen_time", "exercise_days", "caffeine_cups", "stress_score"].map(k => g[k].toFixed(1))]));

$("themeBtn").onclick = () => document.body.classList.toggle("dark");

// Extra charts
barChart("aucChart", RESULTS.cv.map(m => [m.name, m.auc]), 3);

const x = v => 40 + (v - 3) / 7 * 540, y = v => 260 - v / 10 * 240;
$("scatter").innerHTML = `<svg viewBox="0 0 600 300" width="100%" role="img" aria-label="More sleep goes with a lower stress score">
  ${[0, 2, 4, 6, 8, 10].map(v => `<text x="12" y="${y(v) + 4}">${v}</text><line x1="40" x2="580" y1="${y(v)}" y2="${y(v)}"/>`).join("")}
  ${[3, 4, 5, 6, 7, 8, 9, 10].map(v => `<text x="${x(v) - 4}" y="280">${v}</text>`).join("")}
  ${RESULTS.points.map(d => `<circle cx="${x(d.sleep_hours)}" cy="${y(d.stress_score)}" r="3"/>`).join("")}
  <text x="270" y="298">Sleep (hours)</text></svg>`;

// Example students
document.querySelectorAll("[data-preset]").forEach(button => button.onclick = () => {
  button.dataset.preset.split(",").forEach((v, i) => $(inputs[i][0]).value = v);
  predict();
});

// Count-up numbers on the home page
if (!matchMedia("(prefers-reduced-motion: reduce)").matches)
  document.querySelectorAll("[data-count]").forEach(el => {
    const end = Number(el.dataset.count), start = performance.now();
    const tick = now => {
      const t = Math.min(1, Math.max(0, (now - start) / 1200));
      el.textContent = Math.round(end * t);
      if (t < 1) requestAnimationFrame(tick);
    };
    requestAnimationFrame(tick);
  });

// Show one page at a time, chosen by the link in the menu
function showPage() {
  const pages = [...document.querySelectorAll(".page")];
  const current = pages.find(p => "#" + p.id === location.hash) || pages[0];
  pages.forEach(p => p.hidden = p !== current);
  document.querySelectorAll("nav a").forEach(a =>
    a.classList.toggle("active", a.getAttribute("href") === "#" + current.id));
  window.scrollTo({ top: 0, behavior: "instant" });
}
window.addEventListener("hashchange", showPage);
showPage();
