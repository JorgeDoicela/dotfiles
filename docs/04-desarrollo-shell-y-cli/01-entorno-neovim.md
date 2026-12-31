# 04.1 — Entorno Neovim Declarativo

Este documento especifica la arquitectura, el ciclo de inicialización, la configuración base y el catálogo completo de módulos de plugins de Neovim gestionados en [../raw_configs/nvim/](../../raw_configs/nvim/) y desplegados mediante Home Manager desde [../modules/apps.nix](../../modules/apps.nix).

---

## 1. Arquitectura General y Despliegue Inmutable

### 1.1 Integración con Home Manager y `/nix/store/`

El paquete `neovim` y su árbol de configuración se declaran en [../modules/apps.nix](../../modules/apps.nix):

* **Instalación del binario:** `neovim` forma parte de `home.packages`.
* **Enlace simbólico inmutable:** `xdg.configFile."nvim".source = ../raw_configs/nvim;` publica el directorio completo en `/nix/store/` y lo enlaza en `~/.config/nvim` en modo de solo lectura.
* **Higiene de lanzadores de escritorio:** `xdg.dataFile` sobrescribe `applications/nvim.desktop` con `NoDisplay=true` para ocultarlo de los lanzadores gráficos (Rofi), restringiendo su ejecución a sesiones de terminal.

El árbol fuente en [../raw_configs/nvim/](../../raw_configs/nvim/) se compone de **18 archivos**:

| Ruta Relativa | Cantidad | Responsabilidad |
| :--- | :---: | :--- |
| [init.lua](../../raw_configs/nvim/init.lua) | 1 | Punto de entrada único; define teclas leader y carga módulos base |
| [lazy-lock.json](../../raw_configs/nvim/lazy-lock.json) | 1 | Instantánea de referencia con 42 commits de plugins en el repositorio |
| `lua/config/*.lua` (`options`, `keymaps`, `autocmds`, `lazy`) | 4 | Opciones del editor, atajos globales, autocomandos y bootstrap de `lazy.nvim` |
| `lua/plugins/*.lua` (12 módulos por dominio) | 12 | Especificaciones declarativas de plugins consumidas por `lazy.nvim` |

### 1.2 Orden de Inicialización (`init.lua`)

El punto de entrada [../raw_configs/nvim/init.lua](../../raw_configs/nvim/init.lua) no contiene lógica de negocio y ejecuta una secuencia estricta:

1. **Teclas Leader (antes de `lazy.nvim`):**
   * `vim.g.mapleader = " "` (barra espaciadora).
   * `vim.g.maplocalleader = "\\"` (barra invertida).
2. `require("config.options")`: carga opciones globales del editor.
3. `require("config.keymaps")`: registra atajos independientes de plugins.
4. `require("config.autocmds")`: registra los 6 grupos de autocomandos base.
5. `require("config.lazy")`: inicializa `lazy.nvim` e importa automáticamente todos los módulos de `lua/plugins/*.lua`.

### 1.3 Gestión de `lazy.nvim` y Separación de Estado Mutable

En [../raw_configs/nvim/lua/config/lazy.lua](../../raw_configs/nvim/lua/config/lazy.lua) se resuelve la incompatibilidad entre un directorio `~/.config/nvim` de solo lectura (enlazado a `/nix/store/`) y la necesidad de `lazy.nvim` de escribir plugins y lockfiles:

* **Bootstrap automático:** verifica la existencia de `vim.fn.stdpath("data") .. "/lazy/lazy.nvim"` (`~/.local/share/nvim/lazy/lazy.nvim`). Si no existe, clona `https://github.com/folke/lazy.nvim.git` con `--filter=blob:none --branch=stable` y lo antepone a `vim.opt.rtp`.
* **Lockfile mutable:** establece `lockfile = vim.fn.stdpath("data") .. "/lazy-lock.json"`. Esto evita errores de permiso al intentar escribir sobre `~/.config/nvim/lazy-lock.json` en `/nix/store/`. El archivo [../raw_configs/nvim/lazy-lock.json](../../raw_configs/nvim/lazy-lock.json) conserva 42 entradas fijadas por commit como referencia versionada del repositorio, pero no es el archivo que `lazy.nvim` muta en ejecución.
* **Política de carga y actualizaciones:**
  * `spec = { { import = "plugins" } }`: descubre automáticamente los 12 archivos en `lua/plugins/`.
  * `defaults.lazy = true`: todos los plugins se cargan de forma diferida salvo declaración explícita (`lazy = false`).
  * `defaults.version = false`: rastrea `HEAD` de la rama principal en lugar de etiquetas semver, salvo override puntual por plugin (como `blink.cmp` y `toggleterm.nvim`).
  * `checker = { enabled = true, notify = false }`: verifica actualizaciones al iniciar sin notificaciones intrusivas.
  * `change_detection = { notify = false }`: suprime avisos por recarga de configuración.
* **Optimización de arranque (`performance.rtp.disabled_plugins`):** deshabilita 5 plugins integrados de Vim no utilizados: `gzip`, `tarPlugin`, `tohtml`, `tutor` y `zipPlugin`.

### 1.4 Flujo de Carga y Frontera Inmutable / Mutable

```mermaid
flowchart TD
    HM["Home Manager (modules/apps.nix)"] --> Store["/nix/store/.../nvim (solo lectura)"]
    Store -.->|"symlink xdg.configFile"| Cfg["~/.config/nvim/init.lua"]

    Cfg --> Leader["mapleader = ' ' / maplocalleader = '\\'"]
    Leader --> Opts["config.options"]
    Opts --> Keys["config.keymaps"]
    Keys --> Auto["config.autocmds"]
    Auto --> LazyBoot["config.lazy (bootstrap + setup)"]

    subgraph Immutable["Capa Inmutable (/nix/store/)"]
        Cfg
        Opts
        Keys
        Auto
        LazyBoot
        Specs["lua/plugins/*.lua (12 módulos)"]
        RefLock["lazy-lock.json (referencia, 42 commits)"]
    end

    subgraph Mutable["Capa Mutable (~/.local/share/nvim/)"]
        LazyDir["lazy/ (clones de plugins)"]
        MutLock["lazy-lock.json (lockfile activo)"]
        MasonDir["mason/ (servidores LSP y DAP)"]
        DadbodDir["db_ui_queries/ (consultas SQL)"]
        UndoDir["~/.local/state/nvim/undo/ (undofile)"]
    end

    LazyBoot -->|"import = plugins"| Specs
    LazyBoot -->|"rtp:prepend"| LazyDir
    LazyBoot -->|"lectura/escritura"| MutLock
    Specs -->|"mason.nvim / mason-nvim-dap"| MasonDir
    Specs -->|"vim-dadbod-ui"| DadbodDir
    Opts -->|"opt.undofile = true"| UndoDir
```

