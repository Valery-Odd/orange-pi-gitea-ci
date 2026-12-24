CC ?= cc
CFLAGS ?= -Os -Wall -Wextra -Werror -pedantic
.PHONY: all test package clean
all: build/pi-health
build/pi-health: src/pi-health.c
	mkdir -p build
	$(CC) $(CFLAGS) -static -s $< -o $@
test: all
	sh tests/smoke.sh ./build/pi-health
package: test
	mkdir -p dist
	cp build/pi-health dist/pi-health-linux-$$(uname -m)
	cd dist && sha256sum pi-health-linux-$$(uname -m) > SHA256SUMS
clean:
	rm -rf build dist
