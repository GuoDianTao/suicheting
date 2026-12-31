.PHONY: all build test run package clean

all: build

build:
	bash scripts/build.sh app

test:
	bash scripts/build.sh test

run: build
	open ".build/随车听.app"

package: build
	ditto -c -k --norsrc --noextattr --keepParent ".build/随车听.app" ".build/suicheting-$$(uname -m).zip"

clean:
	rm -rf .build
