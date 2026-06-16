# Makefile for Garmin Connect IQ App

ifndef GARMIN_SDK_HOME
$(error GARMIN_SDK_HOME is not set. Please set it to your Connect IQ SDK path)
endif

# Variables
MONKEYC = "$(GARMIN_SDK_HOME)/bin/monkeyc"
MONKEYDO = "$(GARMIN_SDK_HOME)/bin/monkeydo"
SIMULATOR = "$(GARMIN_SDK_HOME)/bin/connectiq"
DEVICE = fenix7s
OUTPUT = OverPourApp.prg
DEVELOPER_KEY ?= developer_key
JUNGLE_FILE = monkey.jungle

.PHONY: all
all: build

.PHONY: build
build:
	@echo "Building app for $(DEVICE)..."
	$(MONKEYC) -d $(DEVICE) -f $(JUNGLE_FILE) -o $(OUTPUT) -y $(DEVELOPER_KEY)
	@echo "Build complete: $(OUTPUT)"

.PHONY: release
release:
	@echo "Building app RELEASE for $(DEVICE)..."
	$(MONKEYC) -d $(DEVICE) -f $(JUNGLE_FILE) -o $(OUTPUT) -y $(DEVELOPER_KEY) -r
	@echo "Release build complete: $(OUTPUT)"

.PHONY: simulator
simulator:
	@echo "Starting Connect IQ simulator..."
	$(SIMULATOR) &
	@echo "Simulator started. Use 'make run' to load your app."

.PHONY: run
run: build
	@echo "Loading app in simulator for $(DEVICE)..."
	$(MONKEYDO) $(OUTPUT) $(DEVICE)

.PHONY: clean
clean:
	@echo "Cleaning build artifacts..."
	rm -f $(OUTPUT)
	rm -f *.prg.debug.xml
	@echo "Clean complete"

.PHONY: help
help:
	@echo "Garmin Connect IQ App - Makefile targets:"
	@echo "  make build     - Compile the application"
	@echo "  make simulator - Start the Connect IQ simulator"
	@echo "  make run       - Build and load in simulator"
	@echo "  make release   - Build release version"
	@echo "  make clean     - Remove build artifacts"
	@echo "  make help      - Show this help message"
	@echo ""
	@echo "Required environment variable:"
	@echo "  GARMIN_SDK_HOME - Path to Connect IQ SDK"
	@echo ""
	@echo "Current settings:"
	@echo "  GARMIN_SDK_HOME = $(GARMIN_SDK_HOME)"
	@echo "  Device = $(DEVICE)"
	@echo "  Output = $(OUTPUT)"
