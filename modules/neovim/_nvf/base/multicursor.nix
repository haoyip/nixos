{lib, ...}: {
  config.vim = {
    luaConfigRC.multicursor = lib.nvim.dag.entryAnywhere ''
      local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

      local function mc_line_accepts(lnum, vcol)
        local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
        if line == "" then
          return vcol == 1
        end
        return vcol <= vim.fn.virtcol({ lnum, #line })
      end

      local function mc_add_cursor(direction)
        local win = vim.api.nvim_get_current_win()
        local buf = vim.api.nvim_win_get_buf(win)
        local cursor = vim.api.nvim_win_get_cursor(win)
        local vcol = vim.fn.virtcol(".")
        local count = vim.v.count1

        local lnum = cursor[1]
        for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, {})) do
          local mark_lnum = mark[2] + 1
          if direction > 0 then
            lnum = math.max(lnum, mark_lnum)
          else
            lnum = math.min(lnum, mark_lnum)
          end
        end
        local last = vim.api.nvim_buf_line_count(buf)

        local added = 0
        while added < count do
          lnum = lnum + direction
          if lnum < 1 or lnum > last then
            break
          end
          if mc_line_accepts(lnum, vcol) then
            local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1]
            local col = line == "" and 0 or vim.fn.virtcol2col(win, lnum, vcol) - 1
            vim.api.nvim_buf_set_extmark(buf, mc_ns, lnum - 1, col, {})
            added = added + 1
          end
        end

        if added > 0 then
          -- Match vim-visual-multi: motions apply to every cursor.
          vim.bo[buf].follow = true
        end
      end

      local function mc_word_pattern(word)
        local pat = "\\<" .. vim.fn.escape(word, [[\/.*$^~[]]) .. "\\>"
        if vim.o.ignorecase and vim.o.smartcase and word ~= vim.fn.tolower(word) then
          pat = "\\C" .. pat
        end
        return pat
      end

      local function mc_word_matches(buf, word)
        local matches = {}
        for _, m in ipairs(vim.fn.matchbufline(buf, mc_word_pattern(word), 1, "$")) do
          matches[#matches + 1] = {
            lnum = m.lnum,
            start = m.byteidx,
            finish = m.byteidx + #m.text,
            key = m.lnum .. ":" .. m.byteidx,
          }
        end
        return matches
      end

      local function mc_find_index(matches, key)
        for i, m in ipairs(matches) do
          if m.key == key then
            return i
          end
        end
      end

      local function mc_find_containing(matches, lnum, col)
        for i, m in ipairs(matches) do
          if m.lnum == lnum and m.start <= col and col < m.finish then
            return i
          end
        end
      end

      local function mc_step_index(idx, direction, total, wrap)
        if direction > 0 then
          if idx < total then
            return idx + 1
          elseif wrap then
            return 1
          end
        else
          if idx > 1 then
            return idx - 1
          elseif wrap then
            return total
          end
        end
        return nil
      end

      local function mc_set_word_state(buf, word, anchor, focus)
        vim.b[buf]._nvf_mc_word = word
        vim.b[buf]._nvf_mc_anchor = anchor
        vim.b[buf]._nvf_mc_focus = focus
      end

      local function mc_clear_word_state(buf)
        vim.b[buf]._nvf_mc_word = nil
        vim.b[buf]._nvf_mc_anchor = nil
        vim.b[buf]._nvf_mc_focus = nil
      end

      local function mc_select_word(direction)
        local win = vim.api.nvim_get_current_win()
        local buf = vim.api.nvim_win_get_buf(win)
        local mode = vim.api.nvim_get_mode().mode
        local is_visual = mode == "v" or mode == "V" or mode == "\22"
        local count = vim.v.count1

        local word = vim.b[buf]._nvf_mc_word
        local anchor_key = vim.b[buf]._nvf_mc_anchor
        local focus_key = vim.b[buf]._nvf_mc_focus
        local marks = vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, {})
        local continuing = type(word) == "string" and word ~= ""
          and type(anchor_key) == "string"
          and (is_visual or #marks > 0)

        if continuing then
          local cword = vim.fn.expand("<cword>")
          if cword ~= "" and cword ~= word then
            continuing = false
          end
        end

        if not continuing then
          if type(word) == "string" and word ~= "" then
            -- Stale word-selection state: drop its cursors before starting over.
            vim.api.nvim_buf_clear_namespace(buf, mc_ns, 0, -1)
          end
          mc_clear_word_state(buf)
          word = vim.fn.expand("<cword>")
          if word == "" then
            return
          end
          anchor_key = nil
          focus_key = nil
        end

        local matches = mc_word_matches(buf, word)
        if #matches == 0 then
          return
        end

        local anchor_idx = anchor_key and mc_find_index(matches, anchor_key) or nil
        if not anchor_idx then
          local cursor = vim.api.nvim_win_get_cursor(win)
          anchor_idx = mc_find_containing(matches, cursor[1], cursor[2])
          if not anchor_idx then
            if continuing then
              vim.api.nvim_buf_clear_namespace(buf, mc_ns, 0, -1)
              mc_clear_word_state(buf)
            end
            return
          end
        end
        anchor_key = matches[anchor_idx].key
        local focus_idx = continuing and mc_find_index(matches, focus_key) or nil
        focus_idx = focus_idx or anchor_idx
        focus_key = matches[focus_idx].key

        local step
        if continuing then
          step = count
        elseif direction < 0 then
          -- Start backwards from the word under the cursor.
          step = math.max(count, 1)
        else
          step = count - 1
        end

        local mark_keys = {}
        for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, {})) do
          mark_keys[(mark[2] + 1) .. ":" .. mark[3]] = true
        end

        local total = #matches
        local wrap = vim.o.wrapscan
        local added = 0
        local visited = 0
        local idx = focus_idx
        while added < step and visited < total do
          local next_idx = mc_step_index(idx, direction, total, wrap)
          if not next_idx then
            break
          end
          idx = next_idx
          visited = visited + 1
          local m = matches[idx]
          if m.key ~= anchor_key and not mark_keys[m.key] then
            vim.api.nvim_buf_set_extmark(buf, mc_ns, m.lnum - 1, m.start, {})
            mark_keys[m.key] = true
            added = added + 1
            focus_key = m.key
          end
        end

        mc_set_word_state(buf, word, anchor_key, focus_key)

        if added > 0 or not continuing or not is_visual then
          local keys = is_visual and "<Esc>viw" or "viw"
          vim.api.nvim_feedkeys(vim.keycode(keys), "n", false)
        end
      end

      vim.keymap.set("n", "<A-j>", function() mc_add_cursor(1) end, {
        desc = "Add cursor below",
      })
      vim.keymap.set("n", "<A-k>", function() mc_add_cursor(-1) end, {
        desc = "Add cursor above",
      })

      vim.keymap.set({"n", "x"}, "<C-n>", function() mc_select_word(1) end, {
        desc = "Select next matching word",
      })
      vim.keymap.set({"n", "x"}, "<C-p>", function() mc_select_word(-1) end, {
        desc = "Select previous matching word",
      })
    '';
  };
}
