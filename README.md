# Lamplighter

![The hero lights a lamp on Millrace at dusk](https://beetlebugorg.github.io/lamplighter/images/lamp.png)

Lamplighter is a platform game for one player. Night falls on a hill town, and you carry the last flame. Light each lamp of a street before the night comes. The game is Tcl and Tk on [ztk](https://github.com/beetlebugorg/ztk), and it runs on desktops, phones, and the web.

**[Play in the browser](https://beetlebugorg.github.io/lamplighter/play/)**

## Download

| Platform | File |
|---|---|
| Linux x86_64 | [lamplighter-linux-x86_64.tar.gz](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-linux-x86_64.tar.gz) |
| Linux arm64 | [lamplighter-linux-arm64.tar.gz](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-linux-arm64.tar.gz) |
| macOS, Apple silicon | [lamplighter-macos-arm64.zip](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-macos-arm64.zip) |
| macOS, Intel | [lamplighter-macos-x86_64.zip](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-macos-x86_64.zip) |
| Windows x86_64 | [lamplighter-windows-x86_64.exe](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-windows-x86_64.exe) |
| Android arm64 | [lamplighter-android-arm64.apk](https://github.com/beetlebugorg/lamplighter/releases/latest/download/lamplighter-android-arm64.apk) |
| iOS | Not yet ([#15](https://github.com/beetlebugorg/lamplighter/issues/15)) |

Each release has a `SHA256SUMS` file. The links work from the first release.

The folder [`c64/`](c64/README.md) has a version for the Commodore 64. ztcl compiles it to a `.prg` file that runs on a C64 or in the VICE emulator.

![The endless street](https://beetlebugorg.github.io/lamplighter/images/run.png)

## Run from source

Get ztcl and ztk 1.0.0-beta.8 or later from their releases, then:

```sh
git clone https://github.com/beetlebugorg/lamplighter
cd lamplighter
ztk main.tcl         # play
ztcl test            # the tests of the core
```

[Build from source](docs/build.md) has the tests of the view, the bundles, and the web build.

![The picker of the streets](https://beetlebugorg.github.io/lamplighter/images/picker.png)

## Docs

The [docs site](https://beetlebugorg.github.io/lamplighter/) has [how to play](https://beetlebugorg.github.io/lamplighter/how-to-play.html), [the levels](https://beetlebugorg.github.io/lamplighter/levels.html), and a link to the [tutorial](https://beetlebugorg.github.io/lamplighter/tutorial.html) of ztk that teaches Tk with the game.

## Contributing

The project accepts no code contributions or pull requests from outside. Bug reports and ideas are welcome as issues, and a fork is free under the license. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

The code of Lamplighter is under the [GNU AGPL 3.0 or later](LICENSE). Copyright (C) 2026 Jeremy Collins.

The lamplighter, the character, is not under the AGPL. Its name and its look are Copyright (C) 2026 Jeremy Collins, with all rights reserved. The AGPL covers the code, and it gives no right to the character.

- A fork can change and share the code under the same license, with its source.
- A copy that people play over a network, such as a web page, must offer them the source of that copy.
