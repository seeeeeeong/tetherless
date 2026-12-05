PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

.PHONY: install uninstall check apk

install:
	install -d "$(BINDIR)"
	install -m 755 mac/tetherless "$(BINDIR)/tetherless"

uninstall:
	rm -f "$(BINDIR)/tetherless"

check:
	./gradlew check
	shellcheck mac/tetherless

apk:
	./gradlew :app:assembleRelease
