# LSP, explained simply

Open this anytime from Neovim with **`:LspGuide`**.

## The 20-second version

**LSP means Language Server Protocol.** A language server is a small program
that understands your code. Neovim asks it questions while you edit.

Examples:

- "What type is this variable?" → documentation and type information
- "Where is this function defined?" → `gd`
- "Did I make a mistake?" → diagnostics
- "Rename this everywhere safely" → `<leader>rn`
- "What arguments does this function need?" → `<C-h>` in insert mode

You do not need to start anything manually. Open a supported file and the
correct server starts automatically. A short `server is ready` notification
appears once at the bottom while the server loads, then finishes. Opening
more buffers or typing does not repeat it, and servers that never report
progress get a single `is ready` notice instead.

## The pieces (they are different)

| Piece | Simple job |
| --- | --- |
| **Treesitter** | Syntax highlighting and code structure. It does not type-check your project. |
| **LSP server** | Understands symbols, types, references, definitions, and errors. |
| **Mason** | Installs the servers, formatters, and linters. |
| **Formatter** | Fixes layout: indentation, quotes, line wrapping. |
| **Linter** | Finds suspicious patterns that are not always language errors. |
| **blink.cmp** | Displays completion suggestions, including suggestions from the LSP. |

For Python, for example, **basedpyright** checks types and symbols,
**pylint** lints, and **isort** sorts imports. They have separate jobs.

## Which server handles which file?

| Language / file | Server |
| --- | --- |
| Lua | `lua_ls` |
| JavaScript / TypeScript (Node) | `ts_ls` |
| JavaScript / TypeScript (Deno) | `denols` |
| HTML | `html` |
| CSS, SCSS, Less | `cssls` |
| JSON / JSONC | `jsonls` |
| YAML | `yamlls` |
| Tailwind projects | `tailwindcss` |
| Go | `gopls` |
| Python | `basedpyright` |
| Bash / shell | `bashls` |
| C / C++ / Objective-C / CUDA | `clangd` |
| Rust | `rust_analyzer` |
| Angular | `angularls` |
| Astro | `astro` |
| Svelte | `svelte` |
| Vue | `vue_ls` |
| Emmet abbreviation expansion | `emmet_ls`, `emmet_language_server` |
| Markdown | `marksman` |
| Dockerfile | `dockerls` |
| Docker Compose | `docker_compose_language_service` |
| TOML | `taplo` |
| Prisma schema | `prismals` |
| GraphQL | `graphql` |
| Vim script | `vimls` |
| LaTeX | `texlab` |
| Typst | `tinymist` |
| PHP | `intelephense` |
| CMake | `neocmake` |

There is no useful single server for literally every programming language.
This setup chooses one solid default for each common language. Languages that
need a large external toolchain (Java, .NET, Elixir, and similar) should be
added when you actually start using them.

## Keys worth learning first

| Key | What it does |
| --- | --- |
| `K` | Explain the symbol under the cursor |
| `gd` | Go to definition |
| `gD` | Go to declaration |
| `gR` | List references |
| `gi` | Go to implementation |
| `gt` | Go to type definition |
| `<leader>rn` | Rename the symbol safely across the project |
| `<leader>vca` | Show code actions / quick fixes |
| `<C-h>` in insert mode | Show function arguments |
| `<leader>d` | Explain the diagnostic on this line |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>D` | List all diagnostics in this file |
| `<leader>ih` | Toggle inline parameter/type hints |
| `<leader>lx` | Toggle inline diagnostic text |
| `<leader>rs` | Restart the language server |

`<leader>` is the space key unless you changed it.

## Beginner workflow

1. Open a file. Wait a second for `server is ready`.
2. Put the cursor on something you do not understand and press `K`.
3. Use `gd` to see where it came from, then `<C-o>` to jump back.
4. If there is a warning, use `<leader>d` to read the full explanation.
5. Use `<leader>vca` when you want the server to suggest a fix.
6. Use `<leader>ih` only when you want extra parameter/type hints. It is off
   by default so the screen stays clean.

## Slightly more advanced: project roots

Servers work best when they can find the project root. They look for normal
project files such as:

- JavaScript: `package.json`, lockfiles, `tsconfig.json`
- Deno: `deno.json`, `deno.jsonc`, `deno.lock`
- Go: `go.mod`
- Rust: `Cargo.toml`
- Python: `pyproject.toml`, `setup.py`, or `.git`
- C/C++: `compile_commands.json` or `compile_flags.txt`

The current TypeScript/Deno configurations choose the correct server based on
these files, so both do not normally attach to the same project.

Single files still work for most servers, but cross-file navigation and
project-wide diagnostics are better inside a real project.

## When something is not working

- **`:LspInfo`** — which servers are attached to this buffer?
- **`:Mason`** — is the server installed?
- **`:checkhealth lsp`** — Neovim's LSP diagnostics
- **`:LspGuide`** — reopen this guide

If no server appears, check the filetype with **`:set filetype?`**, then check
`:LspInfo`. A missing project root can limit project-wide features, but it
usually does not prevent basic single-file support.
