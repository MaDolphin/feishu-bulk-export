---
name: feishu-bulk-export
description: Export content from Feishu links to local files. Use this whenever the user asks to batch download, bulk export, archive, scrape, or save Feishu content locally, especially for Feishu docx documents, Feishu base/bitable tables, Feishu folders, or mixed Feishu links where the object type is not known in advance. Also use it when the user says a Feishu page contains many linked documents and wants all of them pulled down.
---

# Feishu Bulk Export

Export Feishu content from a single entry link into a local directory with consistent file naming and indexing.

This skill is for bulk retrieval, not just opening a page in the browser once. Favor stable local artifacts over transient screenshots.

## Use this skill when
- The user wants Feishu content saved locally.
- The user has a Feishu `docx`, `base`, or `drive/folder` link.
- The user says a Feishu table or folder contains many pages and wants all of them exported.
- The user wants a reusable local archive with indexing metadata.

## Required tools
- `agent-browser`
- shell utilities such as `node`, `sed`, `find`, `rg`

## Bootstrap
If `agent-browser` is not installed yet, or the runtime does not expose the `agent-browser` skill, bootstrap that first before attempting any Feishu export.

Read:
- [agent-browser-setup.md](references/agent-browser-setup.md)

Minimum expectation before running this skill:
- the `agent-browser` CLI is installed and `agent-browser install` has completed successfully
- the official `agent-browser` skill is available in the local skills directory
- a quick smoke test such as `agent-browser open about:blank`, `agent-browser snapshot -i`, `agent-browser close` works

For users in mainland China, prefer the SkillHub-documented install path in the setup reference before falling back to GitHub-based instructions.

If a helper script is available in the workspace, run it first:
- `scripts/setup_agent_browser.sh`

Recommended first run:

```bash
bash scripts/setup_agent_browser.sh --check-only
```

## Output contract
Unless the user asks for something else, produce:
- One output directory for the run
- One Markdown file per exported object
- `index.json`
- `failures.json`

Prefer this layout:

```text
feishu_exports/<token>_<date>/
  01 - <title>.md
  02 - <title>.md
  index.json
  failures.json
```

If intermediate data is useful for debugging or retries, it is acceptable to also write:
- `docs-index-source.json`

## Execution strategy
Use a mixed strategy:
- Prefer API-backed extraction when the page already exposes structured data in the browser context.
- Fall back to visible-page extraction when API-backed extraction is unavailable or incomplete.

This keeps the workflow fast on Feishu tables while still surviving UI changes.

## Step 1: Establish browser access
1. Open the entry URL with `agent-browser`.
2. Reuse existing browser state first.
   - Check `agent-browser profiles`.
   - Reuse an existing Chrome profile or a named session when possible.
3. If Feishu redirects to login, switch to a headed browser and let the user complete a one-time login.
4. Continue the same export run after login succeeds.

Do not ask the user to manually classify the link type before opening it.

## Step 2: Identify object type
Classify the entry from the URL and page:
- `.../docx/<token>` => Feishu document
- `.../base/<token>?table=...&view=...` => Feishu base / bitable
- `.../drive/folder/<token>` => Feishu folder
- anything else => treat as external or unsupported until proven otherwise

If the URL and page disagree, trust the loaded page state over the original URL.

## Step 3: Export by type

### A. `docx`
Goal: export the readable text body.

Process:
1. Wait for the title and main content container to appear.
2. Inspect in-page state before scraping:
   - `window.catalogRecordInfo?.headingRecords`
   - `window.docxClientvarFetchManager`
   - `window.__store__?.getState?.()`
3. Detect foldable sections and expand visible folded handlers only.
   - A practical selector is `.fold-wrapper.fold-folded .fold-handler, .fold-handler-wrapper.fold-folded .fold-handler`
   - Do not blindly click every fold control or you may collapse already-open content
4. Find the scrollable doc container.
5. Prefer fixed-position scanning over tiny incremental scrolling on very long docs.
   - Jump through the document at bounded scroll positions
   - At each position, expand visible folded handlers, then capture block-level content
   - Persist intermediate raw data during the run so partial progress is not lost if the browser daemon becomes unstable
6. Capture block-level content, not just `root.innerText`.
   - Read `.block[data-block-id]`
   - Keep `data-block-id`, block class, text, and image metadata when present
   - For image-heavy docs, preserve image `src`, image token, and browser-side fallback bytes when available
   - Sort by numeric block ID later to reconstruct document order
