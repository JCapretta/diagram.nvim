.PHONY: test reproduce-mermaid-race

test:
	NVIM_LOG_FILE=/dev/null nvim --clean -n -i NONE --headless -l tests/render_lifecycle.lua

# Manual integration check. Requires mmdc and a markdown Tree-sitter parser.
reproduce-mermaid-race:
	NVIM_LOG_FILE=/dev/null nvim --clean -n -i NONE --headless -l tests/reproduction/render_race.lua
