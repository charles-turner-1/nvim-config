return {
  "mrcjkb/rustaceanvim",
  opts = function(_, opts)
    local rust_analyzer = vim.fn.stdpath "data" .. "/mason/bin/rust-analyzer"
    if vim.fn.executable(rust_analyzer) == 1 then opts.server.cmd = { rust_analyzer } end

    local on_attach = opts.server.on_attach
    opts.server.on_attach = function(client, bufnr)
      require("astrolsp").on_attach(client, bufnr)
      if on_attach then on_attach(client, bufnr) end
    end

    return opts
  end,
}
