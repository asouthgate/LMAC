.PHONY: build worker-sources cli bench bench-inputs test serve clean

WASM_NIGHTLY ?= nightly-2025-11-15
BENCH_INPUT_ARCHIVES := $(wildcard example/public/geodata/*_2000.*.gz)

build:
	wasm-pack build --target web --out-dir pkg/single --out-name lmac-single
	RUSTFLAGS="-C target-feature=+atomics,+bulk-memory -C link-arg=--shared-memory -C link-arg=--import-memory -C link-arg=--max-memory=2147483648 -C link-arg=--export=__wasm_init_tls -C link-arg=--export=__tls_size -C link-arg=--export=__tls_align -C link-arg=--export=__tls_base" \
		rustup run $(WASM_NIGHTLY) wasm-pack build --target web --out-dir pkg/threaded --out-name lmac-threaded -- --features wasm-threads -Z build-std=panic_abort,std
	@set -e; for variant in single threaded; do \
		for suffix in .js _bg.wasm .d.ts _bg.wasm.d.ts; do \
			cp "pkg/$$variant/lmac-$$variant$$suffix" lib/; \
		done; \
		bindings="lib/lmac-$$variant.js"; \
		grep -q 'export function get_memory' "$$bindings" || cat lib/patch.js >> "$$bindings"; \
	done
	@set -e; for suffix in .js _bg.wasm .d.ts _bg.wasm.d.ts; do \
		cp "lib/lmac-threaded$$suffix" "lib/lmac$$suffix"; \
	done

worker-sources: build
	npm ci --prefix lib
	node lib/bundle-workers.mjs

cli:
	cargo build --release --features bin --bins
	mkdir -p bin
	cp target/release/lmac bin/lmac

# Let make serve prepare the Chudleigh data without building the CLI
# or preparing the Brixham scenarios.
bench-inputs: $(BENCH_INPUT_ARCHIVES:.gz=)
	cargo run --release --features bin --example prepare-chudleigh

$(BENCH_INPUT_ARCHIVES:.gz=): %: %.gz
	gzip -d -k -f "$<"

bench: cli bench-inputs
	node benchmarks/scenarios/prepare.mjs

test:
	cargo test
	$(MAKE) worker-sources
	node tests/resistance_worker.mjs
	npm ci --prefix example
	npm run build --prefix example

serve: worker-sources bench-inputs
	cd example && npm install && npm run dev

clean:
	rm -rf pkg lib/lmac.js lib/lmac_bg.wasm lib/lmac.d.ts lib/lmac_bg.wasm.d.ts lib/lmac-worker-sources.js
	rm -f bin/lmac
	rm -f lib/lmac-single.js lib/lmac-single_bg.wasm lib/lmac-single.d.ts lib/lmac-single_bg.wasm.d.ts
	rm -f lib/lmac-threaded.js lib/lmac-threaded_bg.wasm lib/lmac-threaded.d.ts lib/lmac-threaded_bg.wasm.d.ts
