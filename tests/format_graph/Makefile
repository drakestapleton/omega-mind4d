# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
# Compile and test the consumer against the repository's shipped ingestion code.
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.DELETE_ON_ERROR:
.NOTPARALLEL:
ROOT := $(abspath ../..)
OUT ?= $(ROOT)/build/format_graph
D := $(abspath $(OUT))
OMC ?= $(HOME)/omega-mv/seed/out/omc
MACOMC ?= $(HOME)/.local/bin/omc
INSPECTOR ?= $(HOME)/.local/bin/omega-inspector
EV ?= $(ROOT)/../omega-evidentia
KERNEL ?= $(HOME)/.local/bin/evidentia_kernel_v2
STORE ?= $(HOME)/.local/bin/evidentia_store
ZINGA ?= $(HOME)/workspace/bazinga/bin/zinga
LEAN ?= $(HOME)/.elan/toolchains/leanprover--lean4---v4.36.0/bin/lean
TRUST := c7f05ff0c083b0c39d5e9e2927aa8be1e92f6530106baff4ae1695a5aacfc079
T := timeout -k 5 60
B := $(D)/format_graph
LIB := $(ROOT)/om/ingest_repos.om
UNIT := $(ROOT)/om/format_graph.om
.PHONY: all build macos test proof verify

all: build
$(D):
	mkdir -p -m 700 "$@"

$(B).om: $(LIB) $(UNIT) Makefile | $(D)
	{ printf 'om2\n'; grep -hE '^(global|text|const) ' "$(LIB)" "$(UNIT)"; \
	  sed '/^fn main to int/,$$d' "$(LIB)" | grep -vE '^(global|text|const|om2)'; \
	  grep -vE '^(global|text|const) ' "$(UNIT)"; } > "$@"

build: $(B).om
	$(T) "$(INSPECTOR)" scan --strict --json "$(UNIT)"
	$(T) "$(INSPECTOR)" scan --strict --json "$(B).om"
	$(T) "$(OMC)" < "$(B).om" > "$(B).new"
	chmod 755 "$(B).new"
	mv "$(B).new" "$(B)"
	sha256sum "$(OMC)" "$(B).om" "$(B)"

macos: $(B).om
	{ printf 'target a64macos\n'; cat "$(B).om"; } | "$(MACOMC)" > "$(B).mac"
	chmod 755 "$(B).mac"
	codesign -s - -f "$(B).mac"
	shasum -a 256 "$(MACOMC)" "$(B).om" "$(B).mac"
	"$(B).mac" queue audit.tsv < sample.tsv | cmp - expected.tsv
	rc=0; "$(B).mac" gate audit.tsv <sample.tsv || rc=$$?; test $$rc = 76

