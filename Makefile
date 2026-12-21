.DEFAULT_GOAL := help
.PHONY: help install diff uninstall packages optional theme reload

help:
	@echo 'make packages | optional | diff | install | uninstall'
	@echo 'make theme | reload'

install diff uninstall:
ifdef ONLY
	$(error Selective installation was removed. Omit ONLY to apply to all links)
endif
	@./install.sh $@

packages:
	@./scripts/packages.sh

optional:
	@./scripts/packages.sh optional

theme:
	@bash config/theme/apply.sh

reload:
	@hyprctl reload
	@qs kill
	@qs -d
