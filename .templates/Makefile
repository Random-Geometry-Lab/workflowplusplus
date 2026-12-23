
host = $(shell hostname)
remote ?= megltower
roptions = -urv --timeout=10 --exclude-from=.config/.ignore

# Check whether we need tbb.
OS := $(shell uname)
tbb =
etc =

# Suppress make "helpful" messages.
MAKEFLAGS += --no-print-directory

ifeq ($(OS),Linux)
	tbb = -ltbb
else ifeq ($(OS),Darwin)
	etc = (e.g. macOS)
endif

.ONESHELL:

.PHONY: clean build

push:
	@. ./.config/.$(remote); \
	rsync $(roptions) ./ $$REMOTEUSER@$$REMOTELOCATION:$$REMOTEROOT/$(EXPERIMENT)

pull:
	@. ./.config/.$(remote); \
	rsync $(roptions) $$REMOTEUSER@$$REMOTELOCATION:$$REMOTEROOT/$(EXPERIMENT)/output/tape/ ./output/tape/; \
	rsync $(roptions) $$REMOTEUSER@$$REMOTELOCATION:$$REMOTEROOT/$(EXPERIMENT)/jobs.done.txt ./jobs.done.txt

reset: clean
	@$(RM) jobs.running.txt
	@$(RM) -rf output/tape/*
	@$(RM) jobs.done.txt

clean:
	@$(RM) simulation *.o

build: clean
	@$(CXX) simulation.cpp `pkg-config --libs --cflags ATEAMS++` $(tbb) -o simulation

test:
	@printf "cleaning and building on %s %s..." "$(OS)" "$(etc)"
	@make build
	@printf "\\rcleaning and building on %s %s... done. testing simulation...\\n\\n" "$(OS)" "$(etc)"
	@./simulation 4 4 2 TEST
	@printf "\\n\\n... done.\\n"


simulate: reset build
	@./simulation.manager.sh