test: build
	$(T) "$(OMC)" < "$(LIB)" > "$(D)/check"
	cat "$(ROOT)"/om/om4d_{core,cli}.om | $(T) "$(OMC)" > "$(D)/om4d"
	{ printf 'target x86linux\n'; cat "$(B).om"; } | $(T) "$(OMC)" > "$(B).x86"
	chmod 755 "$(D)/check" "$(D)/om4d" "$(B).x86"
	d=$$(mktemp -d "$(D)/trial.XXXXXX"); \
	  for mode in nodes edges queue report; do \
	    $(T) "$(B)" $$mode audit.tsv < sample.tsv > "$$d/$$mode"; \
	    $(T) qemu-x86_64 "$(B).x86" $$mode audit.tsv < sample.tsv | cmp - "$$d/$$mode"; \
	  done; \
	  cmp expected.tsv "$$d/queue"; cat "$$d/report"; \
	  $(T) "$(D)/check" verify "$$d/nodes" "$$d/edges"; \
	  $(T) "$(D)/om4d" init "$$d/test.om4d"; $(T) "$(D)/om4d" ingest "$$d/test.om4d" "$$d/nodes" "$$d/edges"; \
	  $(T) "$(D)/om4d" verify "$$d/test.om4d"; cp "$$d/test.om4d" "$$d/initial"; \
	  $(T) "$(D)/om4d" ingest "$$d/test.om4d" "$$d/nodes" "$$d/edges"; cmp "$$d/test.om4d" "$$d/initial"; \
	  rc=0; "$(B)" gate audit.tsv <sample.tsv || rc=$$?; test $$rc = 76; \
	  rc=0; "$(B)" gate <sample.tsv || rc=$$?; test $$rc = 64; \
	  sed 's/RENAME\tQUARANTINE/SAME\tTRACK/' sample.tsv >"$$d/test"; \
	  rc=0; "$(B)" gate audit.tsv <"$$d/test" || rc=$$?; test $$rc = 78; \
	  sed 's/RENAME\tSTAGE\tOMAA02/SAME\tTRACK\t-/;s/ADDED\tTEST/SAME\tTRACK/' "$$d/test" >"$$d/clear"; \
	  "$(B)" gate audit.tsv <"$$d/clear"; \
	  sed 's/0\t74\t74\tREPLAYED/73\t-\t-\tQUARANTINE/;s/1\t1\t0\tEND/1\t1\t1\tEND/' audit.tsv >"$$d/held"; \
	  rc=0; "$(B)" gate "$$d/held" <"$$d/clear" || rc=$$?; test $$rc = 76; \
	  sed 's/74\tREPLAYED/0\tREPLAYED/' audit.tsv >"$$d/survived"; sed 's/aaaa/bbbb/' audit.tsv >"$$d/wrong_head"; \
	  sed '$$d' audit.tsv >"$$d/no_tail"; { head -n 2 audit.tsv; tail -n 2 audit.tsv; } >"$$d/dup"; \
	  sed 's/1\t1\t0\tEND/1\t2\t0\tEND/' audit.tsv >"$$d/bad_count"; \
	  for k in survived wrong_head no_tail dup bad_count; do \
	    rc=0; "$(B)" nodes "$$d/$$k" <sample.tsv >"$$d/leak" || rc=$$?; test $$rc = 65; test ! -s "$$d/leak"; \
	  done; \
	  sed '$$d' sample.tsv >"$$d/truncated"; sed 's/QUARANTINE/TRACK/' sample.tsv >"$$d/drop"; \
	  sed 's/OMAA02/OMX20/' sample.tsv >"$$d/width"; sed 's/OMAA02/OMEV02/' sample.tsv >"$$d/target"; \
	  sed '3s/aaaa/cccc/' sample.tsv >"$$d/head"; sed 's/2\t6\tend/2\t7\tend/' sample.tsv >"$$d/count"; \
	  sed 's/OMAA02/OM11MO/' sample.tsv >"$$d/palindrome"; sed 's/OMAA02/OMEV01/' sample.tsv >"$$d/old_ev"; \
	  for k in truncated drop width target head count palindrome old_ev; do \
	    rc=0; "$(B)" queue audit.tsv <"$$d/$$k" >"$$d/leak" || rc=$$?; test $$rc = 65; test ! -s "$$d/leak"; \
	  done; echo FORMAT_GRAPH_CONTROLS_PASS

# The reference transcript is checked byte for byte below.
# lean_version: 4.36.0
# sorry_count: 0
# native_decide_count: 0
# axioms: [propext, Classical.choice, Quot.sound]
# broken_model_controls: 1/1 refuted (REFUTED_AS_EXPECTED)
proof: | $(D)
	if grep -wE 'sorry|native_decide|admit' FormatGraph.lean; then exit 1; fi
	d=$$(mktemp -d "$(D)/proof.XXXXXX"); \
	  $(T) "$(STORE)" author "$(EV)/specs/native/induction.evp" "$$d/types"; \
	  $(T) "$(STORE)" author "$(EV)/specs/native/arithmetic.evp" "$$d/base" "$$d/types"; \
	  $(T) "$(STORE)" author FormatGraph.evp "$$d/graph" "$$d/base"; cmp FormatGraph.omev2 "$$d/graph"; \
	  $(T) "$(KERNEL)" --verify-v2 "$$d/graph" --no-axioms --require-root $(TRUST); \
	  $(T) "$(ZINGA)" verify-proofs "$(KERNEL)" "$$d/graph" $(TRUST); \
	  sed 's/FormatGraph.Clear 0 0 0/FormatGraph.Clear 1 0 0/' FormatGraph.evp > "$$d/bad.evp"; \
	  $(T) "$(STORE)" author "$$d/bad.evp" "$$d/bad" "$$d/base"; \
	  rc=0; $(T) "$(KERNEL)" --verify-v2 "$$d/bad" --no-axioms || rc=$$?; test $$rc = 76; \
	  $(T) "$(LEAN)" -DwarningAsError=true FormatGraph.lean > "$$d/axioms"; \
	  test "$$(grep -c axioms "$$d/axioms")" = 10; cmp axioms.txt "$$d/axioms"; \
	  sed 's/¬ gate 1 0 0/¬ gate 0 0 0/' FormatGraph.lean > "$$d/Bad.lean"; \
	  rc=0; $(T) "$(LEAN)" "$$d/Bad.lean" > "$$d/refuted" 2>&1 || rc=$$?; test $$rc = 1; \
	  grep -q 'error:' "$$d/refuted"; cat "$$d/axioms"; echo FORMAT_GRAPH_PROOF_PASS

verify: test proof
	@echo FORMAT_GRAPH_PASS
