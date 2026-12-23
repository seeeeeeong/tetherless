PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

.PHONY: install uninstall check apk

install:
	install -d "$(BINDIR)"
	install -m 755 cli/tetherless "$(BINDIR)/tetherless"

uninstall:
	rm -f "$(BINDIR)/tetherless"

check:
	./gradlew check
	shellcheck cli/tetherless cli/tests/watch_test.sh packaging/homebrew/publish.sh
	cli/tests/watch_test.sh

apk:
	./gradlew :app:assembleRelease