---

## 2. Configuración Base (`lua/config/`)

### 2.1 Opciones del Editor (`options.lua`)

Definidas en [../raw_configs/nvim/lua/config/options.lua](../../raw_configs/nvim/lua/config/options.lua) sobre `vim.opt`:

| Categoría | Opción | Valor | Efecto Técnico |
| :--- | :--- | :--- | :--- |
| UI | `number` | `true` | Muestra número de línea absoluto en la línea actual |
| UI | `relativenumber` | `true` | Muestra numeración relativa en el resto de líneas |
| UI | `cursorline` | `true` | Resalta la línea donde se ubica el cursor |
| UI | `signcolumn` | `"yes"` | Reserva fija de la columna de signos (evita desplazamiento horizontal con LSP/Git) |
| UI | `termguicolors` | `true` | Habilita colores verdaderos de 24 bits en terminal |
| UI | `scrolloff` | `8` | Mantiene 8 líneas visibles arriba/abajo del cursor al desplazarse |
| UI | `sidescrolloff` | `8` | Mantiene 8 columnas visibles a izquierda/derecha al desplazarse |
| UI | `wrap` | `false` | Desactiva el ajuste automático de líneas largas |
| UI | `list` | `true` | Renderiza caracteres invisibles configurados en `listchars` |
| UI | `listchars` | `{ tab = "» ", trail = "·", nbsp = "␣" }` | Representación visual de tabuladores, espacios finales y espacios duros |
| Edición | `expandtab` | `true` | Convierte tabulaciones en espacios |
| Edición | `tabstop` | `2` | Ancho visual de tabulación de 2 espacios (JS/TS/Lua/YAML por defecto) |
| Edición | `shiftwidth` | `2` | Ancho de indentación de 2 espacios |
| Edición | `smartindent` | `true` | Indentación automática sensible a bloques |
| Edición | `clipboard` | `"unnamedplus"` | Sincroniza el registro sin nombre con el portapapeles del sistema |
| Edición | `undofile` | `true` | Persiste el árbol de deshacer en disco entre sesiones |
| Edición | `updatetime` | `100` | Intervalo de 100 ms para escritura de swap y evento `CursorHold` |
| Búsqueda | `ignorecase` | `true` | Búsqueda insensible a mayúsculas por defecto |
| Búsqueda | `smartcase` | `true` | Reactiva sensibilidad si el patrón contiene mayúsculas |
| Búsqueda | `hlsearch` | `true` | Resalta todas las coincidencias de la búsqueda activa |
| Ventanas | `splitbelow` | `true` | Los splits horizontales se abren debajo de la ventana actual |
| Ventanas | `splitright` | `true` | Los splits verticales se abren a la derecha de la ventana actual |
| Rendimiento | `timeoutlen` | `300` | Tiempo máximo de espera (300 ms) para secuencias mapeadas y `which-key` |
| Rendimiento | `updatetime` | `100` | Declaración redundante con la sección Edición (ver Sección 4) |

### 2.2 Autocomandos (`autocmds.lua`)

Definidos en [../raw_configs/nvim/lua/config/autocmds.lua](../../raw_configs/nvim/lua/config/autocmds.lua) en **6 augroups** con `{ clear = true }`:

| Augroup | Evento | Patrón | Comportamiento |
| :--- | :--- | :--- | :--- |
| `highlight_yank` | `TextYankPost` | `*` | Resalta el texto copiado con `vim.highlight.on_yank({ higroup = "IncSearch", timeout = 200 })` |
| `resize_splits` | `VimResized` | `*` | Preserva la pestaña activa, ejecuta `tabdo wincmd =` para equilibrar splits y retorna a la pestaña original |
| `python_indent` | `FileType` | `python` | Fija `vim.opt_local.tabstop = 4` y `vim.opt_local.shiftwidth = 4` (PEP 8) |
| `csharp_indent` | `FileType` | `cs` | Fija `vim.opt_local.tabstop = 4` y `vim.opt_local.shiftwidth = 4` (convención .NET) |
| `close_with_q` | `FileType` | `help`, `lspinfo`, `man`, `qf`, `checkhealth`, `notify` | Marca el buffer como `buflisted = false` y mapea `q` en modo Normal a `<cmd>close<cr>` |
| `restore_cursor` | `BufReadPost` | `*` | Lee la marca `"` del buffer; si la línea está dentro del rango válido del archivo, restaura la posición con `pcall(vim.api.nvim_win_set_cursor, 0, mark)` |

### 2.3 Atajos Globales (`keymaps.lua`)

Definidos en [../raw_configs/nvim/lua/config/keymaps.lua](../../raw_configs/nvim/lua/config/keymaps.lua) (16 mapeos independientes de plugins):

