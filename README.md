# feishu-bulk-export

中文 | [English](#english)

把“只能看、不能拿走”的飞书内容，尽可能稳定地落到本地。

Turn read-only Feishu docs and links into a local archive you can actually keep.

为那些散落在表格、文件夹、分享链接里的只读飞书内容，留一条真正能带走的路。

Built for the Feishu content you can open, read, and share, but still struggle to truly take with you.

## 中文

### 简介

`feishu-bulk-export` 是一个用于批量导出飞书内容到本地的 skill。

它不是一个“普通抓页面工具”，而是一个专门为只读飞书资料而生的导出 skill。

当一堆飞书文档、表格、文件夹和跳转链接把内容锁在“只读”状态里时，它的价值就会变得非常直接：
让这些内容从“只能在线查看”，变成“可以本地留存、整理、复用”。

如果你经常遇到这些情况，这个 skill 就是为你准备的：
- 飞书文档是只读的，不能复制、不能批量整理
- 表格、文件夹、跳转链接很多，手工保存非常痛苦
- 文档里有大量折叠块、图片、子链接，普通复制很容易丢内容
- 内容明明看得到，但就是很难真正“带走”

它适合这些场景：
- 批量下载飞书 `docx` 文档
- 导出飞书多维表 `base / bitable` 中的内容或子链接
- 导出飞书文件夹中的条目
- 处理混合类型的飞书入口链接，并生成统一索引

这个 skill 的目标不是“打开页面看看”，而是尽可能把那些“只读”的飞书内容真正落到本地，方便归档、二次整理、或继续处理。

### 为什么值得用

- 它解决的是一个大家都常遇到、但很少有人认真处理好的问题：只读飞书内容怎么系统性带走
- 它专门面向“只读飞书文档和链接”这个真实痛点，而不是泛化网页抓取
- 它不只抓正文，也尽量处理折叠块、图片、子链接和结构化索引
- 它优先追求“导出结果可复用”，而不是一次性的屏幕浏览
- 即使某一条失败，也不会轻易拖垮整批导出

### 主要能力

- 自动识别入口类型：`docx`、`base`、`drive/folder`、外部链接
- 支持长文档和大量折叠块的展开与扫描
- 针对图片较多的飞书文档，保留更丰富的原始块数据，支持重建
- 输出标准化目录结构：正文、索引、失败清单
- 尽量避免单条失败阻塞整个批量导出

### 目录结构

```text
feishu-bulk-export/
  SKILL.md
  README.md
  references/
    agent-browser-setup.md
    feishu-export-patterns.md
  scripts/
    setup_agent_browser.sh
    test_setup_agent_browser.sh
```

### 前置条件

这个 skill 依赖 `agent-browser`。

建议先在 skill 目录里运行：

```bash
bash scripts/setup_agent_browser.sh --check-only
```

这个脚本会检查：
- `agent-browser` CLI 是否可用
- 本地是否能找到 `agent-browser` skill
- `open -> snapshot -> close` 的 smoke test 是否通过

如果你的运行时把 skills 放在别的目录，可以显式传入：

```bash
bash scripts/setup_agent_browser.sh --check-only --skills-roots "/path/to/skills"
```

更详细的安装说明见：
- [references/agent-browser-setup.md](references/agent-browser-setup.md)

### 常见输出

默认会生成如下产物：

```text
feishu_exports/<token>_<date>/
  01 - <title>.md
  02 - <title>.md
  index.json
  failures.json
```

在图片较多或长文档场景下，还可能包含：
- `raw-blocks.json`
- `raw-blocks-rich.json`
- `docs-index-source.json`

### 支持的对象类型

#### 1. `docx`
- 抓取正文内容
- 展开可见折叠块
- 处理图片块、音频文件块、列表块、标题块
- 对结构异常时优先从 `raw-blocks-rich.json` 重建，而不是盲目全量重扫

#### 2. `base`
- 优先用页面内接口提取结构化数据
- 读取字段、记录、视图信息
- 递归识别记录中的飞书子链接

#### 3. `drive/folder`
- 导出可见条目清单
- 在可行时递归处理子项

#### 4. 外部链接
- 生成占位说明
- 在 `failures.json` 中记录原因

### 参考文件

- [SKILL.md](SKILL.md)
  主 skill 定义与执行流程
- [references/feishu-export-patterns.md](references/feishu-export-patterns.md)
  飞书导出的关键提取模式与兜底策略
- [references/agent-browser-setup.md](references/agent-browser-setup.md)
  `agent-browser` 安装、验证、登录态复用说明

### 脚本

- [scripts/setup_agent_browser.sh](scripts/setup_agent_browser.sh)
  `agent-browser` 环境自检脚本
- [scripts/test_setup_agent_browser.sh](scripts/test_setup_agent_browser.sh)
  bootstrap 脚本的本地测试

### 排错建议

- 如果 `agent-browser` 不存在，先跑安装和 smoke test，不要直接开始导出。
- 如果图片缺失，不要立刻重扫整篇文档，优先检查是否保留了 `raw-blocks-rich.json`。
- 如果输出结构错乱，优先从原始块结果重建。
- 如果飞书登录态失效，先恢复登录再继续递归导出。

---

## English

### Overview

`feishu-bulk-export` is a skill for exporting Feishu content to local files in a repeatable way.

This is not just a generic page-scraping helper. It is built around a very specific, very common frustration:
read-only Feishu content that is easy to open, but hard to preserve, organize, and reuse.

Its job is simple to explain and surprisingly valuable in practice:
turn “visible but locked” Feishu content into something you can actually keep locally.

This skill is especially useful when the real problem is not “opening Feishu,” but getting content out of read-only Feishu docs and link-heavy pages.

It is built for cases like:
- documents are readable but not easily copyable
- shared links are read-only and scattered across tables or folders
- long pages contain many folded sections, images, and nested links
- the content is visible in Feishu, but hard to preserve locally in a usable format

It is designed for workflows such as:
- exporting Feishu `docx` documents
- extracting data and child links from Feishu `base / bitable`
- exporting Feishu folders
- handling mixed Feishu entry links and generating a consistent local archive

This skill is meant for durable local export, not just one-off page viewing.

### Why People Use It

- It addresses a common but badly served problem: how to actually keep read-only Feishu content
- It directly targets the pain of read-only Feishu docs and links
- It tries to preserve not just text, but also structure, images, and child references
- It is optimized for exports you can reuse later, not just temporary access
- It keeps batch workflows moving even when a few items fail

### What It Does

- Detects entry type automatically: `docx`, `base`, `drive/folder`, or external link
- Handles long documents and many folded sections
- Preserves richer raw block data for image-heavy docs so exports can be rebuilt
- Produces a stable output structure with content files, index, and failure log
- Keeps single-item failures from blocking the whole export run

### Package Layout

```text
feishu-bulk-export/
  SKILL.md
  README.md
  references/
    agent-browser-setup.md
    feishu-export-patterns.md
  scripts/
    setup_agent_browser.sh
    test_setup_agent_browser.sh
```

### Prerequisites

This skill depends on `agent-browser`.

Run this first from the skill directory:

```bash
bash scripts/setup_agent_browser.sh --check-only
```

The script checks:
- whether the `agent-browser` CLI is available
- whether the `agent-browser` skill can be found locally
- whether a basic `open -> snapshot -> close` smoke test succeeds

If your runtime stores skills elsewhere, pass the location explicitly:

```bash
bash scripts/setup_agent_browser.sh --check-only --skills-roots "/path/to/skills"
```

For more details, see:
- [references/agent-browser-setup.md](references/agent-browser-setup.md)

### Typical Output

The default output looks like this:

```text
feishu_exports/<token>_<date>/
  01 - <title>.md
  02 - <title>.md
  index.json
  failures.json
```

For long or image-heavy documents, the export may also include:
- `raw-blocks.json`
- `raw-blocks-rich.json`
- `docs-index-source.json`

### Supported Object Types

#### 1. `docx`
- exports readable body content
- expands visible folded sections
- handles headings, lists, image blocks, and file/audio blocks
- prefers rebuilding from `raw-blocks-rich.json` before rescanning an entire document

#### 2. `base`
- prefers in-page structured extraction
- reads field, record, and view metadata
- recursively discovers Feishu child links when useful

#### 3. `drive/folder`
- exports visible item inventory
- recurses into child items when practical

#### 4. External links
- creates placeholder markdown files
- records the reason in `failures.json`

### Key References

- [SKILL.md](SKILL.md)
  Main workflow and execution rules
- [references/feishu-export-patterns.md](references/feishu-export-patterns.md)
  Extraction patterns and fallback strategies
- [references/agent-browser-setup.md](references/agent-browser-setup.md)
  `agent-browser` installation, verification, and auth reuse notes

### Included Scripts

- [scripts/setup_agent_browser.sh](scripts/setup_agent_browser.sh)
  Bootstrap and environment check for `agent-browser`
- [scripts/test_setup_agent_browser.sh](scripts/test_setup_agent_browser.sh)
  Local test for the bootstrap script

### Troubleshooting

- If `agent-browser` is missing, finish setup before attempting any export.
- If images are missing, check whether `raw-blocks-rich.json` exists before rescanning.
- If the markdown structure looks wrong, rebuild from raw blocks first.
- If Feishu auth expires during recursion, restore login before continuing.
