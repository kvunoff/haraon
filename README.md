# Haraon

**Haraon** is a Linux-native runtime PE crypter. It takes a Windows executable
(PE32 or PE32+), encrypts it with AES-128 and assembles a self-decrypting
container around it. When the resulting executable is started on Windows, the
container recovers the original image in memory, resolves its imports and jumps
to its entry point.

Haraon is a Linux/POSIX port of [Hyperion](https://nullsecurity.net/tools/binary.html)
2.3.1 by Christian Ammann (belial). The encryption format, runtime loader and
output format are compatible with the original implementation.

> Haraon runs natively on Linux. The files it produces are Windows PE
> executables and still have to be executed on Windows (or under Wine).

## Features

- 32-bit PE32 and 64-bit PE32+ input, including GUI and console applications.
- AES-128 payload encryption with a configurable key length and key space.
- Runtime key brute-forcing and checksum verification in the loader stub.
- In-memory PE loading: sections, imports, image base and section permissions
  are handled by the container.
- Preserves the original image base and GUI/console subsystem.
- Rejects .NET executables.
- Optional runtime log file (`log.txt`) for debugging.
- Self-contained FASM loader stubs for both architectures.
- Native Linux build; no Wine or Windows SDK is required to build or run the
  crypter.

## Requirements

- Linux on x86-64 (the host tool),
- a C99 compiler (`gcc` or `clang`),
- GNU `make`,
- [flat assembler](https://flatassembler.net/) (`fasm`) 1.71 or newer in
  `PATH` — tested with 1.73.35,
- optionally Wine, to run the packed executables during testing.

On Arch Linux:

```bash
sudo pacman -S gcc make fasm wine
```

## Build

```bash
make
```

The result is `./haraon`. To rebuild from scratch:

```bash
make clean
make
```

## Usage

Run the crypter from the repository root:

```bash
./haraon [options] <infile> <outfile>
```

The input must be a valid PE executable. The output is a new Windows PE file;
the input file is not modified.

| Option | Description |
| --- | --- |
| `-k <size>` | Length of the random AES key in bytes (1–16, default: 6). |
| `-s <size>` | Key space: each key byte is in the range `0 .. size-1` (2–255, default: 4). |
| `-l`, `--logfile` | Make the packed executable write `log.txt` on startup. |
| `-v`, `--verbose` | Print detailed information while packing. |

Examples:

```bash
# Pack a 64-bit Windows console application
./haraon -v app64.exe app64.packed.exe

# Generate a log file at startup and use a small key space
./haraon -l -k 2 -s 2 app64.exe app64.packed.exe
```

The generated executable writes `log.txt` to its current working directory when
it was packed with `-l`.

### Important: working directory

Haraon generates FASM include files inside `Src/Container/32` and
`Src/Container/64`. FASM resolves includes relative to the container source, so
the crypter must be started from the repository root. This matches the original
Hyperion behaviour.

## How it works

Haraon performs three stages:

1. **Analyse the input.** The PE headers are parsed to determine the image
   base, image size, subsystem and whether the file is PE32 or PE32+. Executable
   images are accepted; DLLs and .NET binaries are rejected.
2. **Generate FASM sources.** The input file gets a 32-bit checksum prefix,
   is padded to an AES block and encrypted in ECB mode. The encrypted bytes and
   the image parameters are written as FASM includes into the architecture's
   container directory.
3. **Assemble the container.** FASM links the platform-specific loader stub,
   the selected AES implementation and the encrypted payload into the output
   PE file.

At runtime the container:

1. brute-forces the AES key within the configured key space,
2. decrypts and verifies the checksum,
3. maps and loads the original PE image,
4. resolves the import table and applies section permissions,
5. jumps to the original entry point.

The AES implementation used by the loader lives in `Src/Payloads/Aes/`; the
loader stubs live in `Src/Container/`.

## Project layout

```text
Src/Crypter/      host-side crypter (C, POSIX)
Src/Container/    FASM loader stubs (32/64-bit) and generated includes
Src/Payloads/     AES implementations for the host and the loader
Fasm/INCLUDE/     bundled FASM headers (lowercase names for Linux)
tests/            self-contained PE test programs and end-to-end test runner
LICENSE           BSD licence and copyright notices
```

## Testing

The repository includes two minimal Windows test programs that are built with
FASM and packed by `haraon`:

```bash
./tests/run.sh
```

The script builds `haraon`, assembles PE32 and PE32+ test binaries, packs them,
and — if Wine is installed — runs the packed executables and checks their
output. It also verifies the optional log file. Generated files are cleaned up
afterwards.

## Limitations

- The host tool is Linux/POSIX-only; it is not a Windows build of Hyperion.
- 32-bit container support is deprecated, as in the original project.
- The crypter must be run from the repository root (see above).
- Output executables run only on Windows or under Wine.
- Very large inputs are limited by FASM's assembler memory; Haraon passes a
  scaled `-m` limit automatically.
- This is a reference implementation, not a production-grade protector.
- Use it only on files you own or are authorized to modify.

## Credits and licence

Haraon is based on **Hyperion 2.3.1**, a runtime PE crypter by
**Christian Ammann (belial)** — <https://nullsecurity.net/tools/binary.html>. The original
implementation accompanies the paper *Hyperion: Implementation of a PE-Crypter*
and was published by the nullsecurity team.

The original copyright notice is retained in [LICENSE](LICENSE). Haraon
modifications are distributed under the same BSD-style licence; see
[LICENSE](LICENSE) for details.
