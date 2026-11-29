if vim.g.loaded_packview then
	return
end
vim.g.loaded_packview = true

vim.api.nvim_create_user_command("PackView", function()
	require("packview").open()
end, { desc = "Installed plugins" })

vim.api.nvim_create_user_command("PackViewUpdate", function()
	vim.pack.update(nil, { force = true })
end, { desc = "Update every plugin" })

vim.keymap.set("n", "<leader>ps", "<cmd>PackView<cr>", { desc = "Plugins", silent = true })
vim.keymap.set("n", "<leader>pU", "<cmd>PackViewUpdate<cr>", { desc = "Update plugins", silent = true })
