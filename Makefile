SRC = src
OUT = public
CSS = style.css
TPL = template.html


MD := $(shell find $(SRC) -name '*.md')
HTML := $(MD:$(SRC)/%.md=$(OUT)/%.html)
CSS_VERSION := $(shell cksum < $(CSS) | cut -d ' ' -f 1)


all: $(HTML) assets


$(OUT)/%.html: $(SRC)/%.md $(TPL) $(CSS) Makefile
	@mkdir -p $(dir $@)
	pandoc $< \
	--template=$(TPL) \
	--css="/style.css?v=$(CSS_VERSION)" \
	--standalone \
	-o $@


assets:
	@mkdir -p $(OUT)/fonts
	cp $(CSS) $(OUT)/style.css
	cp fonts/* $(OUT)/fonts/


clean:
	rm -rf $(OUT)

re: clean all
