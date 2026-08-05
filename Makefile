DOC = cv

ROOT_DIR    = $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
SRC_DIR     = $(ROOT_DIR)/src
FIG_DIR     = $(ROOT_DIR)/fig
FONTS_DIR   = $(ROOT_DIR)/fonts
BUILD_DIR   = $(ROOT_DIR)/build
VENDOR_DIR  = $(ROOT_DIR)/third_party/brilliant-cv

FONT_FLAGS = --font-path $(FONTS_DIR)

.PHONY: all cv letter watch clean submodules

all: cv

# The template is a git submodule (a fork of brilliant-cv); make sure it's
# checked out before compiling.
submodules:
	@[ -e "$(VENDOR_DIR)/src/lib.typ" ] || git submodule update --init "$(VENDOR_DIR)"

cv: submodules | $(BUILD_DIR)
	typst compile $(FONT_FLAGS) $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR)

letter: submodules | $(BUILD_DIR)
	typst compile $(FONT_FLAGS) $(SRC_DIR)/letter.typ $(BUILD_DIR)/letter.pdf --root $(ROOT_DIR)

watch: submodules | $(BUILD_DIR)
	typst watch $(FONT_FLAGS) $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR) &

clean:
	rm -rf $(BUILD_DIR)

$(BUILD_DIR):
	mkdir -p $@
