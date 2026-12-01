run:
	odin run src

build:
	odin build src -out:bin/adugo.bin

wasm:
	odin build src -out:web/adugo.wasm -target=js_wasm32

serve:
	python3 -m http.server 6969
