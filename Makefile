OUT_DIR := out/kx

.PHONY: all install clean

all: install

install:
	mkdir -p $(OUT_DIR)
	cp -r csv $(OUT_DIR)/

clean:
	rm -rf out