| Categoría | Modo | Tecla | Acción | Descripción |
| :--- | :---: | :--- | :--- | :--- |
| Ventanas | `n` | `<C-h>` | `<C-w>h` | Mover foco a ventana izquierda |
| Ventanas | `n` | `<C-j>` | `<C-w>j` | Mover foco a ventana inferior |
| Ventanas | `n` | `<C-k>` | `<C-w>k` | Mover foco a ventana superior (ver colisión LSP en Sección 4) |
| Ventanas | `n` | `<C-l>` | `<C-w>l` | Mover foco a ventana derecha |
| Buffers | `n` | `<S-h>` | `<cmd>bprevious<cr>` | Buffer anterior (redefinido por `bufferline.nvim`) |
| Buffers | `n` | `<S-l>` | `<cmd>bnext<cr>` | Buffer siguiente (redefinido por `bufferline.nvim`) |
| Buffers | `n` | `<leader>bd` | `<cmd>bdelete<cr>` | Cerrar buffer actual |
| Edición | `v` | `<` | `<gv` | Indentar a la izquierda manteniendo la selección visual |
| Edición | `v` | `>` | `>gv` | Indentar a la derecha manteniendo la selección visual |
| Edición | `n` | `<A-j>` | `<cmd>m .+1<cr>==` | Mover línea actual hacia abajo y reindentar |
| Edición | `n` | `<A-k>` | `<cmd>m .-2<cr>==` | Mover línea actual hacia arriba y reindentar |
| Edición | `v` | `<A-j>` | `:m '>+1<cr>gv=gv` | Mover selección visual hacia abajo y reindentar |
| Edición | `v` | `<A-k>` | `:m '<-2<cr>gv=gv` | Mover selección visual hacia arriba y reindentar |
| Utilidades | `n` | `<Esc>` | `<cmd>nohl<cr>` | Limpiar resaltado de búsqueda |
| Utilidades | `n` | `<leader>w` | `<cmd>w<cr>` | Guardar buffer actual |
| Utilidades | `n` | `<leader>q` | `<cmd>q<cr>` | Cerrar ventana actual |
| Utilidades | `n` | `<leader>Q` | `<cmd>qa!<cr>` | Forzar salida de todas las ventanas sin guardar |

---

## 3. Catálogo de Módulos de Plugins (`lua/plugins/`)

### 3.1 Language Server Protocol (`lsp.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/lsp.lua](../../raw_configs/nvim/lua/plugins/lsp.lua).

Implementa la **API nativa LSP de Neovim 0.11+** (`vim.lsp.config` y `vim.lsp.enable`) en lugar de la API heredada `lspconfig.<server>.setup()`.

**Plugins declarados:**
* `williamboman/mason.nvim`: gestor de binarios LSP/DAP/linters. Carga bajo comandos `Mason`, `MasonInstall`, `MasonUpdate`, `MasonUninstall`, `MasonLog`. UI con borde redondeado (`rounded`) e iconos `✓`, `➜`, `✗`.
* `neovim/nvim-lspconfig`: carga en `BufReadPre`, `BufNewFile` y comandos `LspInfo`, `LspStart`, `LspRestart`. Dependencias: `mason.nvim`, `mason-lspconfig.nvim` (`automatic_installation = true`) y `Hoffs/omnisharp-extended-lsp.nvim`.
* `b0o/schemastore.nvim`: catálogo de esquemas JSON/YAML cargado en modo diferido (`lazy = true`) con `pcall(require, "schemastore")`.

**Capacidades globales y diagnósticos:**
* Extiende `vim.lsp.protocol.make_client_capabilities()` con `blink.get_lsp_capabilities(capabilities)` (protegido con `pcall`) y lo aplica globalmente vía `vim.lsp.config("*", { capabilities = capabilities })`.
* `vim.diagnostic.config`: `virtual_text = { prefix = "●" }`, `signs = true`, `underline = true`, `update_in_insert = false`, `severity_sort = true`, `float = { border = "rounded", source = "always" }`.

**Servidores LSP instalados y habilitados (14 servidores):**

| Servidor (`vim.lsp.enable`) | Ecosistema | Configuración Específica en `vim.lsp.config` |
| :--- | :--- | :--- |
| `ts_ls` | JS / TS / React / Next / NestJS | Inlay hints: `includeInlayParameterNameHints = "all"`, `includeInlayFunctionReturnTypeHints = true` |
| `eslint` | JS / TS | `on_attach` registra `BufWritePre` por buffer para ejecutar `:EslintFixAll` |
| `html` | HTML | Configuración por defecto de `nvim-lspconfig` |
| `cssls` | CSS / SCSS / Less | Configuración por defecto de `nvim-lspconfig` |
| `jsonls` | JSON | Esquemas desde `schemastore.json.schemas()` (con fallback `{}`) y `validate.enable = true` |
| `tailwindcss` | Tailwind CSS | Configuración por defecto de `nvim-lspconfig` |
| `pyright` | Python | `typeCheckingMode = "basic"`, `autoSearchPaths = true`, `useLibraryCodeForTypes = true` |
| `omnisharp` | C# / .NET | Handler `textDocument/definition` delegado a `omnisharp_extended.handler` (con fallback nativo vía `pcall`) |
| `dockerls` | Dockerfile | Configuración por defecto de `nvim-lspconfig` |
| `docker_compose_language_service` | Docker Compose | Configuración por defecto de `nvim-lspconfig` |
| `yamlls` | YAML / K8s / CI | `schemaStore.enable = true`; esquemas explícitos para `/*.k8s.yaml` (Kubernetes v1.18.0 strict) y `/.github/workflows/*.yml` |
| `bashls` | Bash / Shell | Configuración por defecto de `nvim-lspconfig` |
| `terraformls` | Terraform / IaC | Configuración por defecto de `nvim-lspconfig` |
| `lua_ls` | Lua / Neovim | `workspace.checkThirdParty = false`, `telemetry.enable = false`, `diagnostics.globals = { "vim" }` |

**Keymaps locales al buffer en `LspAttach` (augroup `UserLspConfig`, modo Normal):**

| Tecla | Función | Descripción |
| :--- | :--- | :--- |
| `gd` | `vim.lsp.buf.definition` | Ir a definición |
| `gD` | `vim.lsp.buf.declaration` | Ir a declaración |
| `gr` | `vim.lsp.buf.references` | Ver referencias |
| `gi` | `vim.lsp.buf.implementation` | Ir a implementación |
| `K` | `vim.lsp.buf.hover` | Documentación flotante (hover) |
| `<C-k>` | `vim.lsp.buf.signature_help` | Ayuda de firma de función (sobrescribe `<C-k>` global en el buffer) |
| `<leader>ca` | `vim.lsp.buf.code_action` | Acciones de código (refactoring / quickfix) |
| `<leader>rn` | `vim.lsp.buf.rename` | Renombrar símbolo en el workspace |
| `<leader>D` | `vim.lsp.buf.type_definition` | Ir a definición de tipo |
| `<leader>e` | `vim.diagnostic.open_float` | Mostrar diagnóstico en ventana flotante |
| `[d` | `vim.diagnostic.goto_prev` | Saltar al diagnóstico anterior |
| `]d` | `vim.diagnostic.goto_next` | Saltar al diagnóstico siguiente |

