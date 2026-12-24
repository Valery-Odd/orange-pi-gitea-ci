CC ?= cc
CFLAGS ?= -Os -Wall -Wextra -Werror -pedantic
.PHONY: all test package clean
all: build/sum
build/sum: src/sum.c
	mkdir -p build
	$(CC) $(CFLAGS) -static -s $< -o $@
test: all
	sh tests/smoke.sh ./build/sum
package: test
	mkdir -p dist
	cp build/sum dist/sum-linux-$$(uname -m)
	cd dist && sha256sum sum-linux-$$(uname -m) > SHA256SUMS
clean:
	rm -rf build dist
