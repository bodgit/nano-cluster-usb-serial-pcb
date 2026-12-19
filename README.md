# NanoCluster quad USB-UART

A small add-on board for the [Sipeed NanoCluster](https://wiki.sipeed.com/nanocluster) that brings the serial consoles of four module slots out over a single USB-C connection, using an FTDI FT4232H.

| Front | Back |
|:---:|:---:|
| ![Front of the PCB](front.png) | ![Back of the PCB](back.png) |

**[Interactive BOM](https://bodgit.github.io/nano-cluster-usb-serial-pcb/)**: component placement and the BOM, rebuilt on every push to `main`.

## Overview

- **FT4232HL** quad USB-UART bridge connected to the consoles of **slots 3, 5, 6 and 7**.
- **USB-C** device port (USB 2.0 Full/High Speed only), with 5.1 kΩ CC pull-downs and USBLC6-2SC6 ESD protection. The receptacle is raised 1.0 mm (LCKELEC LCK-TCF806-DG10YL-G1) and uses the same land pattern as the GCT USB4105.
- **Bus-powered.** VBUS goes through a ferrite bead to an AP2112K-3.3 regulator. The intended setup is a short cable to the NanoCluster's top USB-A host port (slot 1), but any USB host works.
- **No configuration EEPROM.** The FT4232H enumerates with its defaults: VID `0403`, PID `6011`, no serial number, and all four channels as UARTs. Linux and macOS drivers bind to it automatically.
- **1 kΩ series resistors** on every TX/RX line. They limit back-powering of unpowered modules, and of the FT4232H when slot 1 is off.
- **LEDs.** There is a power LED, plus TX (red) and RX (yellow-green) activity LEDs for each channel, driven through a 74HC595 from the FT4232H's EEPROM interface. `~PWREN` turns the activity LEDs off while the bridge is suspended.
- **Board.** 56 × 26 mm, 4 layers, 1.6 mm thick.
- **Connector.** A Samtec SMH-116-02-G-S 1×16 right-angle socket on the underside plugs onto the NanoCluster's UART header (U9910).

## Pinout

TX and RX are named from the module's side, so a module's TX goes to the FT4232H's RXD and vice versa.

| J2 pin | Signal | FT4232H port |
|:---:|---|:---:|
| 1–4 | not connected | |
| 5 | Slot 3 TX | A |
| 6 | Slot 3 RX | A |
| 7–8 | not connected | |
| 9 | GND | |
| 10 | Slot 5 TX | B |
| 11 | Slot 5 RX | B |
| 12 | Slot 6 TX | C |
| 13 | Slot 6 RX | C |
| 14 | Slot 7 TX | D |
| 15 | Slot 7 RX | D |
| 16 | GND | |

The UART levels are 3.3 V. Check pin 1 orientation against the baseboard before fitting.

## Using it

The four channels show up in order A–D:

| Slot | Port | macOS | Linux |
|:---:|:---:|---|---|
| 3 | A | `/dev/cu.usbserial-…0` | `/dev/ttyUSB0` |
| 5 | B | `/dev/cu.usbserial-…1` | `/dev/ttyUSB1` |
| 6 | C | `/dev/cu.usbserial-…2` | `/dev/ttyUSB2` |
| 7 | D | `/dev/cu.usbserial-…3` | `/dev/ttyUSB3` |

On Linux the `ttyUSB` numbers depend on what else is plugged in. `/dev/serial/by-path/` gives stable names.

Module consoles usually run at 115200 baud, 8N1:

```sh
screen /dev/cu.usbserial-XXXX0 115200
```

## Building the outputs

All manufacturing outputs come from the Makefile. It needs KiCad 9, plus the [InteractiveHtmlBom](https://github.com/openscopeproject/InteractiveHtmlBom) plugin for `make ibom`.

| Command | Output |
|---|---|
| `make` | checks, then everything below |
| `make check` | ERC and DRC. Fails on errors; warnings go to the `*-erc.rpt` and `*-drc.rpt` reports. |
| `make gerbers` | Gerbers, drill files and `gerbers.zip` |
| `make jlcpcb` | JLCPCB BOM and placement (CPL) files in `jlcpcb/`, built from `bom/lcsc.csv` |
| `make bom` | KiCad CSV BOM |
| `make ibom` | interactive HTML BOM at `bom/ibom.html` |
| `make step` | board STEP model |
| `make clean` | removes the generated files |

Pull requests run `make check` and build the Gerbers, JLCPCB files and interactive BOM in CI. The outputs are attached to the workflow run.

The paths to KiCad and the plugin default to the macOS install locations. Override them if yours differ:

```sh
make KICAD_CLI=kicad-cli KICAD_PYTHON=python3 IBOM=/path/to/generate_interactive_bom.py
```

## Ordering

- **PCB.** Upload `gerbers.zip` and order 4 layers, 1.6 mm. The USB pair is sized for about 0.1 mm prepreg between the outer and inner layers. At JLCPCB, pick the **JLC04161H-3313** stackup; the 7628 stackup has about 0.21 mm prepreg and puts the USB impedance well off.
- **Parts.** `bom/lcsc.csv` lists LCSC part numbers for everything except J2.
- **J2.** The Samtec socket isn't stocked by LCSC. Buy it from Samtec, Mouser or DigiKey and fit it by hand.
- **Spare LED resistors.** The `SPARE` rows in the BOM are alternative LED resistor values, in case the LEDs turn out too bright or too dim.
- **Assembly.** For JLCPCB assembly, `make jlcpcb` writes their BOM and CPL formats with J2 left out. Check part rotations in their placement preview before confirming.

## Bring-up

A second USB-UART adapter at 3.3 V makes a quick loopback test. Cross its TX and RX with one channel's TX and RX on J2, join the grounds, and type in both terminals. Repeat for each channel. This tests the FT4232H and its routing before the board goes near the cluster.