---

### 3.2 Autocompletado (`completion.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/completion.lua](../../raw_configs/nvim/lua/plugins/completion.lua).

* **Plugin:** `saghen/blink.cmp` (`version = "*"`, carga en `InsertEnter`, dependencia `nvim-tree/nvim-web-devicons`).
* **Interfaz y atajos:** `keymap = { preset = "default" }`, `appearance.use_nvim_cmp_as_default = false`, `nerd_font_variant = "mono"`, ventanas de menú y documentación con `border = "rounded"`.
* **Fuentes activas (`sources.default`):**

| Fuente | Proveedor / Módulo | Prioridad / Nota |
| :--- | :--- | :--- |
| `lsp` | Integrado en `blink.cmp` | Capacidades inyectadas desde `lsp.lua` |
| `path` | Integrado en `blink.cmp` | Rutas del sistema de archivos |
| `snippets` | Integrado en `blink.cmp` | Expansión de snippets |
| `buffer` | Integrado en `blink.cmp` | Tokens del buffer activo |
| `dadbod` | `vim_dadbod_completion.blink` | `score_offset = 100` (prioridad alta en buffers SQL) |
| `codecompanion` | `codecompanion.providers.completion.blink` | Comandos y contexto del chat de IA |

---

### 3.3 Análisis Sintáctico (`treesitter.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/treesitter.lua](../../raw_configs/nvim/lua/plugins/treesitter.lua).

* **Plugin:** `nvim-treesitter/nvim-treesitter` (`build = ":TSUpdate"`, carga en `BufReadPost` y `BufNewFile`, protegido con `pcall(require, "nvim-treesitter.configs")`).
* **Política de instalación:** `auto_install = true` y **25 parsers** declarados en `ensure_installed`:
  * **Web / JS / TS (8):** `javascript`, `typescript`, `tsx`, `html`, `css`, `json`, `json5`, `graphql`.
  * **Python (1):** `python`.
  * **C# / .NET (1):** `c_sharp`.
  * **DevSecOps / Infraestructura (6):** `bash`, `dockerfile`, `yaml`, `toml`, `hcl`, `regex`.
  * **Bases de datos (1):** `sql`.
  * **Neovim (3):** `lua`, `vim`, `vimdoc`.
  * **Documentación (2):** `markdown`, `markdown_inline`.
  * **Git (3):** `gitignore`, `gitcommit`, `diff`.
* **Resaltado e indentación:** `highlight.enable = true` e `indent.enable = true`. El resaltado se desactiva automáticamente en archivos cuyo tamaño supere **100 KB** (`100 * 1024` bytes verificados mediante `fs_stat`) para evitar degradación de rendimiento.
* **Selección incremental:**

| Parámetro | Tecla / Valor | Función |
| :--- | :--- | :--- |
| `init_selection` | `<C-space>` | Inicia selección sintáctica sobre el nodo actual |
| `node_incremental` | `<C-space>` | Expande la selección al nodo padre |
| `scope_incremental` | `false` | Deshabilitado |
| `node_decremental` | `<bs>` | Reduce la selección al nodo hijo anterior |

---

### 3.4 Formateo y Linting (`formatting.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/formatting.lua](../../raw_configs/nvim/lua/plugins/formatting.lua).

#### Formateo (`stevearc/conform.nvim`)

Carga en `BufWritePre` y comando `ConformInfo`. Ejecuta formateo automático al guardar (`format_on_save = { timeout_ms = 3000, lsp_fallback = true }`) y expone el atajo manual `<leader>cf` (`async = true, lsp_fallback = true`).

| Filetypes | Formatters (`formatters_by_ft`) |
| :--- | :--- |
| `lua` | `stylua` |
| `python` | `ruff_format`, `black` |
| `javascript`, `typescript`, `javascriptreact`, `typescriptreact` | `prettier` |
| `html`, `css`, `scss`, `json`, `jsonc`, `yaml`, `markdown` | `prettier` |
| `cs` | `csharpier` |
| `sql` | `sql_formatter` |
| `sh`, `bash` | `shfmt` |
| `terraform`, `hcl` | `terraform_fmt` |

#### Linting Asíncrono (`mfussenegger/nvim-lint`)

Carga en `BufReadPre` y `BufNewFile`. Registra el augroup `nvim_lint` que invoca `require("lint").try_lint()` en los eventos `BufWritePost`, `BufReadPost` e `InsertLeave`.

| Filetype | Linter (`linters_by_ft`) |
| :--- | :--- |
| `python` | `ruff` |
| `javascript` | `eslint_d` |
| `typescript` | `eslint_d` |
| `sh` | `shellcheck` |
| `dockerfile` | `hadolint` |
| `terraform` | `tflint` |

---

### 3.5 Depuración — Debug Adapter Protocol (`dap.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/dap.lua](../../raw_configs/nvim/lua/plugins/dap.lua).

* **Plugins:** `mfussenegger/nvim-dap`, `rcarriga/nvim-dap-ui` (dependencia `nvim-neotest/nvim-nio`) y `jay-babu/mason-nvim-dap.nvim` (dependencia `mason.nvim`).
* **Adaptadores gestionados por Mason:** `automatic_installation = true`, `ensure_installed = { "debugpy", "netcoredbg" }`, `handlers = {}`.
* **Layout de `nvim-dap-ui`:**
  * Panel izquierdo (ancho `40`): `scopes`, `breakpoints`, `stacks`, `watches` (0.25 cada uno).
  * Panel inferior (alto `10`): `repl`, `console` (0.50 cada uno).
  * Ventanas flotantes con `border = "rounded"`.
  * Ciclo de vida automatizado: `dapui.open()` en `listeners.after.event_initialized` y `dapui.close()` en `listeners.before.event_terminated` y `listeners.before.event_exited`.

**Signos en el gutter:**

