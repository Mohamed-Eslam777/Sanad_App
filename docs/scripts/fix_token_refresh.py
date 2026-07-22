import asyncio
from playwright.async_api import async_playwright

mermaid_code = """sequenceDiagram
    participant UI as UI / Cubit
    participant Repo as Repository
    participant API as ApiClient (BaseClient)
    participant Store as FlutterSecureStorage
    participant Backend as FastAPI Backend
    participant DB as PostgreSQL

    UI->>Repo: 1. fetchData()
    Repo->>API: 2. GET /api/resource
    API->>Store: 3. Read access_token
    Store-->>API: 4. Return JWT (expired)
    API->>Backend: 5. GET /api/resource + Bearer expired_jwt
    Backend-->>API: 6. HTTP 401 Unauthorized
    Note over API: Auto refresh triggered
    API->>API: 7. Is this a public endpoint?
    Note over API: No - Proceed with refresh
    API->>Store: 8. Read refresh_token
    Store-->>API: 9. Return raw refresh token
    Note over API: CRITICAL - Uses raw http.post() not this.send() to prevent infinite loop
    API->>Backend: 10. POST /auth/refresh via raw http.post
    Backend->>DB: 11. Hash token and lookup in DB
    DB-->>Backend: 12. Valid token found
    Backend-->>API: 13. New access_token + new refresh_token
    API->>Store: 14. Store new access_token
    API->>Store: 15. Store new refresh_token
    Note over API: Clone original request before retry
    API->>Backend: 16. Retry original request with new JWT
    Backend-->>API: 17. HTTP 200 + response data
    API-->>Repo: 18. Return parsed data
    Repo-->>UI: 19. UI unaware that token refresh occurred
    Note over API,Store: If refresh fails
    Backend-->>API: 20. HTTP 401
    API->>Store: 21. clearTokens - delete both tokens
    API->>UI: 22. Navigate to login screen"""

html_content = """<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<script src="https://cdn.jsdelivr.net/npm/mermaid@10.9.0/dist/mermaid.min.js"></script>
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  html, body { background: #ffffff; width: 1200px; }
  #container { background: #ffffff; padding: 20px; }
  .mermaid { background: #ffffff; }
</style>
</head>
<body>
<div id="container">
  <div class="mermaid" id="diagram">
MERMAID_CODE_HERE
  </div>
</div>
<script>
  mermaid.initialize({
    startOnLoad: true,
    theme: 'default',
    background: '#ffffff',
    sequence: {
      useMaxWidth: false,
      width: 180
    }
  });
</script>
</body>
</html>"""

html_content = html_content.replace("MERMAID_CODE_HERE", mermaid_code)

async def main():
    async with async_playwright() as p:
        browser = await p.chromium.launch(args=['--force-color-profile=srgb'])
        page = await browser.new_page(viewport={"width": 1400, "height": 800})
        await page.set_content(html_content, wait_until="networkidle")
        await page.add_style_tag(content="html,body,#container,.mermaid,svg{background:#ffffff!important;background-color:#ffffff!important;}")
        await page.wait_for_timeout(4000)
        
        element = await page.query_selector('#diagram svg')
        if element:
            bbox = await element.bounding_box()
            print(f"SVG found: {bbox}")
            await page.set_viewport_size({"width": int(bbox['width']) + 60, "height": int(bbox['height']) + 60})
            await element.screenshot(path="docs/images/token_refresh.png", omit_background=False)
            print("Done! Saved to docs/images/token_refresh.png")
        else:
            print("ERROR: SVG not found!")
            await page.screenshot(path="docs/images/token_refresh_debug.png")
            
        await browser.close()

asyncio.run(main())