7. Reconstruct Markdown from leaf blocks rather than container blocks.
   - Container blocks such as page/grid/callout/view wrappers often duplicate child content
   - Prefer heading, text, bullet, ordered-list, todo, image, and audio/file leaf blocks
   - Deduplicate repeated images by Feishu image identity within the same section
8. Clean obvious browser/UI noise.
9. Save as Markdown with:
   - top-level title
   - source URL
   - body text

Keep useful text. Remove obvious UI-only noise such as:
- `AI QuickView`
- `Free trial`
- playback timestamps
- `copy_<UUID>` placeholders
- duplicate adjacent lines

For long or fragile runs, it is acceptable to also write:
- `raw-blocks.json`
- `raw-blocks-rich.json`

Use `raw-blocks-rich.json` when the document is image-heavy or the export may need to be rebuilt without rescanning the whole page.

Preserve attachment names or references when visible, but do not block export if binary download is not available.

### B. `base`
Goal: export structured records and recursively follow Feishu child links when helpful.

Prefer in-page Feishu APIs. A common path is the page-scoped bitable `clientvars` response, which may contain compressed table data. Extract and decode it from within the browser context instead of replaying cookies elsewhere.

Process:
1. Open the base page.
2. Inspect network activity or use in-page `fetch` against the loaded page's own API endpoints.
3. Decode the returned table payload if compressed.
4. Read:
   - field definitions
   - record map
   - view metadata
5. Build a normalized list of records.
6. Detect Feishu child links embedded in primary or rich text fields.
7. For each child link:
   - recurse for Feishu `docx`, `base`, or `folder`
   - for external links, create a placeholder file and failure record
8. If recursion is not appropriate for the user’s request, still export the base itself as a structured summary Markdown file.

Base exports should contain:
- base title
- view name when available
- record count
- normalized record summaries

### C. `drive/folder`
Goal: export a readable inventory of visible items and recurse into Feishu children when appropriate.

Process:
1. Open the folder page.
2. Capture visible item rows and names.
3. Save a Markdown summary file listing the items.
4. If item links are available and the user asked for full bulk export, recurse into supported Feishu child links.

If recursion is not feasible because the page only exposes partial links, still produce the folder inventory file so the run is useful.

### D. External or unsupported links
Do not let one external link fail the whole run.

Instead:
1. Create a placeholder Markdown file.
2. Record the source URL.
3. Record the failure reason in `failures.json`.

## Step 4: File naming
Use stable sequential numbering for exported Markdown files:
- `01 - <title>.md`
- `02 - <title>.md`

Sanitize filenames:
- remove path separators and reserved characters
- collapse repeated whitespace
- cap length to keep paths usable
- deduplicate by appending ` (2)`, ` (3)`, and so on when needed

## Step 5: Indexing
Write `index.json` with one entry per output file.

Each entry should include when available:
- `index`
- `title`
- `sourceUrl`
- `originalUrl`
- `file`
- `lineCount`
- `mediaPlaceholders`
- `status`
- `chapter`

Write `failures.json` for anything that could not be exported automatically.

## Attachment behavior
If the user wants attachments:
- try to preserve attachment names and tokens
- attempt downloads only after text export is stable
- for `blob:` image sources, capture the bytes inside the browser context before writing them locally
- never block text export because an attachment download failed

If the user does not explicitly ask for attachments, preserving attachment references in Markdown is enough.

## Fallback rules
- If API-backed extraction fails, fall back to DOM text extraction.
- If a long DOM extraction causes the browser daemon to stall, switch to shorter bounded evals and persist intermediate results between passes.
- If DOM extraction returns an empty body for a valid Feishu page, write a summary file rather than an empty file.
- If login expires during recursion, pause and ask for another one-time login instead of restarting from scratch.
- If a visible `docx-image-block` is present but no usable image source is attached yet, wait and recapture before marking it missing.
- If the output structure still looks wrong after a scan, rebuild from `raw-blocks-rich.json` before doing a full rescan.

## Reporting back to the user
Always tell the user:
- where the export directory is
- how many files were exported
- how many items failed
- whether any failed items were external links rather than Feishu content

## Example requests this skill should handle
- “把这个飞书多维表里所有链接的文档都下载到本地”
- “帮我批量导出这个飞书文件夹”
- “这个飞书链接我不知道是什么类型，你直接都抓下来”
- “把飞书里的内容整理成 markdown，并给我失败清单”

## References
For implementation details and extraction recipes, read:
- [feishu-export-patterns.md](references/feishu-export-patterns.md)
- [agent-browser-setup.md](references/agent-browser-setup.md)