| Signo | Glifo | Highlight (`texthl`) | `linehl` |
| :--- | :---: | :--- | :--- |
| `DapBreakpoint` | `●` | `DiagnosticError` | (ninguno) |
| `DapBreakpointCondition` | `◆` | `DiagnosticWarn` | (ninguno) |
| `DapLogPoint` | `»` | `DiagnosticInfo` | (ninguno) |
| `DapStopped` | `→` | `DiagnosticOk` | `Visual` |
| `DapBreakpointRejected` | `✕` | `DiagnosticError` | (ninguno) |

**Keymaps de depuración (modo Normal):**

| Tecla | Acción | Descripción |
| :--- | :--- | :--- |
| `<F5>` | `require("dap").continue()` | Iniciar o continuar ejecución |
| `<F10>` | `require("dap").step_over()` | Paso sobre (Step Over) |
| `<F11>` | `require("dap").step_into()` | Paso dentro (Step Into) |
| `<F12>` | `require("dap").step_out()` | Paso fuera (Step Out) |
| `<leader>db` | `require("dap").toggle_breakpoint()` | Alternar breakpoint (ver colisión con `dadbod.lua` en Sección 4) |
| `<leader>dB` | `vim.ui.input` -> `dap.set_breakpoint(input)` | Breakpoint condicional interactivo |
| `<leader>du` | `require("dapui").toggle()` | Alternar interfaz de depuración |
| `<leader>dr` | `require("dap").repl.open()` | Abrir consola REPL de DAP |
| `<leader>dl` | `require("dap").run_last()` | Re-ejecutar última sesión de depuración |

---

### 3.6 Pruebas Unitarias (`testing.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/testing.lua](../../raw_configs/nvim/lua/plugins/testing.lua).

* **Plugin principal:** `nvim-neotest/neotest`.
* **Dependencias base:** `nvim-nio`, `plenary.nvim`, `FixCursorHold.nvim`, `nvim-treesitter`.
* **Salida y Quickfix:** `status.virtual_text = true`, `output.open_on_run = true`. Al abrir la lista quickfix intenta `:Trouble qflist open` vía `pcall(require, "trouble")` y recurre a `:copen` en caso contrario.

**Adaptadores configurados (4 adaptadores):**

| Adaptador | Ecosistema / Frameworks | Configuración Específica |
| :--- | :--- | :--- |
| `nvim-neotest/neotest-python` | Python (`pytest`, `unittest`) | `dap = { justMyCode = false }` |
| `haydenmeade/neotest-jest` | JS / TS (Jest) | Función `jestConfigFile`: detecta rutas monorepo bajo `/apps/` o `/packages/` para resolver el `jest.config.js` del subpaquete; en caso contrario usa `vim.fn.getcwd() .. "/jest.config.js"` |
| `marilari88/neotest-vitest` | JS / TS (Vitest) | Configuración por defecto |
| `Issafalcon/neotest-dotnet` | C# / .NET (`xUnit`, `NUnit`, `MSTest`) | `dap = { type = "coreclr" }` |

**Keymaps de pruebas (modo Normal):**

| Tecla | Acción | Descripción |
| :--- | :--- | :--- |
| `<leader>tr` | `require("neotest").run.run()` | Ejecutar prueba más cercana al cursor |
| `<leader>tf` | `require("neotest").run.run(vim.fn.expand("%"))` | Ejecutar todas las pruebas del archivo actual |
| `<leader>td` | `require("neotest").run.run({ strategy = "dap" })` | Depurar prueba más cercana mediante DAP |
| `<leader>ts` | `require("neotest").summary.toggle()` | Alternar panel lateral de resumen |
| `<leader>to` | `require("neotest").output.open({ enter = true, auto_close = true })` | Mostrar salida de la prueba en ventana flotante |
| `<leader>tS` | `require("neotest").run.stop()` | Detener ejecución de pruebas en curso |

---

### 3.7 Cliente de Bases de Datos (`dadbod.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/dadbod.lua](../../raw_configs/nvim/lua/plugins/dadbod.lua).

* **Plugins:** `tpope/vim-dadbod` (`lazy = true`), `kristijanhusak/vim-dadbod-ui` y `kristijanhusak/vim-dadbod-completion` (`ft = { "sql", "mysql", "plsql" }`, integrado como proveedor en `blink.cmp`).
* **Comandos de activación:** `DBUI`, `DBUIToggle`, `DBUIAddConnection`, `DBUIFindBuffer`.
* **Parámetros globales (`init`):**
  * `vim.g.db_ui_use_nerd_fonts = 1`, `vim.g.db_ui_show_database_navigation = 1`, `vim.g.db_ui_winwidth = 35`.
  * `vim.g.db_ui_save_location = vim.fn.stdpath("data") .. "/db_ui_queries"`: almacena consultas guardadas en `~/.local/share/nvim/db_ui_queries`, fuera del repositorio Git de dotfiles.
  * **Gestión de credenciales:** si existe la variable de entorno `DB_UI_CONNECTIONS` (definida en `~/.config/zsh/conf.d/secrets.zsh`, fuera de control de versiones), asigna `vim.g.db_ui_env_variable_connections = "DB_UI_CONNECTIONS"`.
* **Requisito externo:** requiere el cliente CLI del motor correspondiente en el sistema (por ejemplo, `default-mysql-client` en Debian).

**Keymaps:**

| Tecla | Comando | Descripción |
| :--- | :--- | :--- |
| `<leader>db` | `<cmd>DBUIToggle<cr>` | Alternar explorador de bases de datos (ver colisión con `dap.lua` en Sección 4) |
| `<leader>da` | `<cmd>DBUIAddConnection<cr>` | Añadir conexión interactivamente |
| `<leader>df` | `<cmd>DBUIFindBuffer<cr>` | Asociar buffer SQL a una conexión |

---

### 3.8 Control de Versiones (`git.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/git.lua](../../raw_configs/nvim/lua/plugins/git.lua).

#### Indicadores y Hunks (`lewis6991/gitsigns.nvim`)

Carga en `BufReadPre` y `BufNewFile`.

* **Signos configurados:** `add = "▎"`, `change = "▎"`, `changedelete = "▎"`, `untracked = "▎"`, `delete = ""`, `topdelete = ""`.
* **Keymaps registrados por buffer en `on_attach`:**

