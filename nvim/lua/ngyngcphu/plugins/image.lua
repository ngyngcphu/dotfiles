return {
  "3rd/image.nvim",
  build = false, -- don't build the magick rock, we use magick_cli processor
  event = "VeryLazy",
  keys = {
    -- hide images while scrolling through an image-heavy file, show them again after
    {
      "<leader>it",
      function()
        local image = require("image")
        if image.is_enabled() then image.disable() else image.enable() end
        vim.notify("Images " .. (image.is_enabled() and "on" or "off"))
      end,
      desc = "Toggle images in markdown",
    },
  },
  init = function()
    -- magick_cli renders SVGs with ImageMagick's built-in renderer, which needs a font map.
    -- Homebrew's ImageMagick has none, so any SVG with text fails ("unable to read font `'").
    local dir = vim.fn.stdpath("config") .. "/imagemagick"
    if vim.uv.fs_stat(dir .. "/type.xml") then
      local current = vim.env.MAGICK_CONFIGURE_PATH
      vim.env.MAGICK_CONFIGURE_PATH = current and (dir .. ":" .. current) or dir
    end
  end,
  opts = {
    -- `kitty` backend uses the Kitty Graphics Protocol.
    -- iTerm2 >= 3.5 supports it natively, and it works inside Tmux
    -- (tmux >= 3.3 with `allow-passthrough on`).
    backend = "kitty",
    processor = "magick_cli",
    integrations = {
      markdown = {
        enabled = true,
        clear_in_insert_mode = false,
        download_remote_images = true,
        only_render_image_at_cursor = false,
        only_render_image_at_cursor_mode = "popup",
        floating_windows = false,
        filetypes = { "markdown", "vimwiki" },
      },
      asciidoc = {
        enabled = true,
        filetypes = { "asciidoc", "adoc" },
      },
      neorg = {
        enabled = true,
        filetypes = { "norg" },
      },
      rst = { enabled = true },
      typst = {
        enabled = true,
        filetypes = { "typst" },
      },
      html = { enabled = false },
      css = { enabled = false },
    },
    max_width_window_percentage = 50,
    max_height_window_percentage = 50,
    window_overlap_clear_enabled = false,
    -- images are drawn by iTerm2 on top of tmux, which does not know about them: without this, an
    -- image stays on screen after switching to another tmux window (it is redrawn on return)
    tmux_show_only_in_active_window = true,
    hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },
  },
  config = function(_, opts)
    require("image").setup(opts)

    -- Image size on a Retina screen inside tmux: tmux reports cells in points (8x17), but iTerm2 draws
    -- image pixels as screen pixels (16x34 per cell). Images were made for 8x17 cells and came out
    -- at half size, leaving a big blank gap under each one. Use the real cell size that tmux knows
    -- (client_cell_width/height): images then fill their space and are sharp.
    local term = require("image/utils").term
    local get_size = term.get_size
    local scale, scaled_for = 1, nil
    term.get_size = function()
      local size = get_size()
      if not size or not vim.env.TMUX then return size end
      if scaled_for ~= size.cell_height then -- once, and again when the font size changes
        scaled_for, scale = size.cell_height, 1
        local real = tonumber(vim.trim(vim.fn.system({ "tmux", "display", "-p", "#{client_cell_height}" })))
        if vim.v.shell_error == 0 and real and real > size.cell_height then scale = real / size.cell_height end
      end
      if scale == 1 then return size end
      return vim.tbl_extend("force", size, {
        screen_x = size.screen_x * scale,
        screen_y = size.screen_y * scale,
        cell_width = size.cell_width * scale,
        cell_height = size.cell_height * scale,
      })
    end
    -- and tell the terminal how many cells the image covers (kitty `c`/`r`), so it is scaled to
    -- exactly the space reserved for it even if the pixel size is still off
    local kitty = require("image/backends/kitty/helpers")
    local write_graphics_at = kitty.write_graphics_at
    kitty.write_graphics_at = function(config, x, y)
      local size = term.get_size()
      if size and config.display_width and config.display_height and not config.display_columns then
        config.display_columns = math.max(1, math.floor(config.display_width / size.cell_width + 0.5))
        config.display_rows = math.max(1, math.floor(config.display_height / size.cell_height + 0.5))
      end
      return write_graphics_at(config, x, y)
    end

    -- Scrolling lag in files with many images: every scroll step queued a re-render of all images in
    -- the window, up to three times (scroll event, redraw, markdown integration), each on the very
    -- next tick. A trackpad sends scroll steps faster than that work finishes, so input piled up and
    -- the view trailed behind (measured: ~1300 scroll steps -> ~23000 image renders, ~10 s of work).
    -- Run the queued renders at most every 40 ms instead, each one once (latest request wins).
    local scheduler = require("image/utils/render_scheduler")
    local queued, order, timer = {}, {}, nil
    scheduler.schedule = function(key, callback)
      if not queued[key] then order[#order + 1] = key end
      queued[key] = callback
      if timer then return end
      timer = vim.defer_fn(function()
        timer = nil
        local jobs, keys = queued, order
        queued, order = {}, {}
        for _, k in ipairs(keys) do
          if jobs[k] then jobs[k]() end
        end
      end, 40)
    end
    scheduler.clear = function()
      queued, order = {}, {}
    end
    -- and skip images that are not drawn and are out of view: the renderer would bail out on them
    -- anyway ("below viewport" / "above topline"), but only after costly window and fold checks.
    -- Drawn images still go through it, so they are cleared when they scroll out.
    local renderer = require("image/renderer")
    local render = renderer.render
    renderer.render = function(image)
      local win = image.window
      if image.inline and not image.is_rendered and win and image.geometry and image.geometry.y
        and vim.api.nvim_win_is_valid(win)
      then
        local line = image.geometry.y + 1
        if line > vim.fn.line("w$", win) or line < vim.fn.line("w0", win) - 1 then return false end
      end
      return render(image)
    end
    -- and keep what image.nvim asks tmux on every render or clear (each a `tmux` call of ~10 ms): the
    -- pane position, and the active pane's tty (asked on every image that scrolls out). They only
    -- change when the pane is resized or focus moves, which Neovim is told about.
    local tmux = require("image/utils").tmux
    local cached = {}
    for _, name in ipairs({ "get_pane_position", "get_pane_tty" }) do
      local original = tmux[name]
      tmux[name] = function()
        if cached[name] == nil then cached[name] = original() end
        return cached[name]
      end
    end
    vim.api.nvim_create_autocmd({ "VimResized", "FocusGained", "FocusLost" }, {
      group = vim.api.nvim_create_augroup("UserImageTmuxCache", { clear = true }),
      callback = function() cached = {} end,
    })

    -- Garbled screen / scrolling looks frozen: since Neovim 0.10 the screen is drawn by a separate
    -- UI process, but image.nvim writes its escape codes straight to the terminal from the editor
    -- process. When both write at once (e.g. while scrolling past many images), their escape codes get
    -- mixed: raw codes like `;158;100m[48;2;1;22;40m` show up as text and old lines stay on screen.
    -- Neovim 0.12's nvim_ui_send hands the data to the UI, which writes it in order with the screen.
    if vim.api.nvim_ui_send then
      for i = 1, math.huge do
        local name = debug.getupvalue(kitty.write, i)
        if not name then break end
        if name == "stdout" then
          debug.setupvalue(kitty.write, i, {
            write = function(_, data)
              -- image.nvim saves/restores the cursor around each image with CSI s / CSI u. tmux keeps
              -- iTerm2's left/right margin mode on (for side-by-side panes), and in that mode CSI s
              -- means "set margins", so the cursor was never saved: iTerm2's cursor ended up
              -- somewhere else than tmux thinks and the screen broke into repeated lines. ESC 7 /
              -- ESC 8 always save/restore the cursor. (Inside tmux passthrough, ESC is doubled.)
              data = data:gsub("\27(\27?)%[s", "\27%17"):gsub("\27(\27?)%[u", "\27%18")
              vim.api.nvim_ui_send(data)
            end,
          })
          break
        end
      end
    end

    -- Images left on screen after switching to another buffer: image.nvim's own check stops at the
    -- first image whose window or buffer is gone, so the images after it are never cleared.
    -- Clear every image whose window no longer shows its buffer.
    local image_api = require("image")
    vim.api.nvim_create_autocmd({ "BufLeave", "BufWinLeave", "WinClosed", "TabEnter" }, {
      group = vim.api.nvim_create_augroup("UserImageClear", { clear = true }),
      callback = function()
        vim.schedule(function()
          local tab_wins = {}
          for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do tab_wins[w] = true end
          for _, img in ipairs(image_api.get_images()) do
            local win, buf = img.window, img.buffer
            local shown = win
              and vim.api.nvim_win_is_valid(win)
              and tab_wins[win]
              and (not buf or (vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_win_get_buf(win) == buf))
            if win and not shown and img.is_rendered then img:clear(true) end
          end
        end)
      end,
    })
    -- image.nvim rebuilds every image on each text change and asks ImageMagick for its format
    -- and size each time: two blocking calls per image (~0.1 s each for an SVG), so typing in a
    -- Markdown file with diagrams lags. Cache both answers per file and modification time.
    local magick = require("image/processors/magick_cli")
    for _, name in ipairs({ "get_format", "get_dimensions" }) do
      local original, cache = magick[name], {}
      magick[name] = function(path, ...)
        local key = path .. "@" .. vim.fn.getftime(path)
        if cache[key] == nil then cache[key] = original(path, ...) end
        return cache[key]
      end
    end
  end,
}
