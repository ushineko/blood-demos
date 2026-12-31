// Uses the page in a real browser, the way a person would. It needs Chromium and no npm packages.
// usage: node browser-test.mjs PAGE_URL CATALOG_PID SCREENSHOT
// CHROME names the browser. CHROME_FLAGS adds options, such as --no-sandbox in a container.
import { spawn } from "node:child_process";
import { mkdtemp, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";

const [url, catalogPid, screenshot] = process.argv.slice(2);
const profile = await mkdtemp(join(tmpdir(), "shop-browser-"));
const flags = (process.env.CHROME_FLAGS ?? "").split(" ").filter(Boolean);
const browser = spawn(process.env.CHROME ?? "chromium", [
  "--headless=new", "--remote-debugging-pipe", `--user-data-dir=${profile}`, "--no-first-run", "--disable-gpu",
  "--disable-background-networking", "--window-size=800,600", ...flags, "about:blank",
], { stdio: ["ignore", "ignore", "pipe", "pipe", "pipe"] });
let browserLog = "";
browser.stderr.on("data", (text) => { browserLog += text; });

// The browser reads commands from descriptor 3 and answers on 4. Each message ends with a zero byte.
const waiting = new Map();
const problems = [];
let nextId = 0;
let unread = "";
browser.stdio[4].setEncoding("utf8").on("data", (text) => {
  const messages = (unread + text).split("\0");
  unread = messages.pop();
  for (const message of messages.map((m) => JSON.parse(m))) {
    waiting.get(message.id)?.(message);
    waiting.delete(message.id);
    if (message.method === "Runtime.exceptionThrown") problems.push(message.params.exceptionDetails.text);
    if (message.method === "Log.entryAdded" && message.params.entry.source === "security") {
      problems.push(message.params.entry.text);
    }
  }
});
let sessionId;
const send = (method, params = {}) => new Promise((resolve, reject) => {
  const id = ++nextId;
  waiting.set(id, (m) => (m.error ? reject(new Error(`${method}: ${m.error.message}`)) : resolve(m.result)));
  browser.stdio[3].write(`${JSON.stringify({ id, method, params, sessionId })}\0`);
});
const page = async (expression) => {
  const { result, exceptionDetails } = await send("Runtime.evaluate", { expression, returnByValue: true });
  if (exceptionDetails) throw new Error(`${expression}: ${exceptionDetails.text}`);
  return result.value;
};
async function until(name, expression) {
  for (let i = 0; i < 100; i++) {
    if (await page(expression)) return console.log(`ok  ${name}`);
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  throw new Error(`${name}: not seen. The page shows: ${await page("document.body.innerText")}`);
}
const text = (id) => `document.getElementById("${id}").textContent`;
const headingTop = () => page(`document.querySelector("h2").getBoundingClientRect().top`);

// Real key presses, so the form has to work with the keyboard alone.
async function press(key, extra = {}) {
  await send("Input.dispatchKeyEvent", { type: "keyDown", key, ...extra });
  await send("Input.dispatchKeyEvent", { type: "keyUp", key, ...extra });
}
async function typeQuantity(value) {
  await page(`document.getElementById("quantity").select() ?? document.getElementById("quantity").focus()`);
  await send("Input.insertText", { text: value });
}
const enter = () => press("Enter", { code: "Enter", windowsVirtualKeyCode: 13, text: "\r" });

const deadline = setTimeout(() => {
  console.error(`the browser took too long\n${browserLog}`);
  browser.kill("SIGKILL");
  process.exit(1);
}, 40_000);
browser.on("error", (error) => { console.error(`cannot start the browser: ${error.message}`); process.exit(1); });

let failed = false;
try {
  const { targetId } = await send("Target.createTarget", { url: "about:blank" });
  ({ sessionId } = await send("Target.attachToTarget", { targetId, flatten: true }));
  await send("Runtime.enable");
  await send("Log.enable");
  await send("Page.enable");
  await send("Page.navigate", { url });

  await until("the items come from the catalog", `document.querySelectorAll("#item option").length === 3`);
  await until("a name with HTML in it is shown as text",
    `document.querySelector("#item option:last-child").textContent === "<img src=x>" && !document.querySelector("img")`);
  const top = await headingTop();

  await typeQuantity("101");
  await until("the page refuses 101 with the Blood rule",
    `${text("total")} === "One order holds at most 100." && document.getElementById("send").disabled`);
  await typeQuantity("10");
  await until("the page shows the discounted total", `${text("total")} === "22.50"`);
  await enter();
  await until("the new order is in the table", `${text("orders")} === "1Pen1022.50"`);
  await until("the page says so", `${text("status")} === "Order 1 is placed."`);
  await writeFile(screenshot, Buffer.from((await send("Page.captureScreenshot")).data, "base64"));

  await send("Page.reload");
  await until("the order is still there after a reload", `${text("orders")} === "1Pen1022.50"`);

  process.kill(Number(catalogPid), "SIGSTOP");
  await typeQuantity("1");
  await enter();
  await until("a frozen catalog gives a message", `${text("status")} === "The catalog did not answer in time. Try again."`);
  process.kill(Number(catalogPid), "SIGCONT");
  if ((await headingTop()) !== top) throw new Error("a message moved the page");
  console.log("ok  no message moved the page");
  if (problems.length) throw new Error(`the browser reported: ${problems.join("; ")}`);
} catch (error) {
  failed = true;
  console.error(`FAILED  ${error.message}\n${browserLog}`);
} finally {
  clearTimeout(deadline);
  const closed = new Promise((resolve) => browser.once("exit", resolve));
  browser.kill();
  await closed;
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