| Modo | Tecla | Función | Descripción |
| :---: | :--- | :--- | :--- |
| `n` | `]g` | `gs.next_hunk` | Saltar al siguiente hunk |
| `n` | `[g` | `gs.prev_hunk` | Saltar al hunk anterior |
| `n` | `<leader>gs` | `gs.stage_hunk` | Hacer stage del hunk actual |
| `v` | `<leader>gs` | `gs.stage_hunk({ line("."), line("v") })` | Hacer stage de las líneas seleccionadas |
| `n` | `<leader>gr` | `gs.reset_hunk` | Revertir hunk actual |
| `n` | `<leader>gS` | `gs.stage_buffer` | Hacer stage del buffer completo |
| `n` | `<leader>gR` | `gs.reset_buffer` | Revertir buffer completo |
| `n` | `<leader>gu` | `gs.undo_stage_hunk` | Deshacer último stage de hunk |
| `n` | `<leader>gp` | `gs.preview_hunk` | Vista previa flotante del hunk |
| `n` | `<leader>gb` | `gs.blame_line({ full = true })` | Blame completo de la línea actual |
| `n` | `<leader>gd` | `gs.diffthis` | Diff del archivo contra el índice |
| `n` | `<leader>gD` | `gs.diffthis("~")` | Diff del archivo contra `HEAD~1` |

#### Interfaz TUI (`kdheepak/lazygit.nvim`)

Dependencia `plenary.nvim`. Comandos: `LazyGit`, `LazyGitConfig`, `LazyGitCurrentFile`, `LazyGitFilter`.

| Tecla | Comando | Descripción |
| :--- | :--- | :--- |
| `<leader>gg` | `<cmd>LazyGit<cr>` | Abrir LazyGit en el repositorio actual |
| `<leader>gf` | `<cmd>LazyGitCurrentFile<cr>` | Abrir historial de LazyGit para el archivo actual |

---

### 3.9 Navegación y Búsqueda (`navigation.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/navigation.lua](../../raw_configs/nvim/lua/plugins/navigation.lua).

#### Búsqueda Difusa (`ibhagwan/fzf-lua`)

Carga en `VeryLazy`. Ventana con `border = "rounded"` y vista previa en disposición `vertical` (`down:55%`).

| Tecla | Comando | Descripción |
| :--- | :--- | :--- |
| `<leader>f` | `<cmd>FzfLua files<cr>` | Buscar archivos en el proyecto |
| `<leader>sg` | `<cmd>FzfLua live_grep<cr>` | Búsqueda de texto en vivo (`ripgrep`) |
| `<leader>sb` | `<cmd>FzfLua buffers<cr>` | Buscar entre buffers abiertos |
| `<leader>sr` | `<cmd>FzfLua oldfiles<cr>` | Archivos abiertos recientemente |
| `<leader>sc` | `<cmd>FzfLua commands<cr>` | Buscar comandos de Neovim |
| `<leader>sd` | `<cmd>FzfLua diagnostics_document<cr>` | Diagnósticos LSP del documento actual |
| `<leader>ss` | `<cmd>FzfLua lsp_document_symbols<cr>` | Símbolos LSP del documento actual |
| `<leader>sS` | `<cmd>FzfLua lsp_workspace_symbols<cr>` | Símbolos LSP en todo el workspace |

#### Gestor de Archivos (`mikavilpas/yazi.nvim`)

Carga en `VeryLazy`. Envuelve el binario `yazi` provisto por Home Manager.

| Tecla | Comando | Descripción |
| :--- | :--- | :--- |
| `<leader>y` | `<cmd>Yazi<cr>` | Abrir Yazi ubicado en el archivo actual |
| `<leader>Y` | `<cmd>Yazi cwd<cr>` | Abrir Yazi en el directorio de trabajo actual |

---

### 3.10 Herramientas de Edición y Terminal (`editor.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/editor.lua](../../raw_configs/nvim/lua/plugins/editor.lua).

| Plugin | Carga | Configuración y Keymaps |
| :--- | :--- | :--- |
| `folke/which-key.nvim` | `VeryLazy` | Ventana `border = "rounded"`. Registra 7 grupos: `<leader>b` (Buffers), `<leader>c` (Código / Format), `<leader>d` (Base de Datos), `<leader>g` (Git), `<leader>s` (Buscar), `<leader>t` (Test / Terminal), `<leader>x` (Diagnósticos) |
| `windwp/nvim-autopairs` | `InsertEnter` | `check_ts = true` (evita emparejar delimitadores dentro de literales de cadena según Treesitter) |
| `kylechui/nvim-surround` | `VeryLazy` | `config = true` (operadores estándar `cs`, `ds`, `ys`) |
| `numToStr/Comment.nvim` | `VeryLazy` | `config = true` (operadores `gcc` en Normal y `gc` en Visual) |
| `folke/trouble.nvim` | `cmd = "Trouble"` | `use_diagnostic_signs = true`. Keymaps: `<leader>xx` (diagnósticos globales), `<leader>xb` (diagnósticos del buffer `filter.buf=0`), `<leader>xl` (location list), `<leader>xq` (quickfix list) |
| `folke/todo-comments.nvim` | `BufReadPost` | `config = true`. Keymaps: `<leader>xt` (`TodoTrouble`), `<leader>st` (`TodoFzfLua`), `]t` (`jump_next`), `[t` (`jump_prev`) |
| `akinsho/toggleterm.nvim` | `keys` / `version = "*"` | `size = 15`, `open_mapping = <C-\>`, `direction = "float"`, `float_opts = { border = "rounded", winblend = 3 }`, `hide_numbers = true`, `shade_terminals = true`, `start_in_insert = true`, `insert_mappings = true`, `terminal_mappings = true`, `persist_size = true`, `close_on_exit = true`. Keymaps: `<leader>tt` (flotante), `<leader>th` (horizontal), `<leader>tv` (vertical `size=60`) |
| `mbbill/undotree` | `keys` | `undotree_WindowLayout = 2`, `undotree_ShortIndicators = 1`. Keymap: `<leader>u` (`UndotreeToggle`) |

---

