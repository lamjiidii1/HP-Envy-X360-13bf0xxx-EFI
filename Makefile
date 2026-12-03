PYTHON ?= python3
IDENTITY ?= private/identity.plist
VERIFY_FLAGS ?=

.PHONY: all build verify variants inventory clean help

help:
	@echo "make build     - build the default EFI (adlp-port + IntelHybridCores + airportitlwm-tahoe) into build/EFI"
	@echo "make verify    - run structural checks on build/EFI"
	@echo "make variants  - build the default, fallback, Sequoia, itlwm, control and debug EFIs"
	@echo "make inventory - regenerate audit/payloads.tsv"
	@echo "make clean     - remove build/"

all: build verify

build:
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --force
	$(PYTHON) scripts/verify_efi.py $(VERIFY_FLAGS) build/EFI

verify:
	@test -d build/EFI || { echo "build/EFI not found: run 'make build' first" >&2; exit 1; }
	$(PYTHON) scripts/verify_efi.py $(VERIFY_FLAGS) build/EFI

variants:
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --out build/EFI --force
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --gpu wex080-adlp --no-ihc --out build/EFI-safe --force
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --gpu hp-adlp-edp --wifi airportitlwm-sequoia --out build/EFI-sequoia --force
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --wifi itlwm --out build/EFI-itlwm --force
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --gpu wex070 --out build/EFI-wex070 --force
	$(PYTHON) scripts/build_efi.py --identity $(IDENTITY) --debug --out build/EFI-debug --force
	@for dir in build/EFI build/EFI-safe build/EFI-sequoia build/EFI-itlwm build/EFI-wex070 build/EFI-debug; do \
		$(PYTHON) scripts/verify_efi.py $(VERIFY_FLAGS) $$dir || exit 1; \
	done

inventory:
	$(PYTHON) scripts/payload_inventory.py > audit/payloads.tsv

clean:
	rm -rf build
