
SHELL := /bin/bash
.SHELLFLAGS := -o pipefail -c

.PHONY: all configure build test clean rebuild run release debug sanitize \
        diagnostics symbols info help

# ==========================================
# Configuration
# ==========================================

BUILD_DIR := build
LOG_DIR := $(BUILD_DIR)/logs

BUILD_TYPE ?= Debug
JOBS ?= $(shell nproc)

LIBRARY := $(BUILD_DIR)/lib/libdynC.so
TEST_APP := $(BUILD_DIR)/bin/dynC_example

LOG_FILE := $(LOG_DIR)/dynC-debug.log

# ==========================================
# Logging infrastructure
# ==========================================

$(LOG_DIR):
	@mkdir -p $(LOG_DIR)

# Log header
define LOG_HEADER
	@printf '\n========================================\n'
	@printf ' dynC BUILD SYSTEM\n'
	@printf '========================================\n'
	@printf ' Date: %s\n' "$$(date)"
	@printf ' Build type: %s\n' "$(BUILD_TYPE)"
	@printf ' Compiler: %s\n' "$$(cc --version | head -n 1)"
	@printf ' CMake: %s\n' "$$(cmake --version | head -n 1)"
	@printf ' Jobs: %s\n' "$(JOBS)"
	@printf '========================================\n\n'
endef

# Execute command, display output and save it to log.
# Preserve the original command's exit status.
define LOG_RUN
	@set -o pipefail; \
	{ $(1); } 2>&1 | tee -a "$(LOG_FILE)"; \
	status=$${PIPESTATUS[0]}; \
	if [ $$status -ne 0 ]; then \
		printf '\n[ERROR] Command failed with exit code %s\n' "$$status" | tee -a "$(LOG_FILE)"; \
		exit $$status; \
	else \
		printf '\n[SUCCESS] Command completed\n' | tee -a "$(LOG_FILE)"; \
	fi
endef

# ==========================================
# Exported function logging
# ==========================================

define LOG_EXPORTED_FUNCTIONS
	@echo "[SYMBOLS] Extracting exported functions..."
	$(call LOG_RUN,echo '========== EXPORTED FUNCTIONS ==========')
	$(call LOG_RUN,nm -D --defined-only $(LIBRARY) | awk '$$2 ~ /^[TWI]$$/ { print }')
endef

# ==========================================
# Default target
# ==========================================

all: build

# ==========================================
# Configure CMake
# ==========================================

configure: $(LOG_DIR)
	@echo "[CONFIGURE] Configuring dynC..."
	$(call LOG_RUN,cmake -S . -B $(BUILD_DIR) -DCMAKE_BUILD_TYPE=$(BUILD_TYPE))

# ==========================================
# Build shared library
# ==========================================

build: configure
	@echo "[BUILD] Building dynC shared library..."
	$(call LOG_RUN,cmake --build $(BUILD_DIR) --target dynC -j$(JOBS))
	$(LOG_EXPORTED_FUNCTIONS)

# ==========================================
# Build test application
# ==========================================

test: build
	@echo "[TEST] Building dynC example..."
	$(call LOG_RUN,cmake --build $(BUILD_DIR) --target dynC_example -j$(JOBS))

# ==========================================
# Run test application
# ==========================================

run: test
	@printf '\n--------------------------------\n'
	@printf 'Running dynC_example...\n'
	@printf '%s\n\n' '--------------------------------'
	$(call LOG_RUN,LD_LIBRARY_PATH=$(BUILD_DIR)/lib ./$(TEST_APP))

# ==========================================
# Clean
# ==========================================

clean:
	@echo "[CLEAN] Removing build directory..."
	rm -rf $(BUILD_DIR)
	@echo "[SUCCESS] Build directory cleaned."

# ==========================================
# Rebuild
# ==========================================

rebuild: clean build

# ==========================================
# Release build
# ==========================================

release:
	$(MAKE) build BUILD_TYPE=Release

# ==========================================
# Debug build
# ==========================================

debug:
	$(MAKE) build BUILD_TYPE=Debug

# ==========================================
# Sanitizer build
# ==========================================

sanitize: $(LOG_DIR)
	@echo "[SANITIZE] Configuring sanitizers..."
	$(call LOG_RUN,cmake -S . -B $(BUILD_DIR) -DCMAKE_BUILD_TYPE=Debug -DENABLE_SANITIZERS=ON)
	@echo "[SANITIZE] Building library..."
	$(call LOG_RUN,cmake --build $(BUILD_DIR) --target dynC -j$(JOBS))
	$(LOG_EXPORTED_FUNCTIONS)

# ==========================================
# Exported symbols
# ==========================================

symbols: build
	@echo "[SYMBOLS] Exported library symbols:"
	$(call LOG_RUN,nm -D --defined-only $(LIBRARY))

# ==========================================
# System and build diagnostics
# ==========================================

diagnostics: build
	@echo "[DIAGNOSTICS] Collecting build information..."

	$(call LOG_RUN,echo '========== BUILD DIAGNOSTICS ==========')
	$(call LOG_RUN,date)

	$(call LOG_RUN,echo '========== COMPILER ==========')
	$(call LOG_RUN,cc --version)

	$(call LOG_RUN,echo '========== CMAKE ==========')
	$(call LOG_RUN,cmake --version)

	$(call LOG_RUN,echo '========== LIBRARY ==========')
	$(call LOG_RUN,file $(LIBRARY))
	$(call LOG_RUN,ldd $(LIBRARY))

	$(call LOG_RUN,echo '========== EXPORTED SYMBOLS ==========')
	$(call LOG_RUN,nm -D --defined-only $(LIBRARY))

	$(call LOG_RUN,echo '========== BUILD FILES ==========')
	$(call LOG_RUN,find $(BUILD_DIR) -maxdepth 3 -type f)

# ==========================================
# Build information
# ==========================================

info:
	@echo ""
	@echo "Project:         dynC"
	@echo "Build directory: $(BUILD_DIR)"
	@echo "Log file:        $(LOG_FILE)"
	@echo "Build type:      $(BUILD_TYPE)"
	@echo "Parallel jobs:   $(JOBS)"
	@echo "Compiler:        $$(cc --version | head -n 1)"
	@echo ""

# ==========================================
# Help
# ==========================================

help:
	@echo ""
	@echo "dynC BUILD SYSTEM"
	@echo "----------------------------------------"
	@echo " make              Build shared library"
	@echo " make build        Build shared library"
	@echo " make test         Build test application"
	@echo " make run          Build and run example"
	@echo " make configure    Configure CMake"
	@echo " make clean        Remove build directory"
	@echo " make rebuild      Clean and rebuild"
	@echo " make debug        Debug build"
	@echo " make release      Release build"
	@echo " make sanitize     Build with sanitizers"
	@echo " make symbols      List exported symbols"
	@echo " make diagnostics  Collect build diagnostics"
	@echo " make info         Show build configuration"
	@echo " make help         Show this help"
	@echo "----------------------------------------"
	@echo ""
	@echo "Logs: $(LOG_FILE)"
