PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin

DATADIR ?= $(PREFIX)/share/tetherless
MENU_APP = macos/build/Tetherless.app

.PHONY: install uninstall check apk menu

install:
	install -d "$(BINDIR)" "$(DATADIR)"
	install -m 755 cli/tetherless "$(BINDIR)/tetherless"
	rm -rf "$(DATADIR)/Tetherless.app"
	if [ -d $(MENU_APP) ]; then cp -R $(MENU_APP) "$(DATADIR)/"; fi

uninstall:
	rm -f "$(BINDIR)/tetherless"
	rm -rf "$(DATADIR)/Tetherless.app"
	rmdir "$(DATADIR)" 2>/dev/null || true

check:
	./gradlew check
	shellcheck -x -P SCRIPTDIR cli/tetherless cli/tests/*.sh cli/tests/e2e/*.sh app/e2e/*.sh macos/package.sh packaging/homebrew/*.sh
	cli/tests/watch_test.sh
	cli/tests/doctor_test.sh
	cli/tests/auto_test.sh
	if [ "$$(uname -s)" = Darwin ]; then swift test --package-path macos; fi

menu:
	macos/package.sh

apk:
	./gradlew :app:assembleRelease