### 3.11 Interfaz y Estética (`ui.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/ui.lua](../../raw_configs/nvim/lua/plugins/ui.lua).

* **Tema (`projekt0n/github-nvim-theme`):** `lazy = false`, `priority = 1000`. Activa `colorscheme github_dark_default` con estilos tipográficos `comments = "italic"`, `keywords = "bold"`, `types = "italic,bold"`.
* **Barra de estado (`nvim-lualine/lualine.nvim`):** carga en `VeryLazy`. `theme = "auto"`, `globalstatus = true`, deshabilitada en `dashboard`, `lazy`, `alpha`.
  * `lualine_a`: `mode`
  * `lualine_b`: `branch`, `diff`, `diagnostics`
  * `lualine_c`: `filename` con `path = 1` (ruta relativa)
  * `lualine_x`: `encoding`, `fileformat`, `filetype`
  * `lualine_y`: `progress`
  * `lualine_z`: `location`
* **Pestañas de buffers (`akinsho/bufferline.nvim`):** carga en `VeryLazy`. `diagnostics = "nvim_lsp"`, `always_show_bufferline = false`, offsets reservados para `dbui` y `NvimTree`. Keymaps: `<S-h>` (`BufferLineCyclePrev`), `<S-l>` (`BufferLineCycleNext`), `<leader>bp` (`BufferLineTogglePin`).
* **Guías de indentación (`lukas-reineke/indent-blankline.nvim`):** carga en `BufReadPost`, módulo `main = "ibl"`, `indent.char = "│"`, `scope.enabled = true`.
* **Iconos (`nvim-tree/nvim-web-devicons`):** `lazy = true` (cargado bajo demanda por consumidores como `blink.cmp`, `lualine`, `bufferline`).

---

### 3.12 Asistencia con IA (`ai.lua`)

Archivo: [../raw_configs/nvim/lua/plugins/ai.lua](../../raw_configs/nvim/lua/plugins/ai.lua).

#### Completado Inline (`supermaven-inc/supermaven-nvim`)

Carga en `InsertEnter`. Ignora los filetypes `TelescopePrompt`, `dbui` y `dbout`.

| Acción | Tecla (Insert) |
| :--- | :--- |
| `accept_suggestion` | `<Tab>` |
| `clear_suggestion` | `<C-]>` |
| `accept_word` | `<C-j>` |

#### Chat y Edición Inline (`olimorris/codecompanion.nvim`)

Carga en `VeryLazy`. Dependencias: `plenary.nvim`, `nvim-treesitter`, `blink.cmp`.

* **Idioma de salida:** `opts.language = "Spanish"`.
* **Estrategias:** `chat`, `inline` y `agent` enrutadas al adaptador HTTP `gemini`.
* **Adaptador HTTP `gemini`:** extiende el adaptador base `gemini` con modelo por defecto `gemini-3.5-flash` y lista de opciones (`choices`): `gemini-3.5-flash`, `gemini-3.1-flash-lite`, `gemini-3.1-pro-preview`, `gemini-2.0-flash`.

**Slash Commands declarados en `prompt_library` (todos con `strategy = "chat"`, `is_default = true`, `is_slash_cmd = true`, `auto_submit = true`):**

| Slash Command (`short_name`) | Índice | Nombre en Biblioteca | Propósito |
| :--- | :---: | :--- | :--- |
| `iac_sec` | 10 | Auditar Seguridad IaC (DevSecOps) | Audita vulnerabilidades, privilegios, secretos y límites de recursos en Docker, K8s y Terraform |
| `explain` | 11 | Explicar Concepto Avanzado | Desglosa código o conceptos desde analogías base hasta detalle técnico |
| `tests` | 12 | Generar Pruebas Unitarias | Genera suites en `pytest`, Jest, Vitest o xUnit/NUnit con casos límite y mocks |
| `review` | 13 | Revisión de Código y Complejidad (Big O) | Evalúa complejidad temporal/espacial Big O, Clean Code, SOLID, DRY y errores latentes |
| `script` | 14 | Generar Script de Automatización | Genera scripts en Bash (`set -euo pipefail`, `getopt`) o Python (`argparse`, `try-except`, logs con timestamps) |

**Keymaps de CodeCompanion:**

| Modo | Tecla | Comando | Descripción |
| :---: | :--- | :--- | :--- |
| `n`, `v` | `<leader>ac` | `<cmd>CodeCompanionChat Toggle<cr>` | Alternar panel de chat interactivo |
| `n`, `v` | `<leader>ai` | `<cmd>CodeCompanion<cr>` | Edición inline en sitio |
| `n`, `v` | `<leader>ap` | `<cmd>CodeCompanionActions<cr>` | Abrir selector de acciones y Prompt Library |
| `v` | `ga` | `<cmd>CodeCompanionChat Add<cr>` | Añadir fragmento seleccionado al chat |
| `v` | `ge` | `<cmd>CodeCompanion<cr>` | Aplicar edición inline sobre la selección visual |

---

## 4. Observaciones Técnicas y Colisiones Conocidas

El análisis directo de los 18 archivos en [../raw_configs/nvim/](../../raw_configs/nvim/) identifica los siguientes solapamientos y particularidades operativas reales:

> [!WARNING]
> **Colisión de atajo `<leader>db` entre `dadbod.lua` y `dap.lua`:**
> Tanto [../raw_configs/nvim/lua/plugins/dadbod.lua](../../raw_configs/nvim/lua/plugins/dadbod.lua) (`<cmd>DBUIToggle<cr>`) como [../raw_configs/nvim/lua/plugins/dap.lua](../../raw_configs/nvim/lua/plugins/dap.lua) (`require("dap").toggle_breakpoint()`) registran `<leader>db` en modo Normal como disparador `keys` de `lazy.nvim`. El último módulo procesado sobrescribe al anterior, impidiendo acceder a una de las dos funciones mediante ese atajo. Asimismo, en [../raw_configs/nvim/lua/plugins/editor.lua](../../raw_configs/nvim/lua/plugins/editor.lua) el grupo `<leader>d` está etiquetado en `which-key` únicamente como `Base de Datos`, aunque también contiene los atajos de depuración (`<leader>dB`, `<leader>du`, `<leader>dr`, `<leader>dl`).

