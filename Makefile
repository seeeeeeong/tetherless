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
	shellcheck -x -P SCRIPTDIR cli/tetherless cli/tests/*.sh packaging/homebrew/publish.sh
	cli/tests/watch_test.sh
	cli/tests/doctor_test.sh
	cli/tests/auto_test.sh

apk:
	./gradlew :app:assembleRelease
