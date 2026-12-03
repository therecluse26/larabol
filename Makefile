# Larabol build file.
#
# COBOL is a compiled language, so Larabol has a build step. Run `make`
# after you add or change a program. The result is one executable:
# ./artisan. It holds the framework and your application.
#
# Requires GnuCOBOL 3.2 or later (the `cobc` compiler).

COBC      ?= cobc
# -Wno-others: cobc 3.2 says "suspicious reference-modification:
# always using max. length" for X(pos:len) on a PIC X ANY LENGTH
# item. It is a false alarm: the move uses len at run time.
COBFLAGS  ?= -free -O -debug -Wno-unfinished -Wno-pending -Wno-others
INCLUDES  := -I framework/copybooks -I database/schema
BUILD     := build

FRAMEWORK_SRC := $(shell find framework/src -name '*.cbl' | sort)
APP_SRC       := $(shell find app bootstrap config routes database tests -name '*.cbl' 2>/dev/null | sort)
SOURCES       := $(FRAMEWORK_SRC) $(APP_SRC)
OBJECTS       := $(patsubst %.cbl,$(BUILD)/%.o,$(SOURCES))
COPYBOOKS     := $(shell find framework/copybooks database/schema -name '*.cpy' 2>/dev/null)

.PHONY: all serve test clean fresh

all: artisan

artisan: artisan.cbl $(OBJECTS)
	@echo "  LINK    artisan"
	@$(COBC) -x $(COBFLAGS) $(INCLUDES) -o $@ artisan.cbl $(OBJECTS)

# cobc limits a source base name to 31 characters. Migration names
# such as 2026_12_03_000000_create_entries_table are longer, so they
# compile through a short symlink in build/short.
$(BUILD)/%.o: %.cbl $(COPYBOOKS)
	@mkdir -p $(dir $@)
	@echo "  COBC    $<"
	@src='$<'; base=$$(basename "$$src" .cbl); \
	if [ $${#base} -gt 31 ]; then \
	    mkdir -p $(BUILD)/short; \
	    short="$(BUILD)/short/m$$(printf '%s' "$$src" | cksum | cut -d' ' -f1).cbl"; \
	    ln -sf "$$PWD/$$src" "$$short"; \
	    src="$$short"; \
	fi; \
	$(COBC) -c $(COBFLAGS) $(INCLUDES) -o $@ "$$src"

serve: artisan
	./artisan serve

test: artisan
	./artisan test

fresh: artisan
	./artisan migrate:fresh --seed

clean:
	rm -rf $(BUILD) artisan
