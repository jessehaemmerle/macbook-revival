.PHONY: test test-py test-js lint shots packages iso
test: test-js test-py lint
test-js:
	node --test components/revival-shell/tests/
test-py:
	cd components/revival-files && python -m pytest -q
	cd components/revival-installer && python -m pytest -q
lint:
	shellcheck tools/*.sh components/revival-installer/revival-install components/revival-installer/lib/*.sh
shots:
	tools/shots.sh
packages:
	tools/build-packages.sh
iso:
	tools/build-iso.sh
