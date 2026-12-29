# Run formatting checks, diagnostics and navigation tests
check: lint test

# Format Lua and verify syntax tree equivalence
fmt:
    stylua --verify .

# Check Lua and shell scripts without modifying files
lint:
    stylua --check .
    selene plugin rex.lua tests/test.lua
    shellcheck tests/integration.sh
    PATH="$PATH:$HOME/.local/share/nvim/mason/bin" lua-language-server --check=. --checklevel=Warning

# Exercise Neovim splits and validate the Rex config
test:
    NVIM_LOG_FILE=/dev/null nvim --headless -u NONE -i NONE -n -l tests/test.lua
    rex config check rex.lua > /dev/null

# Verify pane navigation on a temporary Rex server
integration:
    bash tests/integration.sh
