"""Exercise the shipped HTML offline. Only browser tests require Playwright."""
import argparse
import json
from pathlib import Path

from playwright.sync_api import expect, sync_playwright


def exercise(browser, url):
    page = browser.new_page(offline=True, accept_downloads=True)
    page.set_default_timeout(8000)
    issues = []
    page.on("pageerror", lambda exc: issues.append(str(exc)))
    page.on("request", lambda req: issues.append(req.url) if req.url.startswith(("http:", "https:")) else None)
    # Keep clipboard writes inside the test page. Count real workers, including
    # replacements, and allow one lost response to exercise deadline recovery.
    page.add_init_script("""
      window.workerCount = 0;
      window.requestsSent = [];
      window.Worker = class extends Worker {
        constructor(...args) { super(...args); window.workerCount++; }
        postMessage(payload) {
          const msg = JSON.parse(payload);
          window.requestsSent.push(msg.render || msg.action);
          if (window.dropReply) { window.dropReply = false; return; }
          super.postMessage(payload);
        }
      };
      Object.defineProperty(navigator, "clipboard", {value:{
        writeText: async value => { window.copied = value; }
      }});
      const setTimer = window.setTimeout.bind(window);
      window.setTimeout = (fn,ms,...rest) =>
        setTimer(fn, window.dropReply && ms === 45000 ? 50 : ms, ...rest);
    """)
    page.goto(url, wait_until="networkidle")
    find = page.locator

    def action(name, value=None):
        selector = f'[data-act="{name}"]'
        if value is not None:
            selector += f'[data-value="{value}"]'
        find(selector + ":visible").first.click()

    def dirty():
        return page.evaluate("!dispatchEvent(new Event('beforeunload',{cancelable:true}))")

    def example(key, title):
        action("example", key)
        if find('[data-act="switch"]').is_visible():
            action("switch")
        expect(find("h1")).to_have_text(title)

    def run():
        action("run")
        expect(find("dialog")).to_be_hidden()

    def export(kind):
        action("export")
        with page.expect_download() as dl:
            action("save", kind)
        return Path(dl.value.path()).read_text(encoding="utf-8-sig")

    def drop(target, name, text):
        data = page.evaluate_handle("""([n,t]) => {
          const data = new DataTransfer();
          data.items.add(new File([t], n, {type:'text/plain'}));
          return data;
        }""", [name, text])
        target.dispatch_event("drop", {"dataTransfer": data})
        data.dispose()

    expect(find(".count")).to_have_text("8")
    assert not dirty()
    action("keep")
    assert dirty()
    action("swap")
    expect(find("dialog")).to_contain_text("保留旧版")
    action("close")
    expect(find(".source.old")).to_contain_text("orders-v1")
    expect(find("#tally b")).to_have_text("7")
    action("tab", "merged")
    assert json.loads(find(".output").inner_text())["order"]["total"] == 299
    action("tab", "patch")
    assert len(json.loads(find(".output").inner_text())) == 7
    action("reverse")
    expect(find(".output")).to_contain_text("pending")
    assert page.evaluate("workerCount") == 1
    action("swap")
    action("confirm-swap")
    expect(find(".source.old")).to_contain_text("orders-v2")
    assert json.loads(export("merged"))["order"]["status"] == "pending"
    example("stock", "商品库存盘点")
    for key in ["HB-06", "MS-03"]:
        find(".item", has_text=key).click()
        page.get_by_role("button", name="复制主键").click()
        assert page.evaluate("window.copied") == key
    assert export("csv").splitlines()[0] == '"sku","商品","库存","单价","仓库"'
    action("tool", "table")
    find("#leftFmt").select_option("json")
    find("#left").fill("[{")
    find("#right").fill("sku,qty\nX,-5")
    expect(find("#columns")).to_be_visible()
    expect(find("#columns")).to_contain_text("sku")
    action("run")
    expect(find("#error")).to_contain_text("旧版")
    find("#rightFmt").select_option("json")
    find("#left").fill('[{"id":1},{"id":2},{"id":3}]')
    find("#right").fill('[{"id":4},{"id":3,"new":true},{"id":2}]')
    run()
    expect(find(".item:has(.added) .name")).to_have_text(["4", "3 · new"])
    example("order", "订单接口升级")
    drop(find(".source.old"), "orders.csv", "sku,qty\nX,-12.5")
    expect(find("#rowKey")).to_be_visible()
    expect(find("#ignore")).to_have_value("")
    expect(find("#right")).to_have_value("")
    drop(find("#right"), "new.csv", "sku,qty\nX,-5")
    expect(find("#right")).to_have_value("sku,qty\nX,-5")
    expect(find("#columns")).to_contain_text("sku")
    find("#columns").select_option(label="sku")
    run()
    assert '"-5"' in export("csv")
    action("tool", "json")
    find("#left").fill("null")
    find("#right").fill('{"value":9007199254740993}')
    run()
    page.get_by_role("button", name="复制根节点引用", exact=False).click()
    assert page.evaluate("window.copied") == "#"
    assert json.loads(export("merged")) == {"value": 9007199254740993}
    example("date", "日期解析移植")
    find(".item", has_text="date/timezone").click()
    action("review")
    expect(find("#decision")).to_have_value("skipped")
    expect(find("#evidence")).to_have_value("当前移植仅支持 UTC，时区转换暂未实现")
    expect(find("#confirmed")).not_to_be_checked()
    action("close")
    action("tool", "test")
    find("#left").fill("[]")
    find("#right").fill('[{"id":100,"input":1,"expected":false}]')
    run()
    expect(find(".path")).to_have_text("100")
    assert '"id":[100]' in "".join(export("template").split())
    action("review")
    find("#evidence").fill("test.mbt:3")
    find("#confirmed").check()
    action("record")
    expect(find(".hint")).to_contain_text("已登记")
    assert '"id":[100]' in "".join(export("mapping").split())
    assert dirty()
    action("export")
    action("snapshot")
    with page.expect_download() as saved:
        action("save-project")
    assert not dirty()
    assert page.evaluate("workerCount") == 1
    saved.value.save_as(Path("_build/studio-resume.html"))
    page.goto(Path("_build/studio-resume.html").resolve().as_uri(), wait_until="networkidle")
    expect(find(".path")).to_have_text("100")
    assert not dirty()
    example("order", "订单接口升级")
    page.evaluate("window.dropReply = true")
    action("tab", "merged")
    expect(find("#focus [role=alert]")).to_contain_text("超时")
    page.get_by_role("button", name="重试预览").click()
    assert json.loads(find(".output").inner_text())["order"]["total"] == "299.00"
    action("tab", "patch")
    expect(find(".output")).to_contain_text("/order/total")
    assert page.evaluate("workerCount") == 2
    # Queue several fast tab switches in the same event loop turn. Only
    # the last preview may render, even when prior requests finish later.
    page.evaluate("""() => {
      for (const k of ['merged','patch','merged']) {
        document.querySelector('[data-act="tab"][data-value="'+k+'"]').click()
      }
    }""")
    assert json.loads(find(".output").inner_text())["order"]["total"] == "299.00"
    assert page.evaluate("workerCount") == 2
    assert page.evaluate("requestsSent.slice(-3)") == ["merged","patch","merged"]
    assert not issues, issues
    page.close()

    restricted = browser.new_page(offline=True)
    restricted.add_init_script("window.Worker=class { constructor(){throw Error('blocked')} }")
    restricted.goto(url, wait_until="networkidle")
    expect(restricted.locator('[role="alert"]')).to_contain_text("命令行")
    restricted.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--channel", help="Use an installed Chromium channel, e.g. msedge")
    args = parser.parse_args()
    Path("_build").mkdir(exist_ok=True)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel=args.channel, headless=True)
        try:
            exercise(browser, Path("MoonPortSync.html").resolve().as_uri())
            print("Offline Studio browser regression checks passed.")
        finally:
            browser.close()
