local M = {}
local cleanup_debugger

M.setup = function(opts)
    M._lspPath = opts.lspPath
    M._verseProjectPath = opts.verseProjectPath

    local debugger_enabled = opts.debugger and opts.debugger.enabled == true
    if cleanup_debugger then
        cleanup_debugger(not debugger_enabled)
        cleanup_debugger = nil
    end
    if debugger_enabled then
        cleanup_debugger = require('nvim_verse.debugger').setup(opts.debugger)
    end
end

M.StartVerseLSP = function()
    local projectPath = vim.fn.getcwd()
    local projectName = vim.fs.basename(vim.fs.dirname(projectPath))
    local clientId = vim.lsp.start({
		name = 'verse-lsp',
		cmd = {M._lspPath},
		workspace_folders = {
			-- {uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/Fortnite'), name = 'Fortnite'},
			-- {uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/UnrealEngine'), name = 'UnrealEngine'},
			-- {uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/Verse'), name = 'Verse'},
			{uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/Digest/BuiltIn'), name = 'BuiltIn'},
			{uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/Digest/'..projectName..'-Assets'), name = projectName..'BuiltIn/Assets'},
			-- {uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/'..projectName..'-Assets'), name = projectName..'/Assets'},
			{uri = vim.uri_from_fname(M._verseProjectPath..'/'..projectName..'/vproject'), name = 'vproject'},
			{uri = vim.uri_from_fname(projectPath), name = projectName}
		}
	})
	if clientId ~= nil then
		vim.lsp.buf_attach_client(0, clientId)
	end
end

vim.api.nvim_create_autocmd('BufEnter', {
    pattern = {'*.verse'},
	callback = function()
        M.StartVerseLSP()
	end
})

return M
