# Regenerate manufacturing outputs for the NanoCluster quad USB-UART board.
#
#   make            checks (ERC/DRC) then every output
#   make gerbers    Gerbers + drill files + gerbers.zip
#   make jlcpcb     JLCPCB BOM + placement (CPL) files from bom/lcsc.csv
#   make bom        KiCad CSV BOM (bom/lcsc.csv is maintained by hand)
#   make ibom       interactive HTML BOM
#   make step       board STEP
#   make check      ERC and DRC (fails on errors; warnings are listed in the reports)
#   make clean      remove generated files

NAME    := nano-cluster-usb-serial
SCH     := $(NAME).kicad_sch
PCB     := $(NAME).kicad_pcb

KICAD_APP    ?= /Applications/KiCad/KiCad.app
KICAD_CLI    ?= $(KICAD_APP)/Contents/MacOS/kicad-cli
KICAD_PYTHON ?= $(KICAD_APP)/Contents/Frameworks/Python.framework/Versions/Current/bin/python3
IBOM         ?= $(HOME)/Documents/KiCad/9.0/3rdparty/plugins/org_openscopeproject_InteractiveHtmlBom/generate_interactive_bom.py

GERBER_LAYERS := F_Cu In1_Cu In2_Cu B_Cu F_Mask B_Mask F_Paste B_Paste F_Silkscreen B_Silkscreen Edge_Cuts
GERBERS := $(GERBER_LAYERS:%=$(NAME)-%.gbr)
DRILLS  := $(NAME)-PTH.drl $(NAME)-NPTH.drl
JLCPCB  := jlcpcb/$(NAME)-bom.csv jlcpcb/$(NAME)-cpl.csv
empty :=
space := $(empty) $(empty)
comma := ,

.PHONY: all check erc drc gerbers jlcpcb bom ibom step clean
.DELETE_ON_ERROR:

all: check gerbers jlcpcb bom ibom step

check: erc drc

# Full reports (warnings included) are written first; the second pass only
# fails the build on errors, so cosmetic warnings don't block it.
erc:
	$(KICAD_CLI) sch erc -o $(NAME)-erc.rpt $(SCH)
	$(KICAD_CLI) sch erc --severity-error --exit-code-violations -o /dev/null $(SCH)

drc:
	$(KICAD_CLI) pcb drc --schematic-parity -o $(NAME)-drc.rpt $(PCB)
	$(KICAD_CLI) pcb drc --schematic-parity --severity-error --exit-code-violations -o /dev/null $(PCB)

# ---------------------------------------------------------------- Gerbers
# Layers are listed explicitly (rather than --board-plot-params) so the zip
# always has the full set, whatever the board's saved plot settings are.
gerbers: gerbers.zip

gerbers.zip: $(PCB)
	$(KICAD_CLI) pcb export gerbers --layers $(subst _,.,$(subst $(space),$(comma),$(GERBER_LAYERS))) \
		--subtract-soldermask --no-protel-ext -o ./ $(PCB)
	$(KICAD_CLI) pcb export drill --format excellon --excellon-units mm --excellon-separate-th -o ./ $(PCB)
	rm -f $@
	zip -q $@ $(GERBERS) $(DRILLS)
	@echo "wrote $@ ($(words $(GERBERS)) layers + $(words $(DRILLS)) drill files)"

# ---------------------------------------------------------------- JLCPCB
jlcpcb: $(JLCPCB)

# one recipe writes both files (no grouped targets in macOS's make 3.81)
jlcpcb/$(NAME)-bom.csv: jlcpcb/$(NAME)-cpl.csv

jlcpcb/$(NAME)-cpl.csv: $(PCB) bom/lcsc.csv scripts/jlcpcb.py
	@mkdir -p jlcpcb
	$(KICAD_CLI) pcb export pos --side both --format csv --units mm -o jlcpcb/.pos.csv $(PCB)
	$(KICAD_PYTHON) scripts/jlcpcb.py jlcpcb/.pos.csv bom/lcsc.csv jlcpcb/$(NAME)-cpl.csv jlcpcb/$(NAME)-bom.csv
	rm -f jlcpcb/.pos.csv

# ---------------------------------------------------------------- BOMs
bom: $(NAME).csv

$(NAME).csv: $(SCH)
	$(KICAD_CLI) sch export bom --fields 'Reference,$${QUANTITY},Value,Footprint' \
		--labels 'Reference,Qty,Value,Footprint' --group-by 'Value,Footprint' \
		--sort-field Reference --ref-range-delimiter '' --exclude-dnp -o $@ $(SCH)

ibom: bom/ibom.html

bom/ibom.html: $(PCB)
	INTERACTIVE_HTML_BOM_NO_DISPLAY=1 $(KICAD_PYTHON) $(IBOM) --no-browser --dest-dir bom \
		--name-format ibom --highlight-pin1 none --checkboxes 'Sourced,Placed' \
		--bom-view left-right --layer-view FB --show-fields 'Value,Footprint' $(PCB)

# ---------------------------------------------------------------- 3D
step: $(NAME).step

$(NAME).step: $(PCB)
	$(KICAD_CLI) pcb export step --force --subst-models -o $@ $(PCB)

# ---------------------------------------------------------------- clean
clean:
	rm -f $(GERBERS) $(DRILLS) $(NAME)-job.gbrjob gerbers.zip $(JLCPCB) $(NAME).csv \
		bom/ibom.html $(NAME).step $(NAME)-erc.rpt $(NAME)-drc.rpt
