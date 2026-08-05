DOC = cv

ROOT_DIR  = $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
SRC_DIR   = $(ROOT_DIR)/src
FIG_DIR   = $(ROOT_DIR)/fig
BUILD_DIR = $(ROOT_DIR)/build

.PHONY: all cv letter watch clean

all: cv

cv: | $(BUILD_DIR)
	typst compile $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR)

letter: | $(BUILD_DIR)
	typst compile $(SRC_DIR)/letter.typ $(BUILD_DIR)/letter.pdf --root $(ROOT_DIR)

watch: | $(BUILD_DIR)
	typst watch $(SRC_DIR)/main.typ $(BUILD_DIR)/$(DOC).pdf --root $(ROOT_DIR) &

clean:
	rm -rf $(BUILD_DIR)

$(BUILD_DIR):
	mkdir -p $@
