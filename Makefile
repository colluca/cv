DOC = cv

ROOT_DIR    = $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
SRC_DIR     = $(ROOT_DIR)/src
FIG_DIR     = $(ROOT_DIR)/fig
FONTS_DIR   = $(ROOT_DIR)/fonts
BUILD_DIR   = $(ROOT_DIR)/build
VENDOR_DIR  = $(ROOT_DIR)/third_party/brilliant-cv
SCRIPTS_DIR = $(ROOT_DIR)/scripts

FONT_FLAGS = --font-path $(FONTS_DIR)

GITHUB_USER = colluca
STATS_JSON  = $(SRC_DIR)/profile_en/open_source_stats.json

.PHONY: all cv html letter watch clean submodules stats

all: cv

# The template is a git submodule (a fork of brilliant-cv); make sure it's
# checked out before compiling.
submodules:
	@[ -e "$(VENDOR_DIR)/src/lib.typ" ] || git submodule update --init "$(VENDOR_DIR)"

# Convenience alias to (re)generate the open-source contribution stats
# without building the whole CV. $(STATS_JSON) is committed, so builds never
# regenerate it: to refresh it, delete it, run `make stats` and commit the
# result. Regenerating hits the GitHub API in full-history mode, which is
# slow and needs GITHUB_TOKEN set.
stats: $(STATS_JSON)

# Python dependencies are declared in pyproject.toml and pinned in uv.lock;
# `uv run` syncs the project's .venv before running the script.
$(STATS_JSON):
	uv run --project $(ROOT_DIR) $(SCRIPTS_DIR)/github_contributions.py all $(GITHUB_USER) --merged-only --json $@

cv: submodules $(STATS_JSON) | $(BUILD_DIR)
	typst compile $(FONT_FLAGS) $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR)

# Semantic HTML version of the CV (Typst's experimental HTML export, see
# src/html.typ). Images are referenced, not embedded: the --input makes them
# resolve to ../fig/ from build/cv.html. A website embedding the CV passes
# its own cv-asset-base and serves fig/ there.
html: submodules $(STATS_JSON) | $(BUILD_DIR)
	typst compile --features html --format html $(FONT_FLAGS) $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).html --root $(ROOT_DIR) --input cv-asset-base=../

letter: submodules | $(BUILD_DIR)
	typst compile $(FONT_FLAGS) $(SRC_DIR)/letter.typ $(BUILD_DIR)/letter.pdf --root $(ROOT_DIR)

watch: submodules $(STATS_JSON) | $(BUILD_DIR)
	typst watch $(FONT_FLAGS) $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR) &

clean:
	rm -rf $(BUILD_DIR)

$(BUILD_DIR):
	mkdir -p $@
