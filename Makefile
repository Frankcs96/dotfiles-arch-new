.DEFAULT_GOAL := help
.PHONY: help install diff backup uninstall packages optional theme doctor reload

help:
	@echo 'make packages | optional | diff | install | backup | uninstall | doctor'
	@echo 'make theme | theme-APP | reload     (install and diff accept ONLY=hypr)'

install diff backup uninstall doctor:
	@./install.sh $@ $(if $(ONLY),--only "$(ONLY)")

packages:
	@./scripts/packages.sh

optional:
	@./scripts/packages.sh optional

theme:
	@bash config/theme/apply.sh

theme-%:
	@bash config/theme/apply.sh "$*"

reload:
	@hyprctl reload
	@qs kill
	@qs -d
