local M = {}

local config = {
    name = 'Attach to UEFN',
    type = 'nvim_verse',
    request = 'attach',
    location = 'remote',
    port = 1963,
}

local function verse_session(dap)
    for _, session in pairs(dap.sessions()) do
        if session.config and session.config.type == config.type then
            return session
        end
    end
end

local disconnecting = setmetatable({}, { __mode = 'k' })

local function detach(dap)
    local session = verse_session(dap)
    if session and not disconnecting[session] then
        disconnecting[session] = true
        session:disconnect({ terminateDebuggee = false })
    end
    return session
end

local function notify(message, level)
    vim.notify('Verse debugger: ' .. message, level)
end

local function register(dap, opts)
    local function adapter(callback)
        if verse_session(dap) then
            notify('Already attached to UEFN.', vim.log.levels.INFO)
            return
        end
        if type(opts.extensionPath) ~= 'string' or opts.extensionPath == '' then
            notify('Set debugger.extensionPath to the Epic Verse extension folder.', vim.log.levels.ERROR)
            return
        end
        local script = vim.fs.normalize(opts.extensionPath .. '/out/debugger/main.js')
        if vim.fn.filereadable(script) ~= 1 then
            notify('Cannot read ' .. script .. '. Check debugger.extensionPath.', vim.log.levels.ERROR)
            return
        end
        local node = vim.fn.exepath('node')
        if node == '' then
            notify('Install Node.js and make node available on PATH.', vim.log.levels.ERROR)
            return
        end
        callback({ type = 'executable', command = node, args = { script } })
    end

    local previous_adapter = dap.adapters[config.type]
    dap.adapters[config.type] = adapter
    local previous_configs = dap.configurations.verse
    local configs = previous_configs or {}
    dap.configurations.verse = configs
    table.insert(configs, config)

    return function(disabling)
        if disabling then
            detach(dap)
        end
        if dap.adapters[config.type] == adapter then
            dap.adapters[config.type] = previous_adapter
        end
        for i, entry in ipairs(dap.configurations.verse or {}) do
            if entry == config then
                table.remove(dap.configurations.verse, i)
                break
            end
        end
        if not previous_configs and dap.configurations.verse == configs and #configs == 0 then
            dap.configurations.verse = nil
        end
    end
end

function M.setup(opts)
    local unregister
    local function get_dap(report_missing)
        local ok, dap = pcall(require, 'dap')
        if not ok then
            if report_missing then
                notify('Install mfussenegger/nvim-dap as a plugin dependency.', vim.log.levels.ERROR)
            end
            return
        end
        if not unregister then
            unregister = register(dap, opts)
        end
        return dap
    end
    get_dap(false)

    local function set_filetype(buf)
        if vim.bo[buf].filetype == '' then
            vim.bo[buf].filetype = 'verse'
        end
    end
    local group = vim.api.nvim_create_augroup('NvimVerseDebugger', { clear = true })
    vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile', 'BufEnter' }, {
        group = group,
        pattern = '*.verse',
        callback = function(event) set_filetype(event.buf) end,
    })
    if vim.api.nvim_buf_get_name(0):match('%.verse$') then
        set_filetype(0)
    end

    vim.api.nvim_create_user_command('VerseDebugAttach', function()
        local dap = get_dap(true)
        if dap then
            dap.run(config, { new = true, filetype = 'verse' })
        end
    end, { desc = 'Attach the Verse debugger to UEFN' })
    vim.api.nvim_create_user_command('VerseDebugDetach', function()
        local dap = get_dap(true)
        if dap and not detach(dap) then
            notify('No active Verse debug session.', vim.log.levels.INFO)
        end
    end, { desc = 'Detach the Verse debugger from UEFN' })

    return function(disabling)
        vim.api.nvim_del_user_command('VerseDebugAttach')
        vim.api.nvim_del_user_command('VerseDebugDetach')
        vim.api.nvim_del_augroup_by_id(group)
        if unregister then
            unregister(disabling)
        end
    end
end

return M
