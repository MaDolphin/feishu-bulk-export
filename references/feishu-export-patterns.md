# Feishu Export Patterns

## Purpose
This file captures the practical extraction patterns behind the `feishu-bulk-export` skill so the main `SKILL.md` can stay short.

## Authentication pattern
- Start by checking reusable browser state with `agent-browser profiles`.
- Prefer an existing Chrome profile or named browser session.
- If redirected to Feishu login, reopen with `--headed` and let the user complete a one-time login.
- After login, continue in the same browser session so cookies and page state remain available.

## `docx` extraction recipe
Use visible-page extraction, but treat the page as a block tree rather than a single text blob.

Typical approach:
1. Open the `docx` URL.
2. Wait for the title and main content container.
3. Check for useful in-page state:
   - `window.catalogRecordInfo?.headingRecords` for heading and folded-state hints
   - `window.docxClientvarFetchManager` for fetch progress and slice behavior
   - `window.__store__?.getState?.()` for page metadata
4. Expand only currently folded handlers.
   - A practical selector is `.fold-wrapper.fold-folded .fold-handler, .fold-handler-wrapper.fold-folded .fold-handler`
   - This avoids collapsing content that is already open
5. Locate the document scroller, often a container with a large `scrollHeight`.
6. On long docs with virtualization, prefer fixed-position scanning:
   - jump through bounded scroll positions
   - at each position, expand visible folds
   - capture current `.block[data-block-id]` nodes
7. Persist an intermediate `raw-blocks.json` containing:
   - block ID
   - block class
   - block text
   - capture progress metadata
   - when images matter, prefer a richer `raw-blocks-rich.json` that also keeps image token, source URL, and browser-side fallback data
8. Rebuild Markdown from leaf blocks sorted by numeric block ID.
   - skip container wrappers such as page/grid/callout/view blocks when they duplicate child text
   - keep headings, text blocks, ordered lists, bullets, todos, image placeholders, and audio/file names
   - deduplicate repeated images by image token or equivalent image identity within the current section
9. Normalize lines and remove UI noise.

Useful cleanup targets:
- AI summary blocks
- duplicated title lines
- player controls and timestamps
- `copy_<UUID>` placeholders
- author and modification metadata
- container-block duplicates

Practical note:
- If `docxClientvarFetchManager.getFinishInfo()` shows slices already fetched but the DOM is still incomplete, the bottleneck is likely folded content or virtualized rendering, not missing network data.
- In that situation, shorter repeated browser evals are safer than one giant in-page loop.
- Some `docx-image-block` nodes appear before their image `src` is hydrated.
  - If an image block is visible but has no usable `img.src`, wait again and recapture the same viewport before treating it as missing.
- Some Feishu images are exposed as `blob:` URLs that cannot be fetched from Node directly.
  - Capture those images inside the browser context, for example by drawing the visible image to a canvas and serializing it, then write the bytes locally outside the browser.
- When a scan finished successfully but the rendered Markdown still has wrong structure, prefer rebuilding from `raw-blocks-rich.json` before rescanning the whole document.

## `base` extraction recipe
Use in-page API extraction first.

Typical pattern:
1. Open the base page with its `table` and `view` parameters.
2. Read the current URL to get:
   - base token
   - table ID
   - view ID
3. Call the page’s own bitable API from inside browser context.
4. If the response contains compressed payloads, decode them in-page.
5. Read:
   - `fieldMap`
   - `recordMap`
   - `viewMap`
   - record counts and metadata
6. Convert cell values to readable text.

This is usually much more reliable than scraping rendered cells one by one.

## `folder` extraction recipe
Use visible-page extraction.

Typical pattern:
1. Open the folder URL.
2. Capture visible row names and owners if available.
3. Save a folder inventory Markdown file even if recursive export is only partial.
4. When child links are available, recurse into Feishu children.

## Recursion policy
When a `base` or `folder` contains Feishu children:
- recurse into `docx`
- recurse into `base` only if the user asked for full bulk export
- recurse into `folder` only if the child inventory is accessible
- write placeholders for external links

Do not let one bad child block the whole run.

## Placeholder file recipe
For external or unsupported links, write a small Markdown file:

```md
# <title-or-link>

Source: <url>

Status: Could not be downloaded automatically.

Reason: <error or unsupported type>
```

This keeps the exported directory complete and auditable.
