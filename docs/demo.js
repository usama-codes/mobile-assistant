// Shows the label the app drafts for a few example sentences. The examples are
// fixed; dates are worked out from today so they read the way the app shows them.
(function () {
  var days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
  var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

  function label(d) {
    return days[d.getDay()] + " " + d.getDate() + " " + months[d.getMonth()];
  }
  function nextWeekday(target) {
    var d = new Date();
    var diff = (target - d.getDay() + 7) % 7 || 7;
    d.setDate(d.getDate() + diff);
    return d;
  }
  function nextFifteenth() {
    var d = new Date();
    if (d.getDate() >= 15) d.setMonth(d.getMonth() + 1);
    d.setDate(15);
    return d;
  }

  var samples = [
    {
      said: "Dentist on Friday at 3pm at Smile Clinic",
      kind: "Event",
      color: "var(--event)",
      title: "Dentist",
      fields: function () {
        return [["When", label(nextWeekday(5)) + ", 15:00"], ["Where", "Smile Clinic"]];
      },
      action: "Add to calendar"
    },
    {
      said: "Remind me to renew my passport by the 15th",
      kind: "Task",
      color: "var(--task)",
      title: "Renew passport",
      fields: function () {
        return [["Due", label(nextFifteenth())], ["Priority", "Medium"]];
      },
      action: "Add task"
    },
    {
      said: "Paid 2,400 for groceries at Metro",
      kind: "Expense",
      color: "var(--expense)",
      title: "Metro",
      fields: function () {
        return [["Amount", "2,400"], ["Category", "Groceries"], ["Date", label(new Date())]];
      },
      action: "Log expense"
    }
  ];

  var el = function (id) { return document.getElementById(id); };
  var card = el("label");
  var chips = document.querySelectorAll(".chip");
  if (!card) return;

  function show(i) {
    var s = samples[i];
    card.classList.remove("is-filed", "is-discarded");
    card.style.setProperty("--kind", s.color);
    el("said").textContent = s.said;
    el("label-kind").textContent = s.kind;
    el("label-title").textContent = s.title;
    el("file").textContent = s.action;
    var dl = el("label-fields");
    dl.textContent = "";
    s.fields().forEach(function (f) {
      var dt = document.createElement("dt");
      var dd = document.createElement("dd");
      dt.textContent = f[0];
      dd.textContent = f[1];
      dl.appendChild(dt);
      dl.appendChild(dd);
    });
    chips.forEach(function (c) {
      c.setAttribute("aria-pressed", String(Number(c.dataset.sample) === i));
    });
  }

  el("file").addEventListener("click", function () {
    var now = new Date();
    var two = function (n) { return String(n).padStart(2, "0"); };
    el("stamp").textContent = "Filed " + two(now.getHours()) + ":" + two(now.getMinutes());
    card.classList.add("is-filed");
  });
  el("discard").addEventListener("click", function () {
    card.classList.add("is-discarded");
    el("label-title").textContent = "Discarded. Nothing was saved.";
    el("label-fields").textContent = "";
  });
  chips.forEach(function (c) {
    c.addEventListener("click", function () { show(Number(c.dataset.sample)); });
  });

  show(0);
})();
