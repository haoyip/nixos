{lua, ...}: {
  config.vim = {
    luaConfigRC.session = ''
      local session = {}

      session.dir = vim.fn.stdpath("data") .. "/sessions/"
      session.ignore_dirs = { "^/tmp/" }

      ---@param file string
      ---@return integer
      local function mtime(file)
        local stat = vim.uv.fs_stat(file)
        return stat and stat.mtime.sec or 0
      end

      ---Collapse a directory into a file name that is safe on any filesystem.
      ---@param dir string? Defaults to the current working directory
      ---@return string
      local function filename(dir)
        local name = vim.fs.normalize(dir or vim.uv.cwd())
        name = name:gsub("%W+", "_"):gsub("^_+", ""):gsub("_+$", "")
        return name .. ".vim"
      end

      ---@param dir string?
      ---@return string
      function session.path(dir)
        return session.dir .. filename(dir)
      end

      ---@param dir string
      ---@return boolean
      function session.ignored(dir)
        -- Trailing slash so "/tmp" itself matches the "/tmp/" prefix.
        dir = dir .. "/"
        for _, pattern in ipairs(session.ignore_dirs) do
          if dir:match(pattern) then
            return true
          end
        end
        return false
      end

      ---Write the current session to disk.
      ---@param dir string? Defaults to the current working directory
      ---@return string
      function session.save(dir)
        vim.fn.mkdir(session.dir, "p")
        local file = session.path(dir)
        vim.cmd("mksession! " .. vim.fn.fnameescape(file))
        return file
      end

      ---@param file string
      local function source(file)
        vim.cmd("source " .. vim.fn.fnameescape(file))
      end

      ---Restore the session belonging to a directory, if it exists.
      ---@param dir string? Defaults to the current working directory
      function session.load(dir)
        dir = vim.fs.normalize(dir or vim.uv.cwd())
        local file = session.path(dir)
        if vim.fn.filereadable(file) == 0 then
          vim.notify("No session found for " .. dir, vim.log.levels.WARN)
          return
        end
        source(file)
      end

      function session.autosave()
        local dir = vim.uv.cwd()

        if session.ignored(dir) then
          return
        end

        session.save(dir)
      end

      package.preload["session"] = function()
        return session
      end
    '';

    augroups = [
      {
        name = "session";
      }
    ];

    autocmds = [
      {
        group = "session";
        event = ["VimLeavePre"];
        desc = "Save the session on exit";
        callback = lua ''
          function()
            require("session").autosave()
          end
        '';
      }
    ];

    keymaps = [
      {
        mode = "n";
        key = "<leader>ss";
        lua = true;
        desc = "Restore Session";
        action = ''function() require("session").load() end'';
      }
    ];
  };
}
