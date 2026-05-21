.DEFAULT_GOAL := setup

.PHONY: setup clean

# Native Windows (cmd/PowerShell make): use PowerShell setup.
ifeq ($(OS),Windows_NT)
SETUP := powershell -NoProfile -ExecutionPolicy Bypass -File scripts/setup.ps1
else
SETUP := bash scripts/setup.sh
endif

setup:
	$(SETUP)

clean:
ifeq ($(OS),Windows_NT)
	powershell -NoProfile -ExecutionPolicy Bypass -File scripts/setup.ps1 -Clean
else
	bash scripts/setup.sh --clean
endif
