// The rules for an order come from lesson 09's Blood package. The page and the service cannot disagree about them.
const { instance } = await WebAssembly.instantiateStreaming(fetch("/rules.wasm"), {});
const rules = instance.exports;
rules.__wasm_call_ctors?.();

const REFUSED = new Map([
  [-1n, "Order at least one."],
  [-2n, "One order holds at most 100."],
  [-3n, "This order is too expensive."],
]);
const PROBLEMS = new Map([
  [422, "The shop refused this order."],
  [502, "The shop is not running."],
  [503, "The catalog is not running. Try again later."],
  [504, "The catalog did not answer in time. Try again."],
]);

const element = (id) => document.getElementById(id);
const euros = (cents) => (Number(cents) / 100).toFixed(2);
const names = new Map();

function say(text, isError = false) {
  element("status").textContent = text;
  element("status").classList.toggle("error", isError);
}

async function api(path, options) {
  let answer;
  try {
    answer = await fetch(path, options);
  } catch {
    throw new Error("The page cannot reach its server.");
  }
  if (!answer.ok) throw new Error(PROBLEMS.get(answer.status) ?? `The shop answered with ${answer.status}.`);
  return answer.json();
}

// Names come from the service, so they are always set as text and never as HTML.
function addRow(order) {
  const row = element("orders").insertRow();
  for (const value of [order.id, names.get(order.item) ?? order.item, order.quantity, euros(order.total_cents)]) {
    row.insertCell().textContent = value;
  }
}

function showTotal() {
  const quantity = element("quantity").value;
  const price = element("item").selectedOptions[0]?.dataset.price;
  const isNumber = /^\d{1,9}$/.test(quantity) && price !== undefined;
  const total = isNumber ? rules.shop_total(BigInt(price), BigInt(quantity)) : -1n;
  element("total").textContent = total >= 0n ? euros(total) : REFUSED.get(total);
  element("send").disabled = total < 0n;
}

async function send(event) {
  event.preventDefault();
  element("send").disabled = true;
  try {
    const order = await api("/api/orders", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ item: element("item").value, quantity: Number(element("quantity").value) }),
    });
    addRow(order);
    say(`Order ${order.id} is placed.`);
  } catch (error) {
    say(error.message, true);
  }
  showTotal();
}

try {
  for (const item of await api("/api/items")) {
    names.set(item.id, item.name);
    const option = new Option(item.name, item.id);
    option.dataset.price = item.price_cents;
    element("item").add(option);
  }
  (await api("/api/orders")).forEach(addRow);
} catch (error) {
  say(error.message, true);
}
element("order").addEventListener("input", showTotal);
element("order").addEventListener("submit", send);
showTotal();
