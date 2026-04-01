-- Parses the output from Evince inverse search request, and then goes to the
-- appropriate .tex line (only if the current buffer is the .tex file
-- corresponding to Evince's .pdf file).
local texlab_parse_dbus_monitor_output = function(_, data)
    --[[
    The actual output from dbus-monitor looks something like:
    ```
    signal time=1691002304.407054 sender=:1.6295 -> destination=(null destination) serial=784 path=/org/gnome/evince/Window/0; interface=org.gnome.evince.Window; member=SyncSource
       string "file:///home/lucas/Documents/research/anisotropic-nematic-structure/anisotropic_nematic_structure.tex"
       struct {
          int32 43
          int32 -1
       }
       uint32 620774289
    ```
    so we just grab the 2nd and 4th lines to process
    --]]

    local data_str = ''
    for _, s in ipairs(data) do
        data_str = data_str .. s .. '\n'
    end

    local filename_pattern = 'string "file://(.*%.tex)"'
    local _, _, filename = string.find(data_str, filename_pattern)

    if filename ~= vim.api.nvim_buf_get_name(0) then
        return
    end

    local line_number_pattern = 'int32 (%d+)'
    local line_number
    _, _, line_number = string.find(data_str, line_number_pattern)

    if not line_number then
        return
    end

    local code_row = tonumber(line_number)
    vim.api.nvim_win_set_cursor(0, {code_row, 0})
end

-- Print error if received from Evince inverse search
local on_stderr = function(_, data)
    for _, s in pairs(data) do
        print(s)
    end
end

-- Monitors for inverse search request from Evince using `dbus-monitor`
-- terminal command. If it receives a request, it tries to move cursor cursor
-- to the requested line in the buffer holding the .tex file corresponding to
-- the .pdf in Evince.
local function buf_inverse()
    vim.fn.jobstart({'dbus-monitor',
                     'type=signal,interface=org.gnome.evince.Window,member=SyncSource'},
                     { on_stdout = texlab_parse_dbus_monitor_output,
                       on_stderr = on_stderr })
end

-- Implements forward search in Evince by calling `gdbus` terminal command.
-- First command brings up current buffer document (or does nothing if it is
-- already up), second does forward search dependent on where the cursor is 
-- located.
local function evince_buf_search()
    local tex_file = vim.api.nvim_buf_get_name(0)
    local strip_extension_pattern = '(.*)%.tex'
    local _, _, filename_stripped_extension = string.find(tex_file, strip_extension_pattern)

    local gdbus_id_command = { 'gdbus', 'call', '--session',
                               '-d', 'org.gnome.evince.Daemon',
                               '-o', '/org/gnome/evince/Daemon',
                               '-m', 'org.gnome.evince.Daemon.FindDocument',
                               string.format('file://%s.pdf', filename_stripped_extension),
                               'true'}

    local find_id_output = vim.fn.system(gdbus_id_command)

    local id_pattern = "%('(.*)',%)"
    local _, _, evince_id = string.find(find_id_output, id_pattern)

    local code_row, _ = unpack(vim.api.nvim_win_get_cursor(0))
    local gdbus_sync_command = { 'gdbus', 'call', '--session',
                                 '--dest', string.format('%s', evince_id),
                                 '--object-path', '/org/gnome/evince/Window/0',
                                 '--method', 'org.gnome.evince.Window.SyncView',
                                 string.format('"%s"', tex_file),
                                 string.format('(%d, 1)', code_row), '0' }

    vim.fn.system(gdbus_sync_command)
end

-- If an LSP server is attached, and it's texlab, then start monitoring for
-- inverse search, and implement a user command for forward search
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('evince.search', {}),
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if client.name ~= 'texlab' then
      return
    end

    buf_inverse()
    local buffer = ev.buf
    local description = 'Forward search from current position in Evince'
    local command_name = 'EvinceForward'
    vim.api.nvim_buf_create_user_command(buffer,
                                         command_name,
                                         evince_buf_search,
                                         { desc = description })

  end,
})