> [!WARNING]
> **Colisión de `<C-k>` entre navegación de ventanas y `LspAttach`:**
> En [../raw_configs/nvim/lua/config/keymaps.lua](../../raw_configs/nvim/lua/config/keymaps.lua), `<C-k>` navega a la ventana superior (`<C-w>k`). Al adjuntarse un servidor LSP en [../raw_configs/nvim/lua/plugins/lsp.lua](../../raw_configs/nvim/lua/plugins/lsp.lua), el autocomando `LspAttach` registra `<C-k>` localmente en el buffer para `vim.lsp.buf.signature_help`. En cualquier buffer con LSP activo, `<C-k>` invoca ayuda de firma y deja de cambiar de ventana hacia arriba.

* **Sobrescritura prevista de `<S-h>` y `<S-l>`:** [../raw_configs/nvim/lua/config/keymaps.lua](../../raw_configs/nvim/lua/config/keymaps.lua) los asigna a `:bprevious` y `:bnext`; al dispararse `VeryLazy`, [../raw_configs/nvim/lua/plugins/ui.lua](../../raw_configs/nvim/lua/plugins/ui.lua) los reemplaza por `:BufferLineCyclePrev` y `:BufferLineCycleNext` para seguir el orden visual de pestañas.
* **Opción duplicada en `options.lua`:** `opt.updatetime = 100` aparece asignada dos veces en [../raw_configs/nvim/lua/config/options.lua](../../raw_configs/nvim/lua/config/options.lua) (sección Edición y sección Rendimiento) con el mismo valor.
* **Desfase en `raw_configs/nvim/lazy-lock.json`:** `Hoffs/omnisharp-extended-lsp.nvim` está declarado como dependencia de `nvim-lspconfig` en [../raw_configs/nvim/lua/plugins/lsp.lua](../../raw_configs/nvim/lua/plugins/lsp.lua), pero no figura entre las 42 entradas de [../raw_configs/nvim/lazy-lock.json](../../raw_configs/nvim/lazy-lock.json). Esto ocurre porque `lazy.nvim` escribe los cambios de bloqueo en `~/.local/share/nvim/lazy-lock.json` para eludir la inmutabilidad de `/nix/store/`, por lo que el lockfile versionado en el repositorio no se actualiza automáticamente tras añadir nuevos plugins.
* **Grupo `<leader>a` sin etiqueta explícita en `which-key`:** [../raw_configs/nvim/lua/plugins/ai.lua](../../raw_configs/nvim/lua/plugins/ai.lua) registra `<leader>ac`, `<leader>ai` y `<leader>ap`, pero el prefijo `<leader>a` no tiene entrada `group` en `wk.add(...)` dentro de [../raw_configs/nvim/lua/plugins/editor.lua](../../raw_configs/nvim/lua/plugins/editor.lua).
* **Signos vacíos en `gitsigns.nvim`:** en [../raw_configs/nvim/lua/plugins/git.lua](../../raw_configs/nvim/lua/plugins/git.lua), `signs.delete.text` y `signs.topdelete.text` están definidos como cadenas vacías (`""`).

---

## 5. Dependencias Externas Declaradas en Home Manager

Para evitar dependencias implícitas del sistema base en herramientas de edición, búsqueda, compilación de gramáticas y calidad de código, [../modules/apps.nix](../../modules/apps.nix) declara los siguientes paquetes en `home.packages`:

| Paquete Nix (`modules/apps.nix`) | Módulo de Neovim Consumidor | Función |
| :--- | :--- | :--- |
| `neovim` | Todos | Binario principal del editor |
| `tree-sitter` | [treesitter.lua](../../raw_configs/nvim/lua/plugins/treesitter.lua) | CLI para compilación de parsers de `nvim-treesitter` |
| `ripgrep` | [navigation.lua](../../raw_configs/nvim/lua/plugins/navigation.lua) | Motor de `FzfLua live_grep` y búsqueda de `todo-comments.nvim` |
| `fd` | [navigation.lua](../../raw_configs/nvim/lua/plugins/navigation.lua) | Listado rápido de archivos en `FzfLua files` |
| `stylua` | [formatting.lua](../../raw_configs/nvim/lua/plugins/formatting.lua) | Formatter para archivos Lua (`conform.nvim`) |
| `shfmt` | [formatting.lua](../../raw_configs/nvim/lua/plugins/formatting.lua) | Formatter para scripts `sh` y `bash` (`conform.nvim`) |
| `shellcheck` | [formatting.lua](../../raw_configs/nvim/lua/plugins/formatting.lua) | Linter estático de scripts shell (`nvim-lint`) |
| `ruff` | [formatting.lua](../../raw_configs/nvim/lua/plugins/formatting.lua) | Formatter (`ruff_format`) y linter (`ruff`) para Python |
| `lazygit` | [git.lua](../../raw_configs/nvim/lua/plugins/git.lua) | Binario TUI invocado por `lazygit.nvim` |
| `yazi` | [navigation.lua](../../raw_configs/nvim/lua/plugins/navigation.lua) | Gestor de archivos TUI invocado por `yazi.nvim` |

> [!NOTE]
> El resto de servidores LSP (`ts_ls`, `eslint`, `pyright`, `omnisharp`, `yamlls`, `terraformls`, `lua_ls`, etc.) y adaptadores DAP (`debugpy`, `netcoredbg`) se instalan en `~/.local/share/nvim/mason/` mediante `mason.nvim`, `mason-lspconfig.nvim` y `mason-nvim-dap.nvim`, apoyándose en los runtimes declarados en [../modules/apps.nix](../../modules/apps.nix) (`nodejs_22`, `pnpm`, `uv`, `rustup`). Herramientas adicionales como `prettier`, `black`, `csharpier`, `sql_formatter`, `terraform_fmt`, `eslint_d`, `hadolint`, `tflint` y clientes de base de datos (`default-mysql-client`) se resuelven desde `PATH` del entorno de usuario o paquetes del sistema base.

---

## 6. Navegación

* Volver al catálogo maestro: **[00 — Catálogo Maestro de Documentación Técnica](../00-indice-general.md)**.
* Volver a la guía principal del repositorio: **[README.md](../../README.md)**.
