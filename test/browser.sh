# Runs in the container: Playwright's Chromium starts and renders a page.
set -euo pipefail

# renovate: datasource=npm depName=playwright
PLAYWRIGHT_VERSION=1.66.1

cd "$(mktemp -d)"
npm init -y >/dev/null
npm install --silent "playwright@$PLAYWRIGHT_VERSION"
npx playwright install --only-shell chromium >/dev/null
node -e '
  const { chromium } = require("playwright");
  (async () => {
    const browser = await chromium.launch();
    const page = await browser.newPage();
    await page.setContent("<h1>It renders</h1>");
    console.log(await page.textContent("h1"), "in Chromium", browser.version());
    await browser.close();
  })().catch((err) => { console.error(err); process.exit(1); });
'
